class_name Marks
extends Node3D
## Drawn over the world: the tile under the mouse, tunnels in other layers and where they join, and the giveaway.

const MOON := Color("d5e1e6")
const WARM := Color("ffd28a")
const COLD := Color("f1f6f8")
const TUNNEL: Array[int] = [Sim.Tile.OPEN, Sim.Tile.BOARDS, Sim.Tile.CLAY]

var _hover: MeshInstance3D
var _hover_mat: ShaderMaterial
var _in_front: MeshInstance3D
var _behind: MeshInstance3D
var _pipes: MeshInstance3D
var _slab: MeshInstance3D
var _tags: Node3D
var _tag_font: Font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")

var _way: Node3D
var _line: MeshInstance3D
var _line_mat: ShaderMaterial
var _line_edge_mat: ShaderMaterial
var _beads: Array[MeshInstance3D] = []
var _ring: Node3D
var _ring_mats: Array[ShaderMaterial] = []
var _path := PackedVector3Array()
var _length := 0.0
var _smoky := false
var _since := -1.0


func _ready() -> void:
	_hover_mat = _mark(MOON, 6)
	_hover = _mesh(_frame_mesh(0.5, 0.028), _hover_mat)
	_hover.visible = false
	_in_front = _mesh(null, _ghost(Color("9fc3d4"), 0.045, 0.42, 0.0))
	_behind = _mesh(null, _ghost(Color("86a5b8"), 0.0, 0.34, 5.0))
	_pipes = _mesh(null, _mark(Color("a9c0c5"), 2))
	_slab = _mesh(null, _ghost(Color("7fa39d"), 0.035, 0.2, 0.0))
	_tags = Node3D.new()
	add_child(_tags)
	_way = Node3D.new()
	add_child(_way)
	_way.visible = false


func _mark(colour: Color, order: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/mark.gdshader")
	m.set_shader_parameter("colour", colour)
	m.render_priority = order
	return m


func _ghost(colour: Color, fill: float, line: float, dots: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ghost.gdshader")
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("line", line)
	m.set_shader_parameter("dots", dots)
	m.render_priority = 2
	return m


func _mesh(mesh: Mesh, mat: Material, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


static func _frame_mesh(half: float, r: float) -> ArrayMesh:
	var kit := MeshKit.new()
	for i in 4:
		var a := Vector2(-1 if i & 1 else 1, -1 if i & 2 else 1) * half
		var e := half + r
		# the edges further away are drawn thinner, so the box reads as a box
		kit.bar(Vector3(-e, a.x, a.y), Vector3(e, a.x, a.y), r if a.y > 0 else r * 0.45, r if a.y > 0 else r * 0.45, 4, Color(1, 1, 1, 1.0 if a.y > 0 else 0.45))
		kit.bar(Vector3(a.x, -e, a.y), Vector3(a.x, e, a.y), r if a.y > 0 else r * 0.45, r if a.y > 0 else r * 0.45, 4, Color(1, 1, 1, 1.0 if a.y > 0 else 0.45))
		kit.bar(Vector3(a.x, a.y, -half), Vector3(a.x, a.y, half), r * 0.45, r * 0.45, 4, Color(1, 1, 1, 0.45))
	return kit.mesh()


# --- The tile under the mouse ------------------------------------------------------------------------------------

func hover(at: Variant, ok: bool) -> void:
	_hover.visible = at != null
	if at == null:
		return
	_hover.position = MeshKit.at(at)
	_hover.scale = Vector3.ONE
	_hover_mat.set_shader_parameter("colour", MOON if ok else Color(0.62, 0.7, 0.76, 0.5))


## The same frame round a block of tiles, lower left first.
func hover_block(low: Vector3i, wide: int, tall: int, ok: bool) -> void:
	hover(low, ok)
	_hover.scale = Vector3(wide, tall, 1)
	_hover.position += Vector3(wide - 1, tall - 1, 0) * 0.5


# --- Other layers ------------------------------------------------------------------------------------------------

func show_layers(s: GameState, layer: int, on: bool) -> void:
	_in_front.visible = on
	_behind.visible = on
	_pipes.visible = on
	_slab.visible = on and layer > 0
	_tags.visible = on
	if not on:
		return
	var front := MeshKit.new()
	var behind := MeshKit.new()
	var pipes := MeshKit.new()
	for c in _tags.get_children():
		c.queue_free()
	for z in s.depth:
		for y in range(Sim.SURFACE, Sim.H):
			for x in Sim.W:
				var p := Vector3i(x, y, z)
				var t := s.tile(p)
				if t == Sim.Tile.DIRT or t == Sim.Tile.STONE:
					continue
				if z == layer:
					_tag(s, p)
				elif t == Sim.Tile.PIPE:
					for d in Works.links(s, p):
						pipes.bar(MeshKit.at(p), MeshKit.at(p) + Works.to_world(d) * 0.5, 0.11, 0.11, 6, Color(1, 1, 1, 0.24 if z < layer else 0.14))
				else:
					_outline(front if z < layer else behind, s, p)
	_in_front.mesh = front.mesh()
	_behind.mesh = behind.mesh()
	_pipes.mesh = pipes.mesh()
	if layer > 0:
		var slab := MeshKit.new()
		_face(slab, Vector3(0, 0.02, 0), Vector3(40, 0, 0), Vector3(0, 0, -layer), Color(0, 1, 1, 0))
		_slab.mesh = slab.mesh()


static func _same(s: GameState, p: Vector3i) -> bool:
	return s.inside(p) and s.tile(p) in TUNNEL


func _outline(kit: MeshKit, s: GameState, p: Vector3i) -> void:
	var mid := MeshKit.at(p)
	for d in 6:
		var n := EarthMesh.STEP[d]
		if _same(s, p + n):
			continue
		var u := EarthMesh.SIDE_U[d]
		var v := EarthMesh.SIDE_V[d]
		var edge := Color(float(not _same(s, p - u)), float(not _same(s, p + u)), float(not _same(s, p - v)), float(not _same(s, p + v)))
		var wu := Works.to_world(u)
		var wv := Works.to_world(v)
		var out := Works.to_world(n) * 0.5
		_face(kit, mid + out - wu * 0.5 - wv * 0.5, wu, wv, edge)


static func _face(kit: MeshKit, o: Vector3, u: Vector3, v: Vector3, edge: Color) -> void:
	kit.verts.append_array([o, o + u, o + u + v, o, o + u + v, o + v])
	kit.uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
	for i in 6:
		kit.normals.append(Vector3.BACK)
		kit.colors.append(edge)


## A small sign where a room goes on into the next layer, with the key that leads there.
func _tag(s: GameState, p: Vector3i) -> void:
	for way: int in [-1, 1]:
		var q := p + Vector3i(0, 0, way)
		if not s.inside(q) or s.tile(q) == Sim.Tile.DIRT or s.tile(q) == Sim.Tile.STONE:
			continue
		var deeper := way > 0
		var at := MeshKit.at(p) + (Vector3(0.33, 0.24, 0.5) if deeper else Vector3(-0.33, 0.34, 0.52))
		var label := Label3D.new()
		label.text = Keys.label(KEY_E if deeper else KEY_Q)
		label.font = _tag_font
		label.font_size = 64
		label.pixel_size = 0.0055
		label.modulate = MOON
		label.outline_size = 14
		label.outline_modulate = Color(0.05, 0.08, 0.12, 0.85)
		label.no_depth_test = true
		label.shaded = false
		label.render_priority = 5
		label.outline_render_priority = 4
		label.position = at
		_tags.add_child(label)
		var kit := MeshKit.new()
		var tip := 0.075 if deeper else -0.075
		kit.quad(Vector3(-0.12, 0, 0), Vector3(0, tip, 0), Vector3(0, tip + 0.05, 0), Vector3(-0.12, 0.05, 0), Vector3.BACK, Color.WHITE)
		kit.quad(Vector3(0.12, 0, 0), Vector3(0, tip, 0), Vector3(0, tip + 0.05, 0), Vector3(0.12, 0.05, 0), Vector3.BACK, Color.WHITE)
		var arrow := _mesh(kit.mesh(), _mark(MOON, 5), _tags)
		arrow.position = at + Vector3(0, 0.16 if deeper else -0.24, 0)


# --- The giveaway ------------------------------------------------------------------------------------------------

func show_giveaway(r: SearchResult) -> void:
	clear_giveaway()
	_smoky = r.kind == "smoke" or r.kind == "air"
	var ink := COLD if _smoky else WARM
	_path.clear()
	for p in r.path:
		_path.append(MeshKit.at(p))
	_length = 0.0
	# stop at the ring, so the line does not cover what it points at
	if _path.size() > 1:
		var cut := 0.8 if r.path[-1] == r.at else 0.55
		while _path.size() > 1:
			var a := _path[-2]
			var b := _path[-1]
			var d := a.distance_to(b)
			if d > cut:
				_path[-1] = b.lerp(a, cut / d)
				break
			cut -= d
			_path.remove_at(_path.size() - 1)
		for i in range(1, _path.size()):
			_length += _path[i].distance_to(_path[i - 1])
	if _length > 0.0:
		if _smoky:
			var ball := MeshKit.new()
			ball.ball(Transform3D.IDENTITY, Vector3.ONE, 6, 9, Color.WHITE)
			var mesh := ball.mesh()
			var edge := _mark(Color(0.035, 0.05, 0.08, 0.8), 7)
			var white := _mark(ink, 8)
			for i in int(_length / 0.34) + 1:
				var b := _mesh(mesh, edge, _way)
				_mesh(mesh, white, b).scale = Vector3.ONE * 0.66
				b.visible = false
				_beads.append(b)
		else:
			_line_edge_mat = _mark(Color(0.035, 0.05, 0.08, 0.75), 7)
			_mesh(_tube(0.085), _line_edge_mat, _way)
			_line_mat = _mark(ink, 8)
			_mesh(_tube(0.036), _line_mat, _way)
	_ring = Node3D.new()
	_way.add_child(_ring)
	_ring.position = MeshKit.at(r.at)
	for k in 2:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.93 if k == 0 else 0.965
		torus.outer_radius = 1.09 if k == 0 else 1.045
		torus.rings = 48
		torus.ring_segments = 6
		var mat := _mark(Color(0.035, 0.05, 0.08, 0.75) if k == 0 else ink, 9 + k)
		_ring_mats.append(mat)
		_mesh(torus, mat, _ring).rotation.x = PI / 2
	_ring.visible = false
	_way.visible = true
	_since = 0.0


## Moves the ring from the middle of its tile to something that is not.
func ring_at(where: Vector3) -> void:
	_ring.position = where


func _tube(r: float) -> ArrayMesh:
	var kit := MeshKit.new()
	var uv2 := PackedVector2Array()
	var along := 0.0
	for i in range(1, _path.size()):
		var a := _path[i - 1]
		var b := _path[i]
		var parts := maxi(1, int(a.distance_to(b) / 0.1))
		for k in parts:
			var from := a.lerp(b, float(k) / parts)
			var to := a.lerp(b, float(k + 1) / parts)
			var first := kit.verts.size()
			kit.bar(from, to, r, r, 6, Color.WHITE)
			along += from.distance_to(to)
			for n in kit.verts.size() - first:
				uv2.append(Vector2(along / _length, 0))
	var m := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = kit.verts
	arrays[Mesh.ARRAY_NORMAL] = kit.normals
	arrays[Mesh.ARRAY_COLOR] = kit.colors
	arrays[Mesh.ARRAY_TEX_UV] = kit.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func clear_giveaway() -> void:
	_since = -1.0
	_way.visible = false
	for c in _way.get_children():
		c.queue_free()
	_beads.clear()
	_ring_mats.clear()
	_line_mat = null
	_ring = null


func _along(d: float) -> Vector3:
	for i in range(1, _path.size()):
		var step := _path[i].distance_to(_path[i - 1])
		if d <= step or i == _path.size() - 1:
			return _path[i - 1].lerp(_path[i], clampf(d / maxf(step, 0.0001), 0.0, 1.0))
		d -= step
	return _path[0]


func _process(dt: float) -> void:
	if _since < 0.0:
		return
	_since += dt
	var e := 1.0 - pow(1.0 - clampf(_since / 0.9, 0.0, 1.0), 3.0)
	if _line_mat:
		_line_mat.set_shader_parameter("reveal", e)
		_line_edge_mat.set_shader_parameter("reveal", e)
	for i in _beads.size():
		var d := fmod(i * 0.34 + _since * 0.8, maxf(0.34, _beads.size() * 0.34))
		var b := _beads[i]
		b.visible = d <= _length * e
		b.position = _along(d)
		b.scale = Vector3.ONE * 0.105 * smoothstep(0.0, 0.3, d) * smoothstep(_length + 0.05, _length - 0.25, d) + Vector3.ONE * 0.001
	var q := clampf((_since - (0.7 if _length > 0.0 else 0.0)) / 0.35, 0.0, 1.0)
	_ring.visible = q > 0.0
	_ring.scale = Vector3.ONE * lerpf(2.4, 0.86, 1.0 - pow(1.0 - q, 3.0))
	var cam := get_viewport().get_camera_3d()
	if cam:
		_ring.global_basis = cam.global_basis.scaled(_ring.scale)
