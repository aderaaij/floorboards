class_name WellPreview
extends Node3D
## While a line of his list is pointed at: what that check would reach, on the hideout as it is now. Every answer comes from
## Senses, SmokeField and Search. Nothing here knows a rule of its own.

const SMOKE_TIME := 1.3 ## Seconds in which the whole burning is shown.
const BUDGET := 1500 ## Microseconds of smoke in one frame.
const AWAY := 0.42 ## How strong something in another layer is drawn.
const LIFT := 0.51 ## Just before the front of a tile.

var found := false ## The pointed check finds the player.

var _light: MeshInstance3D
var _smoke: MeshInstance3D
var _light_mat := ShaderMaterial.new()
var _smoke_mat := ShaderMaterial.new()
var _words: Node3D
var _state: GameState
var _told := {}
var _layer := 0
var _field: SmokeField
var _steps := 0
var _done := 0
var _since := 0.0
var _frame := 0


func _ready() -> void:
	_light = _mesh(_light_mat, Marks.WARM)
	_smoke = _mesh(_smoke_mat, Marks.COLD)
	_words = Node3D.new()
	add_child(_words)


func _mesh(mat: ShaderMaterial, colour: Color) -> MeshInstance3D:
	mat.shader = preload("res://shaders/mark.gdshader")
	mat.set_shader_parameter("colour", colour)
	mat.render_priority = 4
	var m := MeshInstance3D.new()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## What he sees in one check: {lit: grid indices, eyes: where he looks from, lines: from him to the last tile of each view,
## line: to the player, mouths: the pipes in the grass, bare: the one he would stop at or x = -1, found}. The smoke is not
## in it, for that takes time.
static func sight(s: GameState, check: Dictionary) -> Dictionary:
	var out := {"lit": PackedInt32Array(), "eyes": [] as Array[Vector3i], "lines": [] as Array[Array], "line": [] as Array[Vector3i],
		"mouths": [] as Array[Vector3i], "bare": Vector3i(-1, 0, 0), "found": false}
	var me := s.idx(s.player)
	if check.kind == "yard" or check.get("yard", false):
		out.mouths = WellPlace.mouths(s)
		out.bare = Search.bare_mouth(s)
		out.found = out.bare.x >= 0
	match String(check.kind):
		"look":
			out.lit = Senses.visible_from_rim(s.grid, s.well)
			out.found = out.found or out.lit.has(me)
		"climb":
			var seen: Dictionary[int, Vector3i] = {} # and from where, for the first time
			for y in range(Sim.SURFACE, Senses.shaft_bottom(s.grid, s.well) + 1):
				var eye := Vector3i(s.well.x, y, s.well.y)
				out.eyes.append(eye)
				for i in Senses.visible_from(s.grid, s.depth, eye):
					if not seen.has(i):
						seen[i] = eye
			if seen.has(me):
				out.found = true
				Senses.sight_line(s.grid, s.depth, seen[me], s.player, out.line)
			var passed: Dictionary[int, bool] = {}
			var ways: Dictionary[int, Array] = {}
			for i in seen:
				var p := Senses.pos_of(i)
				if p.y < Sim.SURFACE:
					continue
				out.lit.append(i)
				if p.x == s.well.x and p.z == s.well.y:
					continue
				var way: Array[Vector3i] = []
				Senses.sight_line(s.grid, s.depth, seen[i], p, way)
				ways[i] = way
				for q in way.slice(0, -1):
					passed[s.idx(q)] = true
			for i in ways:
				if not passed.has(i):
					out.lines.append(ways[i])
	return out


## s: the hideout as the check will find it. An empty check clears the picture.
func show_check(s: GameState, check: Dictionary, layer: int) -> void:
	_state = s
	_layer = layer
	_field = null
	found = false
	_told = {} if check.is_empty() else sight(s, check)
	if check.get("kind", "") == "smoke":
		_field = Search.pots_of(s)
		_steps = Search.burn_steps(s)
		_done = 0
		_since = 0.0
	else:
		found = _told.get("found", false)
	_draw()


func set_layer(layer: int) -> void:
	if layer != _layer:
		_layer = layer
		_draw()


func _draw() -> void:
	for c in _words.get_children():
		c.queue_free()
	_light.mesh = null
	_smoke.mesh = null
	if _told.is_empty():
		return
	if _field:
		_draw_smoke()
		return
	var kit := MeshKit.new()
	var lit: Dictionary[int, bool] = {}
	for i: int in _told.lit:
		lit[i] = true
	_area(kit, lit, 0.3)
	if not (_told.eyes as Array).is_empty():
		_reach(kit)
	for way: Array in _told.lines:
		var strong := 0.6 if way[-1].z == _layer else 0.6 * AWAY
		_line(kit, MeshKit.at(way[0]), MeshKit.at(way[-1]), 0.02, Color(1, 1, 1, strong))
	if not (_told.line as Array).is_empty():
		var a := MeshKit.at(_told.line[0])
		var b := MeshKit.at(_told.line[-1])
		if a.distance_to(b) > 0.6:
			_line(kit, a, b - (b - a).normalized() * 0.45, 0.05, Color.WHITE)
	for p: Vector3i in _told.mouths:
		var bare := not WellPlace.in_bush(_state, p)
		_frame_round(kit, MeshKit.at(p) + Vector3(0, 1.0, 0.0), Color(1, 1, 1, 1.0 if bare else 0.35))
	if not kit.is_empty():
		_light.mesh = kit.mesh()
	if (_told.bare as Vector3i).x >= 0:
		FoundMark.put(_words, MeshKit.at(_told.bare) + Vector3(0, 2.75, 0.0), Marks.WARM)
	elif found:
		_by_face(Marks.WARM)


## Right over the face.
func _by_face(colour: Color) -> void:
	FoundMark.put(_words, MeshKit.at(_state.player) + Vector3(0, 0.86, LIFT), colour)


## Tiles as one surface for each layer, with a line where it ends. What lies in another layer is fainter, and its line broken.
func _area(kit: MeshKit, tiles: Dictionary[int, bool], fill: float) -> void:
	for i in tiles:
		var p := Senses.pos_of(i)
		_tile(kit, p, Color(1, 1, 1, (fill if p.z == _layer else fill * AWAY) * (0.4 if p == _state.player else 1.0))) # the face stays clear
		_edges(kit, p, tiles, 0.05 if p.z == _layer else 0.035, 1 if p.z == _layer else 3, 0.9 if p.z == _layer else 0.5)


static func _tile(kit: MeshKit, p: Vector3i, c: Color) -> void:
	var m := MeshKit.at(p) + Vector3(0, 0, LIFT)
	kit.quad(m + Vector3(-0.5, -0.5, 0), m + Vector3(0.5, -0.5, 0), m + Vector3(0.5, 0.5, 0), m + Vector3(-0.5, 0.5, 0), Vector3.BACK, c)


static func _edges(kit: MeshKit, p: Vector3i, tiles: Dictionary[int, bool], wide: float, parts: int, strong: float) -> void:
	var m := MeshKit.at(p) + Vector3(0, 0, LIFT)
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
		var q := p + d
		if q.x >= 0 and q.x < Sim.W and q.y < Sim.H and tiles.has((q.z * Sim.H + q.y) * Sim.W + q.x):
			continue
		var n := Vector3(d.x, -d.y, 0) * 0.5
		var u := Vector3(-n.y, n.x, 0) * 2.0
		for k in parts:
			var mid := (k + 0.5) / parts - 0.5
			var half := 0.5 if parts == 1 else 0.26 / parts
			_line(kit, m + n + u * (mid - half), m + n + u * (mid + half), wide * 0.5, Color(1, 1, 1, strong))


## As far as his lantern carries in this layer, wherever the earth would let it through.
func _reach(kit: MeshKit) -> void:
	var tiles: Dictionary[int, bool] = {}
	for y in range(Sim.SURFACE, Sim.H):
		for x in Sim.W:
			var p := Vector3i(x, y, _layer)
			for eye: Vector3i in _told.eyes:
				if (p - eye).length_squared() <= Senses.LANTERN_RANGE * Senses.LANTERN_RANGE:
					tiles[_state.idx(p)] = true
					break
	for i in tiles:
		if i % (Sim.W * Sim.H) >= (Sim.SURFACE + 1) * Sim.W:
			_edges(kit, Senses.pos_of(i), tiles, 0.05, 3, 0.4)


## A flat line that faces the front.
static func _line(kit: MeshKit, a: Vector3, b: Vector3, half: float, c: Color) -> void:
	var w := (b - a).normalized().cross(Vector3.BACK).normalized() * half
	kit.quad(a - w, a + w, b + w, b - w, Vector3.BACK, c)


static func _frame_round(kit: MeshKit, m: Vector3, c: Color) -> void:
	var h := 0.62
	for e: Array in [[-h, -h, h, -h], [h, -h, h, h], [h, h, -h, h], [-h, h, -h, -h]]:
		_line(kit, m + Vector3(e[0], e[1], 0), m + Vector3(e[2], e[3], 0), 0.035, c)


# --- Smoke -------------------------------------------------------------------------------------------------------

## The field of the search itself burns on a little in every frame, so the smoke is seen to come. It stops where they cough.
func _process(dt: float) -> void:
	if _field == null or _done >= _steps or found:
		return
	_since += dt
	var due := mini(_steps, ceili(_steps * minf(1.0, _since / SMOKE_TIME)))
	var from := Time.get_ticks_usec()
	while _done < due and not found and Time.get_ticks_usec() - from < BUDGET:
		_done += _field.burn(mini(4, due - _done))
		found = _field.peak >= SmokeField.COUGH
	_frame += 1
	if found or _done >= _steps or _frame % 4 == 0:
		_draw()


func _draw_smoke() -> void:
	var levels := _field.levels()
	var thick: Dictionary[int, bool] = {}
	var kit := MeshKit.new()
	for i in range(Sim.SURFACE * Sim.W, levels.size()):
		var much := levels[i]
		@warning_ignore("integer_division")
		if much < 0.015 or i % (Sim.W * Sim.H) < Sim.SURFACE * Sim.W:
			continue
		var p := Senses.pos_of(i)
		_tile(kit, p, Color(1, 1, 1, lerpf(0.08, 0.5, much) * (0.4 if p == _state.player else 1.0) * (1.0 if p.z == _layer else AWAY)))
		if much >= SmokeField.COUGH:
			thick[i] = true
	for i in thick: # inside this line anybody coughs
		var p := Senses.pos_of(i)
		_edges(kit, p, thick, 0.05, 1 if p.z == _layer else 3, 0.95 if p.z == _layer else 0.5)
	_smoke.mesh = null if kit.is_empty() else kit.mesh()
	if found:
		_by_face(Marks.COLD)
