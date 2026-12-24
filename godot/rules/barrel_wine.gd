class_name BarrelWine
extends RefCounted
## Where the wine lies. It runs down and sideways, never up, so wine in row y can get to every tile joined to it through
## rows y and below. Those joined sets form a tree, a "pool" per row and set, and all the sums are done on that tree.

const UNIT := BarrelState.UNIT
const DAMP := BarrelState.DAMP

var pool: PackedInt32Array = PackedInt32Array() ## Units of wine in each node's own row.

var _h: int
var _node: PackedInt32Array = PackedInt32Array() # Tile to node, -1 when solid. Nodes are numbered from the bottom row up.
var _row: PackedInt32Array = PackedInt32Array()
var _tiles: Array[PackedInt32Array] = []
var _kids: Array[PackedInt32Array] = []
var _parent: PackedInt32Array = PackedInt32Array()
var _cap: PackedInt32Array = PackedInt32Array() # Units that fit in the node and everything below it.
var _joins: Array[Vector2i] = [] # The open tiles at the two ends of each hose.


func _init(s: BarrelState) -> void:
	_h = s.height
	_grow(s)
	for line in s.hose_lines():
		var a := line[0]
		var b := line[-1]
		var tap := s.idx(s.tap)
		if a != b and a != tap and b != tap and _node[a] >= 0 and _node[b] >= 0:
			_joins.append(Vector2i(a, b))
	for i in s.wine.size():
		if _node[i] >= 0:
			pool[_node[i]] += s.units(i)


func _grow(s: BarrelState) -> void:
	var w := s.width
	_node.resize(s.grid.size())
	_node.fill(-1)
	for y in range(s.height - 1, -1, -1):
		var first := _row.size()
		var x := 0
		while x < w:
			if s.grid[y * w + x] != BarrelState.Tile.OPEN:
				x += 1
				continue
			var tiles := PackedInt32Array()
			var kids := PackedInt32Array()
			while x < w and s.grid[y * w + x] == BarrelState.Tile.OPEN:
				tiles.append(y * w + x)
				if y + 1 < s.height:
					var below := _node[(y + 1) * w + x]
					if below >= 0 and not kids.has(below):
						kids.append(below)
				x += 1
			# Joined underneath to an earlier stretch of this row: the same node.
			var into := -1
			for n in range(first, _row.size()):
				if _tiles[n].is_empty() or not _shares(_kids[n], kids):
					continue
				if into < 0:
					into = n
				else:
					_merge(into, n)
			if into < 0:
				into = _row.size()
				_row.append(y)
				_tiles.append(PackedInt32Array())
				_kids.append(PackedInt32Array())
			_tiles[into] += tiles
			for k in kids:
				if not _kids[into].has(k):
					_kids[into].append(k)
		for n in range(first, _row.size()):
			for i in _tiles[n]:
				_node[i] = n
	_parent.resize(_row.size())
	_parent.fill(-1)
	_cap.resize(_row.size())
	pool.resize(_row.size())
	for n in _row.size():
		_cap[n] = _tiles[n].size() * UNIT
		for k in _kids[n]:
			_parent[k] = n
			_cap[n] += _cap[k]


func _shares(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	for k in a:
		if b.has(k):
			return true
	return false


func _merge(into: int, from: int) -> void:
	_tiles[into] += _tiles[from]
	for k in _kids[from]:
		if not _kids[into].has(k):
			_kids[into].append(k)
	_tiles[from] = PackedInt32Array()
	_kids[from] = PackedInt32Array()


func node(i: int) -> int:
	return _node[i]


## Lets all the wine find its place, through the hoses too.
func settle() -> void:
	_sink()
	_run_hoses()


## Pushes wine in at a node: it falls as far as it can, then rises. Returns what does not fit.
func insert(n: int, amount: int) -> int:
	var left := amount
	while n >= 0 and left > 0:
		var take := mini(left, _cap[n] - _content(n))
		pool[n] += take
		left -= take
		n = _parent[n]
	_sink()
	return left


## Room for more wine in everything joined to this node.
func room(n: int) -> int:
	while _parent[n] >= 0:
		n = _parent[n]
	return _cap[n] - _content(n)


## Takes wine through an opening at a node, from the surface above it, never from below its row. Returns what it got.
func draw(n: int, amount: int) -> int:
	var got := 0
	for t in _above(n):
		var take := mini(amount - got, pool[t])
		pool[t] -= take
		got += take
	return got


## Bails from the body at a node, from the surface down to the last drop. Returns what it got.
func bail(n: int, amount: int) -> int:
	var top := _above(n)[0]
	var body := PackedInt32Array([top])
	var at := 0
	while at < body.size():
		body.append_array(_kids[body[at]])
		at += 1
	body.sort()
	body.reverse()
	var got := 0
	for t in body:
		var take := mini(amount - got, pool[t])
		pool[t] -= take
		got += take
	return got


## How much can be drawn at a node.
func supply(n: int) -> int:
	var sum := 0
	for t in _above(n):
		sum += pool[t]
	return sum


## Height of the surface over a node, in rows from the bottom of the barrel. The floor of the node when it is dry.
func level(n: int) -> float:
	var top := _above(n)[0]
	return _h - 1 - _row[top] + float(pool[top]) / (_tiles[top].size() * UNIT)


## Brings the surface over the node at tile i to `part` (0..1) of its row.
func set_level(i: int, part: float) -> void:
	var n := _node[i]
	if n < 0:
		return
	var want := roundi(_tiles[n].size() * UNIT * part)
	for t in _above(n):
		if t != n:
			pool[t] = 0
	if pool[n] > want:
		pool[n] = want
	else:
		insert(n, _cap[n] - _tiles[n].size() * UNIT + want - _content(n))


## The wine per tile, as BarrelState keeps it.
func to_tiles() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_node.size())
	for n in _row.size():
		var tiles := _tiles[n]
		if tiles.is_empty() or pool[n] == 0:
			continue
		@warning_ignore("integer_division")
		var each := pool[n] / tiles.size()
		var over := pool[n] % tiles.size()
		for k in tiles.size():
			out[tiles[k]] = float(each + (1 if k < over else 0)) / UNIT
	return out


func _is_wet(n: int) -> bool:
	return pool[n] > DAMP * _tiles[n].size()


# The nodes under the same surface as n, from the top one down to n itself.
func _above(n: int) -> PackedInt32Array:
	var out := PackedInt32Array([n])
	if pool[n] > 0:
		while _parent[n] >= 0 and pool[_parent[n]] > 0:
			n = _parent[n]
			out.append(n)
		out.reverse()
	return out


func _content(n: int) -> int:
	var sum := pool[n]
	for k in _kids[n]:
		sum += _content(k)
	return sum


func _sink() -> void:
	var content := pool.duplicate()
	for n in pool.size():
		if _parent[n] >= 0:
			content[_parent[n]] += content[n]
	for n in range(pool.size() - 1, -1, -1):
		# Over an edge it runs into every lower part that has room, in equal shares.
		while pool[n] > 0:
			var open := PackedInt32Array()
			for k in _kids[n]:
				if content[k] < _cap[k]:
					open.append(k)
			if open.is_empty():
				break
			@warning_ignore("integer_division")
			var share := maxi(1, pool[n] / open.size())
			for k in open:
				var take := mini(mini(share, pool[n]), _cap[k] - content[k])
				pool[n] -= take
				pool[k] += take
				content[k] += take


# A hose with both ends under wine lets it through, until the surfaces are level or an end comes free. With one end in wine
# and the other dry it does nothing: the player has tied it off.
func _run_hoses() -> void:
	for turn in 100:
		var moved := false
		for j in _joins:
			moved = _run_hose(_node[j.x], _node[j.y]) or _run_hose(_node[j.y], _node[j.x]) or moved
		if not moved:
			return


func _run_hose(from: int, to: int) -> bool:
	if from == to or not _is_wet(from) or not _is_wet(to) or level(from) <= level(to) + 0.0001:
		return false
	var before := pool
	var low := 0
	var high := supply(from)
	var best := pool
	while low < high:
		@warning_ignore("integer_division")
		var amount := (low + high + 1) / 2
		pool = before.duplicate()
		draw(from, amount)
		if insert(to, amount) == 0 and level(from) >= level(to):
			low = amount
			best = pool
		else:
			high = amount - 1
	pool = best
	return low > 2
