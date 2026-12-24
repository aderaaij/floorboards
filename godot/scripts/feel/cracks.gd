class_name Cracks
extends Node3D
## Lantern light between the boards of the well, while he holds it on their other side. It is the light the rules already let him
## have: a board only glows when the tile beside it is lit.

const REACH := 6.0
const GAPS: Array[float] = [-0.252, 0.0, 0.252]

var _bars: MultiMeshInstance3D
var _mat := StandardMaterial3D.new()
var _boards: Array[Vector3i] = []
var _grid := PackedByteArray()


func _ready() -> void:
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.disable_fog = true
	_bars = MultiMeshInstance3D.new()
	_bars.multimesh = MultiMesh.new()
	_bars.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_bars.multimesh.use_colors = true
	var bar := QuadMesh.new()
	bar.size = Vector2(0.03, 0.82)
	_bars.multimesh.mesh = bar
	_bars.material_override = _mat
	_bars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bars)
	_bars.visible = false


func show_light(s: GameState, frame: Dictionary, lantern: Vector3, on: bool) -> void:
	_bars.visible = on and s != null and not (s is BarrelState or s is HaystackState or s is HorseState)
	if not _bars.visible:
		return
	if s.grid != _grid:
		_grid = s.grid
		_boards.clear()
		for i in _grid.size():
			if _grid[i] == Sim.Tile.BOARDS:
				_boards.append(Senses.pos_of(i))
		_bars.multimesh.instance_count = _boards.size() * GAPS.size()
	var lit: PackedInt32Array = frame.lit
	for n in _boards.size():
		var p := _boards[n]
		var strong := 0.0
		for d in Senses.NEIGHBOURS:
			if s.inside(p + d) and s.tile(p + d) != Sim.Tile.BOARDS and lit.has(s.idx(p + d)):
				strong = 1.0
		strong *= clampf(1.0 - MeshKit.at(p).distance_to(lantern) / REACH, 0.0, 1.0)
		for k in GAPS.size():
			var i := n * GAPS.size() + k
			var x: float = p.x + 0.5 + GAPS[k]
			var near := 1.0 / (1.0 + 2.2 * absf(x - lantern.x))
			var was := _bars.multimesh.get_instance_color(i).a
			var now := lerpf(was, strong * near * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.013 + k * 2.0)), 0.12)
			_bars.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, MeshKit.at(p).y - 0.02, -p.z + 0.02)))
			_bars.multimesh.set_instance_color(i, Color(1.6 * now, 0.95 * now, 0.36 * now, now))
