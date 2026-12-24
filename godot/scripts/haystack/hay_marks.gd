class_name HayMarks
extends Node3D
## Drawn over the cut: the holes a fork left, and while one of his checks is pointed at, what it would reach.

const WARM := Color("ffd28a")
const Z := 0.32
const SCENT := Color("b4e6b8")

var _holes: MeshInstance3D
var _threat: MeshInstance3D
var _threat_mat: ShaderMaterial
var _tags: Node3D
var _scent: MeshInstance3D
var _scent_mat: ShaderMaterial
var _scent_tex: ImageTexture
var _size := Vector2i.ZERO
var _dark: Material
var _fading: StandardMaterial3D
var _held: Array = [] ## The holes that were drawn, and the hay they were in.
var _held_in := PackedByteArray()


func _ready() -> void:
	_dark = HayProps.matte()
	_holes = _mesh(_dark)
	_threat_mat = ShaderMaterial.new()
	_threat_mat.shader = preload("res://shaders/mark.gdshader")
	_threat_mat.render_priority = 4
	_threat = _mesh(_threat_mat)
	_tags = Node3D.new()
	add_child(_tags)


func _mesh(mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## tiles: what the stack is made of, one texel for each tile. See stack.gdshaderinc.
func build(w: int, h: int, tiles: Texture2D = null) -> void:
	_size = Vector2i(w, h)
	_scent_mat = ShaderMaterial.new()
	_scent_mat.shader = preload("res://shaders/scent.gdshader")
	_scent_mat.set_shader_parameter("colour", SCENT)
	_scent_mat.render_priority = 3
	_scent_tex = ImageTexture.create_from_image(Image.create_empty(w, h, false, Image.FORMAT_RF))
	_scent_mat.set_shader_parameter("scent", _scent_tex)
	_scent_mat.set_shader_parameter("tiles", tiles)
	_scent_mat.set_shader_parameter("tiles_size", Vector2(w + 2, h + 2))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(w, h)
	_scent = _mesh(_scent_mat)
	_scent.mesh = sheet
	_scent.position = Vector3(w * 0.5, 7.0 - h * 0.5, 0.26)
	_scent.visible = false


## Where a line into the stack begins, and which way it goes, in the picture.
static func mouth(from: Vector3i, dir: Vector3i) -> Vector3:
	return MeshKit.at(from) * Vector3(1, 1, 0) - way(dir) * 0.5


static func way(dir: Vector3i) -> Vector3:
	return Vector3(dir.x, -dir.y, 0)


## Two thin dark slots for each stab, where there is hay to hold them.
func show_holes(holes: Array, grid: PackedByteArray) -> void:
	if holes == _held and (grid == _held_in or holes.is_empty()):
		return
	_held = holes.duplicate(true)
	_held_in = grid
	var kit := MeshKit.new()
	for h: Dictionary in holes:
		var along := way(h.dir)
		var across := Vector3(-along.y, along.x, 0)
		var from := mouth(h.from, h.dir) - along * 0.02
		var long := float(h.length)
		for side: float in [-0.17, 0.17]:
			var a := from + across * side + Vector3(0, 0, 0.035)
			for k in int(h.length):
				var p: Vector3i = h.from + h.dir * k
				if grid[p.y * _size.x + p.x] != HaystackState.Tile.HAY:
					continue
				var w0 := across * lerpf(0.055, 0.02, k / long)
				var w1 := across * lerpf(0.055, 0.02, (k + 1) / long)
				kit.quad(a + along * k - w0, a + along * k + w0, a + along * (k + 1) + w1, a + along * (k + 1) - w1, Vector3.BACK, Color("1a1611"))
		if grid[h.from.y * _size.x + h.from.x] != HaystackState.Tile.HAY:
			continue
		# and a torn place where it went in
		for i in 7:
			var s := (i - 3) * 0.1
			var r := 0.10 + 0.16 * MeshKit.rnd(i, h.from.x, h.from.y)
			var p := from + across * s + Vector3(0, 0, 0.03)
			kit.tri(p - across * 0.06, p + across * 0.06, p + along * r * 1.6, Vector3.BACK, Color("1a1611"))
	_holes.mesh = kit.mesh()


## Older holes run right across a close look, so there they step back. left: 1 is as always.
func fade_holes(left: float) -> void:
	left = clampf(left, 0.0, 1.0)
	_holes.visible = left > 0.02
	if left > 0.98:
		_holes.material_override = _dark
		return
	if _fading == null:
		_fading = StandardMaterial3D.new()
		_fading.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fading.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fading.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fading.albedo_color = Color(Color("1a1611") * 0.4, left)
	_holes.material_override = _fading


# --- What a check reaches ----------------------------------------------------------------------------------------

func clear() -> void:
	_threat.mesh = null
	_scent.visible = false
	for c in _tags.get_children():
		c.queue_free()


func _show(kit: MeshKit, colour: Color) -> void:
	_threat_mat.set_shader_parameter("colour", colour)
	_threat.mesh = null if kit.is_empty() else kit.mesh()


## stabs: {from, dir, length, marked, bad} in his order.
func show_stabs(stabs: Array[Dictionary]) -> void:
	clear()
	var kit := MeshKit.new()
	for i in stabs.size():
		var s := stabs[i]
		var along := way(s.dir)
		var across := Vector3(-along.y, along.x, 0)
		var from := mouth(s.from, s.dir) + Vector3(0, 0, Z)
		var start := from - along * 0.95
		var end := from + along * float(s.length)
		var half := across * 0.3
		kit.quad(from - half, from + half, end + half, end - half, Vector3.BACK, Color(1, 1, 1, 0.13))
		for side: float in [-1.0, 1.0]: # the two tines
			var d := 0.0
			var line := across * 0.3 * side
			while d < float(s.length) - 0.05:
				var e := minf(d + 0.24, float(s.length))
				_bar(kit, from + line + along * d, from + line + along * e, 0.035, Color(1, 1, 1, 0.85))
				d += 0.36
		_bar(kit, end - half * 1.15, end + half * 1.15, 0.075, Color(1, 1, 1, 1))
		_bar(kit, start + along * 0.42, from - along * 0.12, 0.075, Color(1, 1, 1, 1))
		var tip := from + along * 0.1
		kit.tri(tip, tip - along * 0.32 + across * 0.2, tip - along * 0.32 - across * 0.2, Vector3.BACK, Color.WHITE)
		if s.bad:
			for turn: float in [PI / 4, -PI / 4]:
				var x := along.rotated(Vector3.BACK, turn) * 0.3
				_bar(kit, end - along * 0.45 - x, end - along * 0.45 + x, 0.1, Color.WHITE)
		_tag(str(i + 1), start + along * 0.08)
	_show(kit, WARM)


static func _bar(kit: MeshKit, a: Vector3, b: Vector3, wide: float, colour: Color) -> void:
	var w := (b - a).normalized().cross(Vector3.BACK) * wide * 0.5
	kit.quad(a - w, a + w, b + w, b - w, Vector3.BACK, colour)


func _tag(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	label.font_size = 96
	label.pixel_size = 0.0066
	label.modulate = WARM
	label.outline_size = 22
	label.outline_modulate = Color(0.05, 0.08, 0.12, 0.9)
	label.no_depth_test = true
	label.shaded = false
	label.render_priority = 6
	label.outline_render_priority = 5
	label.position = at
	_tags.add_child(label)


## gone: tiles that leave. fallen: tiles where hay comes down.
func show_cart(gone: Array[Vector3i], fallen: Array[Vector3i], side: int) -> void:
	clear()
	var kit := MeshKit.new()
	for p in gone:
		var m := MeshKit.at(p) * Vector3(1, 1, 0) + Vector3(0, 0, Z)
		kit.quad(m + Vector3(-0.5, -0.5, 0), m + Vector3(0.5, -0.5, 0), m + Vector3(0.5, 0.5, 0), m + Vector3(-0.5, 0.5, 0), Vector3.BACK, Color(1, 1, 1, 0.12))
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			if gone.has(p + d):
				continue
			var n := way(d)
			var u := Vector3(-n.y, n.x, 0)
			for k: float in [-0.25, 0.25]:
				_bar(kit, m + n * 0.5 + u * (k - 0.16), m + n * 0.5 + u * (k + 0.16), 0.05, Color(1, 1, 1, 0.9))
	for p in fallen: # an arrow down
		var m := MeshKit.at(p) * Vector3(1, 1, 0) + Vector3(0, 0, Z)
		_bar(kit, m + Vector3(0, 0.3, 0), m + Vector3(0, -0.05, 0), 0.08, Color.WHITE)
		kit.tri(m + Vector3(-0.2, -0.02, 0), m + Vector3(0.2, -0.02, 0), m + Vector3(0, -0.32, 0), Vector3.BACK, Color.WHITE)
	if not gone.is_empty(): # where to
		var low := MeshKit.at(gone[-1]) * Vector3(1, 1, 0)
		for p in gone:
			var m := MeshKit.at(p) * Vector3(1, 1, 0)
			low = Vector3(minf(low.x, m.x) if side < 0 else maxf(low.x, m.x), low.y, 0)
		var at := Vector3(low.x + side * 1.0, -0.5, Z)
		_bar(kit, at, at + Vector3(side * 1.1, 0, 0), 0.12, Color.WHITE)
		kit.tri(at + Vector3(side * 1.6, 0, 0), at + Vector3(side * 1.05, 0.32, 0), at + Vector3(side * 1.05, -0.32, 0), Vector3.BACK, Color.WHITE)
	_show(kit, WARM)


## What the lantern reaches: the edge of the stack, and every tile he can look into.
func show_sight(edges: Array, open: Array[Vector3i]) -> void:
	clear()
	var kit := MeshKit.new()
	for e: Array in edges:
		var n := -way(e[1])
		var u := Vector3(-n.y, n.x, 0)
		var m := MeshKit.at(e[0]) * Vector3(1, 1, 0) + n * 0.62 + Vector3(0, 0, Z)
		_bar(kit, m - u * 0.36, m + u * 0.36, 0.07, Color(1, 1, 1, 0.95))
	for p in open:
		var m := MeshKit.at(p) * Vector3(1, 1, 0) + Vector3(0, 0, Z)
		kit.quad(m + Vector3(-0.5, -0.5, 0), m + Vector3(0.5, -0.5, 0), m + Vector3(0.5, 0.5, 0), m + Vector3(-0.5, 0.5, 0), Vector3.BACK, Color(1, 1, 1, 0.34))
	_show(kit, WARM)


## noses: where the dog sniffs, and whether the scent gets there.
func show_scent(scent: PackedFloat32Array, noses: Array[Dictionary]) -> void:
	clear()
	set_scent(scent, 1.0)
	var kit := MeshKit.new()
	for n in noses:
		var m := MeshKit.at(n.at) * Vector3(1, 1, 0) + Vector3(0, -0.1, Z)
		for k in 20:
			var a := TAU * k / 20
			var b := TAU * (k + 1) / 20
			var p := Vector3(cos(a), sin(a), 0)
			var q := Vector3(cos(b), sin(b), 0)
			if n.reached or k % 2:
				kit.quad(m + p * 0.33, m + q * 0.33, m + q * 0.42, m + p * 0.42, Vector3.BACK, Color(1, 1, 1, 1.0 if n.reached else 0.6))
		if n.reached:
			for turn: float in [PI / 4, -PI / 4]:
				var x := Vector3(cos(turn), sin(turn), 0) * 0.2
				_bar(kit, m - x, m + x, 0.09, Color.WHITE)
	_show(kit, SCENT)


func set_scent(scent: PackedFloat32Array, strength: float) -> void:
	_scent.visible = not scent.is_empty() and strength > 0.01
	if _scent.visible:
		_scent_tex.update(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RF, scent.to_byte_array()))
		_scent_mat.set_shader_parameter("strength", strength)
