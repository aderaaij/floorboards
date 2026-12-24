class_name RevealMarks
extends Node3D
## At the reveal: what the searcher did, drawn over the place cut open. In the grid of the place, just before the cut.

const Z := 0.34
const COLD := Color("d5e1e6")
const HOT := Color("ffb858")

var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _since := 0.0


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/mark.gdshader")
	_mat.render_priority = 7
	_mesh = MeshInstance3D.new()
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


func _process(dt: float) -> void:
	_since += dt
	_mat.set_shader_parameter("colour", Color(1, 1, 1, smoothstep(0.0, 0.3, _since)))


func clear() -> void:
	_mesh.mesh = null


## outside: how the place looked just before. went: the tiles it went through, as the answer told.
func show_action(outside: Dictionary, action: Dictionary, reply: Dictionary) -> void:
	_since = 0.0
	_mesh.mesh = null
	var method: String = action.method
	if method in ["walk", "give_up"]:
		return
	var kit := MeshKit.new()
	var colour := HOT if reply.found else COLD
	var way := DuelWords.reach(outside, method, action.at)
	var went: Array[Vector2i] = []
	for c: Dictionary in reply.clues:
		went.append(Vector2i(c.at[0], c.at[1]))
	var hit: Variant = Vector2i(reply.film.at[0], reply.film.at[1]) if reply.film.has("at") else null
	if hit != null and way.has(hit) and not went.has(hit):
		went.append(hit)
	match method:
		"cart", "chop", "dig", "prise":
			for t in went:
				_tile(kit, t, Color(colour, 0.2))
			if method == "cart":
				for t in way:
					if not went.has(t):
						_tile(kit, t, Color(colour, 0.06))
	if method in ["stab", "dig", "rod", "chop", "prise", "knock"] and not way.is_empty():
		var first := Vector2(way[0]) + Vector2(0.5, 0.5)
		var last := Vector2(went[-1] if not went.is_empty() else way[0]) + Vector2(0.5, 0.5)
		var along := Vector2.DOWN
		if way.size() > 1:
			along = Vector2(way[1] - way[0])
		elif action.at[0] == 0:
			along = Vector2.RIGHT
		else:
			along = Vector2.LEFT
		var from := first - along * (2.2 if method != "knock" else 1.6)
		var to := last + along * (0.3 if method != "knock" else -0.6)
		_line(kit, from, to, 0.13, colour)
		_head(kit, to, along, colour)
	if hit != null:
		_ring(kit, Vector2(hit) + Vector2(0.5, 0.5), HOT)
	if not kit.is_empty():
		_mesh.mesh = kit.mesh()


static func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, 7.0 - p.y, Z)


static func _tile(kit: MeshKit, t: Vector2i, c: Color) -> void:
	var a := Vector2(t) + Vector2(0.05, 0.05)
	kit.quad(_at(a), _at(a + Vector2(0.9, 0)), _at(a + Vector2(0.9, 0.9)), _at(a + Vector2(0, 0.9)), Vector3.BACK, c)


static func _line(kit: MeshKit, a: Vector2, b: Vector2, wide: float, c: Color) -> void:
	var w := (b - a).orthogonal().normalized() * wide / 2
	kit.quad(_at(a - w), _at(b - w), _at(b + w), _at(a + w), Vector3.BACK, c)


static func _head(kit: MeshKit, tip: Vector2, along: Vector2, c: Color) -> void:
	var side := along.orthogonal() * 0.26
	kit.tri(_at(tip + along * 0.35), _at(tip - side), _at(tip + side), Vector3.BACK, c)


static func _ring(kit: MeshKit, mid: Vector2, c: Color) -> void:
	for i in 28:
		var p := Vector2.from_angle(TAU * i / 28.0)
		var q := Vector2.from_angle(TAU * (i + 1) / 28.0)
		kit.quad(_at(mid + p * 0.85), _at(mid + q * 0.85), _at(mid + q * 1.0), _at(mid + p * 1.0), Vector3.BACK, c)
