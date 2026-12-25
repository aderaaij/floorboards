class_name FarmRoom
extends Node3D
## The kitchen of the farmhouse, and what is under it. Everything that belongs to the evening can be read off it: boards that
## creak, nails, the rug, what still lies about, where the table stands, who has a blanket. It knows no rules; it draws the
## state it is given. x counts boards from the left, y is 0 on the floor, and the house is cut open along z = 0.

const BOARDS := 14
const LAMP := Vector3(7.5, 4.2, -2.6)
const BACK := FarmShell.BACK
const GROUND := FarmShell.GROUND
const MAN := 2.05 ## How big to make the figures. A metre is 1.9 boards.
const FOLK := 2.05
const SEAT := 0.86 ## How high a chair is.
const WALK := -1.55 ## Where people walk, before the table and behind nothing.
const LIE := -1.2 ## Where the three of them lie.
const DEEP := -FarmShell.GROUND
const TALL := FarmShell.HIGH
const WOOD: Array[Color] = [Color("a8805a"), Color("9c7552"), Color("b08a62"), Color("a07a58"), Color("967052")]
const GAP := 0.05
const GRAINS := 220
const KEY_CRACK := FarmPlace.KEY ## Left of this board the floor is worn, wide enough for a small key.
const HOLE := Vector3(-2.02, -1.08, 0.13) ## Where along the crack, and how wide.
const KEY_FROM := Vector3(12.75, 0.0, -2.3) ## Where it slips out of his hand.
const KEY_LIES := Vector3(11.86, FarmShell.GROUND + 0.09, -1.30) ## Where it ends: in the light that falls after it.
const KEY_ROLLS := 2.3 ## Seconds to the crack, and from there to where it lies.
const KEY_FALLS := 0.8
const AWAY := 20.0 ## Seconds into the morning, when the three are out of the house and on the road.
const SAWN := -1.9 ## How far back the piece of a board goes that comes up.

## Where things are, by the names that the visit uses.
const SPOTS: Dictionary[StringName, Vector3] = {
	&"door": Vector3(1.05, 1.7, -5.1), &"stove": Vector3(3.45, 1.4, -4.3), &"dresser": Vector3(10.5, 1.9, -4.7), &"cups": Vector3(10.4, 2.7, -4.8), &"milk": Vector3(9.2, 1.2, -4.4), &"window": Vector3(12.65, 2.7, -5.1),
	&"clock": Vector3(6.05, 3.6, -5.0), &"hooks": Vector3(3.3, 2.4, -4.9), &"kettle": Vector3(3.13, 1.7, -4.3), &"lamp": LAMP,
}

var shell: FarmShell
var things: FarmFurniture
var state: Object
var lamp: OmniLight3D
var lamp_glass: StandardMaterial3D
var halo: Sprite3D
var kettle_boils := 0.4 ## 0 to 1.
var still := 0.0 ## 1: the clock has stopped, and the steam hangs.
var key: StringName = &"his" ## Visit.key: his, rolls, below, rug, up or back. The way from the one to the other is shown here.
var dark := 0.0 ## 1: the lamp is out.
var door := 0.0 ## 0: shut. 1: open, with the night in it. watch() and wake() set it.
var day := 0.0 ## 1: the morning after.
var bare := 0.0 ## 1: he has had the table carried away.
var lifted: Node3D ## In the morning: the piece of board that comes up, with its origin at the middle of its left edge. Else null.
var cold := 0.0 ## 1: he has stopped being friendly.

var _mats: Dictionary[String, ShaderMaterial] = {}
var _below: Array[FarmBelow] = []
var _late := false ## Somebody new is in the light, who does not know yet where the faces are.
var _lit: Array[ShaderMaterial] = [] ## Everything the lamp falls on, above or below.
var _boards: Array[MeshInstance3D] = []
var _down := PackedFloat32Array() ## How far each board is pressed down, and how fast it moves.
var _speed := PackedFloat32Array()
var _drawn := PackedInt32Array()
var _rug: MeshInstance3D
var _rug_at := -1
var _rug_was := -2
var _table_to := 6.0
var _covers: Array[MeshInstance3D] = []
var _folded: MeshInstance3D
var _feet: Dictionary[int, PackedVector3Array] = {}
var _grains: MultiMesh
var _grain_at := PackedVector3Array()
var _grain_speed := PackedVector3Array()
var _grain_life := PackedFloat32Array()
var _next_grain := 0
var _env: Environment
var _window: OmniLight3D
var _doorway: OmniLight3D
var _morning: FarmMorning
var _up := -1 ## The board that is up in the morning, and how far.
var _up_for := 0.0
var _swings := 0.0 ## The lamp in the draught.
var _swing_speed := 0.0
var _ticks := 1.0 ## How far the pendulum still goes.
var _pose: StringName ## His, and since when.
var _pose_for := 0.0
var _aside := 0.0 ## Where the table goes when it is carried away, from where it stood.
var _chairs_back := 0.0 ## 1: both are out of the way of who carries it.
var _road: Node3D
var _far := 1.0
var _far_to := 1.0
var _marks: FarmMarks
var _key: Node3D
var _glint: Sprite3D
var _key_for := -1.0 ## How far it has come, 0 to 1. Below 0 he still has it.
var _time := 0.0
var _clock := 20.6 * 3600.0


func _ready() -> void:
	_down.resize(BOARDS)
	_speed.resize(BOARDS)
	_drawn.resize(BOARDS)
	_drawn.fill(-1)


## Puts the house up. Call it once, in the tree.
func build(s: Object) -> void:
	var axis: Dictionary[String, int] = {"beam": 0, "post": 1, "board": 2, "plain": 3, "plaster": 4, "earth": 5}
	for kind in axis:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/farm.gdshader")
		m.set_shader_parameter("grain_tex", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
		m.set_shader_parameter("along", axis[kind])
		_mats[kind] = m
		_lit.append(m)
	shell = FarmShell.new()
	add_child(shell)
	shell.build(self)
	things = FarmFurniture.new()
	add_child(things)
	things.build(self)
	for i in BOARDS:
		_boards.append(add(MeshKit.new(), "board", self))
		_boards[i].position.x = i
	_rug = add(MeshKit.new(), "beam", self)
	for i in 3:
		_covers.append(add(_blanket(i), "plain", self))
	_folded = add(MeshKit.new(), "plain", self)
	_light()
	_road = Node3D.new()
	var near := Scenery.glow_sprite(0.34)
	near.modulate = Color(1.0, 0.75, 0.42)
	_road.add_child(near)
	var wide := Scenery.glow_sprite(2.6)
	wide.modulate = Color(1.0, 0.62, 0.28, 0.45)
	_road.add_child(wide)
	for g: Sprite3D in [near, wide]:
		(g.material_override as StandardMaterial3D).no_depth_test = false
	add_child(_road)
	_morning = FarmMorning.new()
	add_child(_morning)
	_morning.build(self)
	_make_key()
	_marks = FarmMarks.new()
	add_child(_marks)
	_threads()
	_dust()
	for m in _lit:
		m.set_shader_parameter("hole", Vector4(KEY_CRACK, HOLE.x, HOLE.y, HOLE.z))
	show_state(s)
	things.table.position.x = _table_to
	_tell()


## A mesh in one of the materials of the house.
func add(kit: MeshKit, kind: String, parent: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	m.material_override = _mats[kind]
	parent.add_child(m)
	return m


## Brings a figure, or anything else that is drawn with matte.gdshader, into the light of this house.
func wear(who: Node) -> void:
	for n in who.find_children("*", "FarmBelow", true, false):
		_below.append(n as FarmBelow)
	for n in who.find_children("*", "GeometryInstance3D", true, false) + [who]:
		if not n is GeometryInstance3D:
			continue
		var m := (n as GeometryInstance3D).material_override as ShaderMaterial
		if m and m.shader == preload("res://shaders/matte.gdshader"):
			m.shader = preload("res://shaders/farm_matte.gdshader")
			m.set_shader_parameter("hole", Vector4(KEY_CRACK, HOLE.x, HOLE.y, HOLE.z))
			_lit.append(m)
			_late = true


func _light() -> void:
	_env = Diorama.night_air()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("0a1220")
	_env.ambient_light_energy = 0.10
	_env.fog_enabled = false
	_env.glow_intensity = 0.4
	_env.glow_hdr_threshold = 1.0
	_env.ssao_enabled = false # soft dirt in the corners does not go with ink
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	lamp = OmniLight3D.new()
	lamp.position = LAMP + Vector3(0, -0.05, 0)
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.omni_range = 15.0
	lamp.omni_attenuation = 0.75
	lamp.shadow_enabled = true
	lamp.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	lamp.shadow_bias = 0.09
	lamp.shadow_normal_bias = 2.0
	lamp.shadow_blur = 0.7
	add_child(lamp)
	_window = _outside(Vector3(12.6, 2.9, BACK + 0.7))
	_doorway = _outside(Vector3(1.03, 2.2, BACK - 0.75))


## What comes in from there.
func _outside(at: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color("7fa4d8")
	l.light_energy = 0.55
	l.omni_range = 3.4
	l.shadow_blur = 2.0
	add_child(l)
	return l


# --- The state ---------------------------------------------------------------------------------------------------

## The value of a flag of the rules, by its name.
func _flag(name_: String, other: int) -> int:
	var script := state.get_script() as Script
	while script:
		var all := script.get_script_constant_map()
		if all.has(name_):
			return all[name_]
		for k: String in all:
			if all[k] is Dictionary and (all[k] as Dictionary).has(name_) and (all[k] as Dictionary)[name_] is int:
				return all[k][name_]
		script = script.get_base_script()
	return other


func show_state(s: Object) -> void:
	state = s
	var creaks := _flag("CREAKS", 1)
	var nailed := _flag("NAILED", 2)
	var rug := _flag("RUG", 4)
	var boards: PackedByteArray = s.get("boards")
	var table := int(s.get("table"))
	_rug_at = -1
	for i in BOARDS:
		var f := int(boards[i])
		if f & rug and _rug_at < 0:
			_rug_at = i
		var covered := f & rug or (i >= table and i < table + 3)
		var look := (1 if f & creaks else 0) + (2 if f & nailed else 0) + (4 if f & nailed and covered else 0)
		if look != _drawn[i]:
			_drawn[i] = look
			_boards[i].mesh = _board(i, _loose(i), look & 2, look & 4)
	var bumps := _rug_at
	for i in 3:
		if _rug_at >= 0 and _loose(_rug_at + i):
			bumps += 100 << i
	if bumps != _rug_was:
		_rug_was = bumps
		_rug.visible = _rug_at >= 0
		if _rug_at >= 0:
			_rug.mesh = _rug_mesh()
			_rug.position.x = _rug_at
	_table_to = float(s.get("table"))
	var there: Array = s.get("clues")
	for id in things.clues:
		var on := false
		for c: Variant in there:
			on = on or String(c) == String(id)
		things.clues[id].visible = on
	var folk: Array = s.get("folk")
	var blankets: Array = s.get("blankets")
	var used := 0
	for i in _covers.size():
		_covers[i].visible = i < blankets.size() and bool(blankets[i])
		if _covers[i].visible:
			used += 1
			_covers[i].position = Vector3(float(folk[i]), GROUND, LIE)
	_folded.mesh = _pile(maxi(0, 2 - used - (1 if things.clues[&"blanket"].visible else 0)))
	_put_faces(folk)
	_send_light(s)


## Does this end stand up?
func _loose(i: int) -> bool:
	return i >= 0 and i < BOARDS and _drawn[i] & 3 == 1


static func _rise(z: float) -> float:
	return 0.20 * pow(smoothstep(-1.35, 0.03, z), 1.4)


## The light that falls through while nobody walks leaves their faces alone.
func _put_faces(folk: Array) -> void:
	var at := PackedVector3Array()
	for i in 3:
		at.append(Vector3(float(folk[i]) + 1.72, GROUND + 0.42, LIE) if i < folk.size() else Vector3(-9, 0, 0))
		if i < _below.size() and is_instance_valid(_below[i]): # they turn round, to have their heads together
			at[i] = _below[i].eyes_at()
	for m in _lit:
		m.set_shader_parameter("faces", at)


## Somebody comes along the road with a lantern. The fewer minutes there are, the nearer he is; at the gate there are none.
func _send_light(s: Object) -> void:
	var total: Variant = s.get("minutes_total")
	if total == null or float(total) <= 0.0:
		return
	_far_to = clampf(float(s.get("minutes_left")) / float(total), 0.0, 1.0)


## One board from the cut to the back wall. A loose one has its end up; a nailed one is flat, with new heads in it.
func _board(i: int, loose: bool, nailed: bool, covered: bool, part := Vector2(0.0, BACK)) -> ArrayMesh:
	var kit := MeshKit.new()
	var c := WOOD[(i * 7 + 2) % WOOD.size()]
	c = Color(c.r, c.g, c.b) * (0.90 + 0.2 * MeshKit.rnd(i, 8))
	var x0 := GAP * 0.5
	var x1 := 1.0 - GAP * 0.5
	var zs: Array[float] = [0.0, -0.18, -0.4, -0.7, -1.02, -1.2, -1.55, -1.9, -2.08, -3.4, BACK]
	var worn := func(z: float) -> float: # the edge beside the wide crack
		return (HOLE.z - GAP) * 0.5 * smoothstep(HOLE.x, HOLE.x + 0.12, z) * smoothstep(HOLE.y, HOLE.y - 0.12, z)
	var rise := func(z: float) -> float: return _rise(z) if loose else 0.0
	for k in zs.size() - 1:
		var a := zs[k]
		var b := zs[k + 1]
		if a > part.x + 0.001 or b < part.y - 0.001:
			continue
		var ya: float = rise.call(a)
		var yb: float = rise.call(b)
		var u := FarmShell.UNDER
		var la: float = x0 + (worn.call(a) if i == KEY_CRACK else 0.0)
		var lb: float = x0 + (worn.call(b) if i == KEY_CRACK else 0.0)
		var ra: float = x1 - (worn.call(a) if i == KEY_CRACK - 1 else 0.0)
		var rb: float = x1 - (worn.call(b) if i == KEY_CRACK - 1 else 0.0)
		kit.quad(Vector3(la, ya, a), Vector3(ra, ya, a), Vector3(rb, yb, b), Vector3(lb, yb, b), Vector3.UP, c)
		kit.quad(Vector3(la, ya + u, a), Vector3(ra, ya + u, a), Vector3(rb, yb + u, b), Vector3(lb, yb + u, b), Vector3.DOWN, c * 0.7)
		kit.quad(Vector3(la, ya, a), Vector3(lb, yb, b), Vector3(lb, yb + u, b), Vector3(la, ya + u, a), Vector3.LEFT, c * 0.6)
		kit.quad(Vector3(ra, ya, a), Vector3(rb, yb, b), Vector3(rb, yb + u, b), Vector3(ra, ya + u, a), Vector3.RIGHT, c * 0.6)
	var y: float = rise.call(0.0)
	var end := c.lerp(Color("d8b98c"), 0.55 if loose else 0.35)
	kit.quad(Vector3(x0, y, part.x), Vector3(x1, y, part.x), Vector3(x1, y + FarmShell.UNDER, part.x), Vector3(x0, y + FarmShell.UNDER, part.x), Vector3.BACK, end)
	if part.x < 0.0:
		return kit.mesh()
	for r in 2: # the rings of the tree
		kit.quad(Vector3(x0 + 0.1 + r * 0.05, y - 0.025 - r * 0.03, 0.002), Vector3(x1 - 0.1 - r * 0.07, y - 0.022 - r * 0.03, 0.002), Vector3(x1 - 0.1 - r * 0.07, y - 0.030 - r * 0.03, 0.002),
			Vector3(x0 + 0.1 + r * 0.05, y - 0.033 - r * 0.03, 0.002), Vector3.BACK, end * 0.72)
	if loose: # a split that opens a little further every winter
		kit.quad(Vector3(0.44, y + 0.003, 0), Vector3(0.50, y + 0.003, 0), Vector3(0.485, 0.003, -1.3), Vector3(0.475, 0.003, -1.3), Vector3.UP, Color("2c1f1a"))
	for z: float in [-0.32, -2.1, -4.4]:
		if z < part.y:
			continue
		for x: float in [0.24, 0.76]:
			if nailed:
				var steel := Color("eef4f8") if not covered else Color("8d8478") # it only catches the light where it can be seen
				kit.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)), [Vector2(0.115, 0.002), Vector2(0.115, 0.004), Vector2(0.0, 0.005)], 9, Color("e6cfa2") if not covered else c * 1.15) # where the hammer slipped
				kit.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)), [Vector2(0.062, 0.0), Vector2(0.058, 0.03), Vector2(0.0, 0.045)], 8, steel)
			elif not loose:
				kit.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)), [Vector2(0.034, 0.0), Vector2(0.0, 0.006)], 6, Color("4a3a30"))
	if nailed: # and at the cut they are seen going in
		for x: float in [0.24, 0.76]:
			kit.quad(Vector3(x - 0.055, 0.03, 0.006), Vector3(x + 0.055, 0.03, 0.006), Vector3(x + 0.055, -0.01, 0.006), Vector3(x - 0.055, -0.01, 0.006), Vector3.BACK, Color("eef4f8"))
			kit.tri(Vector3(x - 0.022, -0.01, 0.006), Vector3(x + 0.022, -0.01, 0.006), Vector3(x, -0.17, 0.006), Vector3.BACK, Color("d5dee6"))
	return kit.mesh()


func _rug_mesh() -> ArrayMesh:
	var kit := MeshKit.new()
	var stripes: Array[Color] = [Color("7c4a57"), Color("cdbfa8"), Color("4f6878"), Color("cdbfa8"), Color("7c4a57"), Color("93626a"), Color("4f6878"), Color("93626a")]
	var n := 26
	var xs: Array[float] = []
	for b in 3:
		for x: float in [0.06, 0.2, 0.5, 0.8]:
			xs.append(b + x)
	xs.append(2.94)
	var up := func(x: float, z: float) -> float: # it follows what is under it, so an end that stands up is still seen
		var b := clampi(floori(x), 0, 2)
		var own := _rise(z) if _loose(_rug_at + b) else 0.0
		var next := _rise(z) if _loose(_rug_at + b + (1 if x - b > 0.5 else -1)) else 0.0
		var edge := smoothstep(0.32, 0.0, minf(x - b, b + 1 - x))
		return 0.04 + maxf(own, lerpf(own, next, edge * 0.7))
	for i in n: # across the boards, as it is woven
		var z0 := 0.03 - i * 4.4 / n
		var z1 := 0.03 - (i + 1) * 4.4 / n
		var c := stripes[i % stripes.size()]
		for k in xs.size() - 1:
			var a := xs[k]
			var b := xs[k + 1]
			kit.quad(Vector3(a, up.call(a, z0), z0), Vector3(b, up.call(b, z0), z0), Vector3(b, up.call(b, z1), z1), Vector3(a, up.call(a, z1), z1), Vector3.UP, c)
	for k in xs.size() - 1: # it hangs over the cut, and so lies over nails and cracks there too
		var a := xs[k]
		var b := xs[k + 1]
		var ya: float = up.call(a, 0.03)
		var yb: float = up.call(b, 0.03)
		kit.quad(Vector3(a, ya, 0.031), Vector3(b, yb, 0.031), Vector3(b, yb - 0.13, 0.035), Vector3(a, ya - 0.13, 0.035), Vector3.BACK, stripes[5] if k % 2 else stripes[0])
		for q in 3:
			var x := lerpf(a, b, (q + 0.5) / 3.0)
			var y := lerpf(ya, yb, (q + 0.5) / 3.0) - 0.13
			kit.bar(Vector3(x, y, 0.035), Vector3(x + 0.01, y - 0.07, 0.04), 0.012, 0.008, 3, Color("cdbfa8"))
	return kit.mesh()


## Over somebody who lies with the head to the right.
func _blanket(i: int) -> MeshKit:
	var kit := MeshKit.new()
	var a := [Color("b98088"), Color("8c9ab0"), Color("b9a987")][i] as Color
	var tall := 0.38 if i == 2 else 0.60 # the last of the three is small
	var h := func(u: float, v: float) -> float:
		return 0.05 + tall * exp(-pow((v - 0.50) * 2.5, 4.0)) * (0.78 + 0.30 * u + 0.05 * sin(u * 9.0 + i)) + 0.02 * sin(u * 17.0 + v * 9.0)
	for x in 12:
		for z in 9:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (x + c.x) / 12.0
				var v := (z + c.y) / 9.0
				p.append(Vector3(-0.06 + u * (1.0 if i == 2 else 1.28), h.call(u, v), -0.62 + v * 1.50))
			kit.quad(p[0], p[1], p[2], p[3], Vector3.UP, a if x % 4 else Color("e6dccb")) # stripes, as on the one that hangs over the chair
	return kit


## The blankets that nobody has yet lie on a stool in the corner.
func _pile(n: int) -> ArrayMesh:
	var kit := MeshKit.new()
	var at := Vector3(13.35, 0, -3.3)
	kit.bar(at + Vector3(0, 0.62, 0), at + Vector3(0, 0.70, 0), 0.32, 0.32, 10, FarmFurniture.OAK)
	for i in 3:
		var a := TAU * i / 3.0
		kit.bar(at + Vector3(cos(a) * 0.28, 0, sin(a) * 0.28), at + Vector3(cos(a) * 0.17, 0.64, sin(a) * 0.17), 0.035, 0.035, 5, FarmFurniture.OAK * 0.85)
	for i in n:
		var c := [Color("b98088"), Color("8c9ab0")][i] as Color
		for k in 3:
			var y := 0.70 + i * 0.24 + k * 0.075
			kit.box(Transform3D(Basis.IDENTITY, at + Vector3(0, y + 0.036, 0)), Vector3(0.56 - 0.02 * k, 0.066, 0.42), c * (0.88 + 0.08 * k), 0.02, i * 3 + k)
	return kit.mesh()


# --- Light through the floor -------------------------------------------------------------------------------------

func _threads() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	for flat_ in 2:
		var kit := MeshKit.new()
		for n in range(2, BOARDS):
			var ends: Array[float] = [FarmShell.UNDER, GROUND]
			if flat_:
				var p: Array[Vector3] = []
				for y in ends:
					var k := (LAMP.y - y) / LAMP.y
					var x := LAMP.x + (n - LAMP.x) * k
					for side: float in [-1.0, 1.0]:
						p.append(Vector3(x + side * 0.08 * k, y, -0.02))
				kit.verts.append_array([p[0], p[1], p[3], p[0], p[3], p[2]])
				kit.uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
				for i in 6:
					kit.normals.append(Vector3.BACK)
					kit.colors.append(Color.WHITE)
				continue
			var q: Array[Vector3] = []
			for y in ends:
				var k := (LAMP.y - y) / LAMP.y
				for z: float in [0.0, BACK]:
					q.append(Vector3(LAMP.x + (n - LAMP.x) * k, y, z))
			kit.quad(q[0], q[1], q[3], q[2], Vector3.RIGHT, Color.WHITE)
		var m := MeshInstance3D.new()
		m.mesh = kit.mesh()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/farm_thread.gdshader")
		mat.set_shader_parameter("noise", tex)
		mat.set_shader_parameter("flat_", float(flat_))
		mat.render_priority = 2 + flat_
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_lit.append(mat)


func _dust() -> void:
	for falling in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		mm.mesh = q
		mm.instance_count = GRAINS if falling else 900
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(0, 0, 0, MeshKit.rnd(i, 4, 90)) if falling else Color(MeshKit.rnd(i, 1, 90), MeshKit.rnd(i, 2, 90), MeshKit.rnd(i, 3, 90), MeshKit.rnd(i, 4, 90)))
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/farm_dust.gdshader")
		mat.set_shader_parameter("drift", 0.0 if falling else 1.0)
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = mat
		inst.custom_aabb = AABB(Vector3(-1, -2, -6), Vector3(16, 3, 7))
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not falling:
			Graphics.thin(inst)
		add_child(inst)
		_lit.append(mat)
		if falling:
			_grains = mm
	_grain_at.resize(GRAINS)
	_grain_speed.resize(GRAINS)
	_grain_life.resize(GRAINS)


## Tells everything that is lit where the light is, how wide the cracks are, and what stands on them.
func _tell() -> void:
	if _late or not _below.is_empty():
		_late = false
		_put_faces(state.get("folk"))
	var gaps := PackedFloat32Array()
	gaps.resize(BOARDS + 1)
	for n in BOARDS + 1:
		var a := _down[n - 1] if n > 0 else 0.0
		var b := _down[n] if n < BOARDS else 0.0
		var loose := _loose(n - 1) or _loose(n)
		gaps[n] = 0.0 if n == 0 or n == BOARDS else GAP + (0.008 if loose else 0.0) + minf(0.11, absf(a - b) * 1.5)
	var shades := PackedVector4Array()
	var x := things.table.position.x
	var from := lamp.position
	# the shadow of the table, from the lamp to the floor
	var k := from.y / (from.y - FarmFurniture.TABLE_TOP)
	shades.append(Vector4(from.x + (x + FarmFurniture.TABLE_LEFT - from.x) * k, from.x + (x + 3.0 - FarmFurniture.TABLE_LEFT - from.x) * k, from.z + (FarmFurniture.TABLE_Z - FarmFurniture.TABLE_DEEP - from.z) * k, from.z + (FarmFurniture.TABLE_Z + FarmFurniture.TABLE_DEEP - from.z) * k))
	if _rug_at >= 0:
		shades.append(Vector4(_rug_at + 0.05, _rug_at + 2.95 * _rug.scale.x, -4.42, 0.03))
	for who in _feet:
		for p in _feet[who]:
			if p.y < 0.3 and shades.size() < 12:
				shades.append(Vector4(p.x - 0.17, p.x + 0.17, p.z - 0.30, p.z + 0.30))
	while shades.size() < 12:
		shades.append(Vector4.ZERO)
	var power := (1.0 - dark) * (1.0 + 0.022 * sin(_time * 9.1) * sin(_time * 3.7) + 0.012 * sin(_time * 23.0))
	if not _calm(): # the flame ducks in the draught
		power *= 1.0 - door * (1.0 - day) * (0.16 + 0.10 * sin(_time * 17.0) * sin(_time * 6.1))
	lamp.light_energy = 5.2 * power
	lamp.light_color = Color(1.0, 0.72, 0.42).lerp(Color(0.86, 0.84, 0.80), cold * 0.6)
	if lamp_glass:
		lamp_glass.albedo_color = Color(1.9, 1.25, 0.62) * maxf(0.03, power)
		halo.modulate.a = 0.30 * power
	for m in _lit:
		m.set_shader_parameter("gaps", gaps)
		m.set_shader_parameter("shades", shades)
		m.set_shader_parameter("lamp_power", power)
		m.set_shader_parameter("mood", cold)
		m.set_shader_parameter("lamp", from)
		m.set_shader_parameter("day", day)
		m.set_shader_parameter("door", door)
		m.set_shader_parameter("bare", bare)
		m.set_shader_parameter("lifted", Vector2(_up + 0.5, _up_for * day))


# --- Whoever walks on it -----------------------------------------------------------------------------------------

## Where the feet of somebody are now, every frame. Nothing for who has gone. They cover the cracks they stand on.
func feet(who: int, at: PackedVector3Array) -> void:
	_feet[who] = at


## A boot comes down here. hard: 0 to 1.
func tread(at: Vector3, hard := 0.6) -> void:
	var b := clampi(floori(at.x), 0, BOARDS - 1)
	_speed[b] += 1.5 * hard * (1.6 if _loose(b) else 0.35 if _drawn[b] >= 2 else 1.0)
	if _rug_at >= 0 and b >= _rug_at and b < _rug_at + 3:
		hard *= 0.35
	for side in 2: # it comes out of the two cracks beside the boot
		var n := b + side
		if n < 2 or n > 13:
			continue
		for i in roundi(13 * hard * Graphics.share() + 2):
			var g := _next_grain
			_next_grain = (_next_grain + 1) % GRAINS
			var z := clampf(at.z + (randf() - 0.5) * 0.9, BACK + 0.1, -0.05)
			_grain_at[g] = Vector3(n + (randf() - 0.5) * 0.06, FarmShell.UNDER - 0.02, z)
			_grain_speed[g] = Vector3((n - LAMP.x) * 0.04 + (randf() - 0.5) * 0.14, -0.12 - 0.55 * randf(), (randf() - 0.5) * 0.10)
			_grain_life[g] = 1.0


func _process(dt: float) -> void:
	if state == null:
		return
	dt = minf(dt, 0.05)
	_time += dt
	var load_ := PackedFloat32Array()
	load_.resize(BOARDS)
	for who in _feet:
		for p in _feet[who]:
			if p.y < 0.12:
				load_[clampi(floori(p.x), 0, BOARDS - 1)] += 0.5
	for i in BOARDS:
		var give: float = 0.075 if _loose(i) else 0.012 if _drawn[i] >= 2 else 0.035
		var want := minf(1.0, load_[i]) * give
		_speed[i] += ((want - _down[i]) * 260.0 - _speed[i] * 17.0) * dt
		_down[i] = clampf(_down[i] + _speed[i] * dt, -0.03, 0.12)
		_boards[i].position.y = -_down[i]
	_run_table(dt)
	_run_door(dt)
	things.breathe(dt, still)
	_run_clock(dt)
	_far = lerpf(_far, _far_to, 1.0 - exp(-dt * 0.8))
	_run_key(dt)
	_road.position = Vector3(-2.6 - 5.0 * _far, 0.55 + 0.9 * _far + 0.03 * sin(_time * 5.2), lerpf(-4.2, -20.0, _far))
	_road.scale = Vector3.ONE * lerpf(1.0, 0.75, _far)
	for i in GRAINS:
		if _grain_life[i] <= 0.0:
			continue
		var p := _grain_at[i]
		_grain_speed[i] = _grain_speed[i].lerp(Vector3(sin(_time * 1.3 + i) * 0.05, -0.10 - 0.42 * MeshKit.rnd(i, 6, 90), 0), 1.0 - exp(-dt * 1.6))
		p += _grain_speed[i] * dt
		_grain_life[i] -= dt * 0.17
		if p.y < GROUND + 0.05:
			p.y = GROUND + 0.05
			_grain_life[i] -= dt * 1.5
		_grain_at[i] = p
		_grains.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		_grains.set_instance_custom_data(i, Color(clampf(_grain_life[i] * 2.0, 0.0, 1.0), 0, 0, MeshKit.rnd(i, 4, 90)))
	_tell()


func _run_clock(dt: float) -> void:
	_clock += dt * (1.0 - still) * 6.0
	things.minute.rotation.z = -TAU * fmod(_clock / 3600.0, 1.0)
	things.hour.rotation.z = -TAU * fmod(_clock / 43200.0, 1.0)
	_ticks = move_toward(_ticks, 1.0 - still, dt * 1.6) # it does not hang still from one moment to the next
	things.pendulum.rotation.z = 0.22 * sin(_time * PI) * _ticks


# --- The door, the table and the morning ------------------------------------------------------------------------

static func _calm() -> bool:
	return bool(Settings.get_value("calm"))


## Everything as it is in the evening: shut, dark outside, and every board and table in its place.
func evening() -> void:
	door = 0.0
	day = 0.0
	bare = 0.0
	dark = 0.0
	_ticks = 1.0
	_pose = &""
	_chairs_back = 0.0
	_rug.scale.x = 1.0
	if _up >= 0:
		_drawn[_up] = -1
		_up = -1
		_up_for = 0.0
		lifted.queue_free()
		lifted = null
		_rug_was = -2
	_morning.show_at(0.0, 0.0)
	if state:
		show_state(state)
		things.table.position = Vector3(_table_to, 0, FarmFurniture.TABLE_Z)
		_run_table(0.0)


## The visit goes on: the door with whoever comes and goes, as long as it is heard, and the table when he has found them.
func watch(visit: Object, dt: float) -> void:
	var pose: StringName = visit.officer.pose
	_pose_for = _pose_for + dt if pose == _pose else 0.0
	_pose = pose
	door = 0.0
	if pose == &"enter":
		door = smoothstep(0.0, 0.5, _pose_for) * smoothstep(1.3, 0.85, _pose_for)
	elif pose == &"outside" and visit.beat == &"leave":
		door = smoothstep(0.0, 0.4, _pose_for) * smoothstep(1.1, 0.7, _pose_for)
	if visit.beat == &"table" and pose == &"point" or visit.over == &"found":
		if _chairs_back == 0.0:
			_aside = _free_side()
		var end: bool = visit.over == &"found" and pose != &"point"
		_chairs_back = maxf(_chairs_back, 1.0 if end else smoothstep(0.0, 0.8, _pose_for))
		bare = maxf(bare, 1.0 if end else smoothstep(0.8, 4.0, _pose_for))
		if _rug_at >= 0 and absf(_rug_at - _table_to) < 3.0: # what lies under it is rolled up as well
			_rug.scale.x = lerpf(1.0, 0.08, smoothstep(0.4, 1.0, bare))


## To which side the table goes: where the fewest of them lie, and not through a wall.
func _free_side() -> float:
	var best := 0.0
	var least := 99.0
	for by: float in [3.0, -3.0]:
		var to := clampf(_table_to + by, 0.0, BOARDS - 3.0)
		var over := 3.0 * (3.0 - absf(to - _table_to))
		for f: Variant in state.get("folk"):
			over += maxf(0.0, minf(to + 3.0, float(f) + 2.0) - maxf(to, float(f)))
		if over < least:
			least = over
			best = to - _table_to
	return best


## The table goes to its boards. When it is carried away the chairs stay: each a step back, and the one in the way against
## the wall.
func _run_table(dt: float) -> void:
	var t := things.table
	if bare > 0.0:
		t.position = Vector3(_table_to + _aside * bare, 0.2 * smoothstep(0.0, 0.12, bare) * smoothstep(1.0, 0.88, bare), FarmFurniture.TABLE_Z)
	else:
		t.position = Vector3(lerpf(t.position.x, _table_to, 1.0 - exp(-dt * 7.0)), 0, FarmFurniture.TABLE_Z)
	for i in 2:
		var home := FarmFurniture.SEAT if i == 0 else 3.0 - FarmFurniture.SEAT
		var side := -1.0 if i == 0 else 1.0
		var to := Vector3(clampf(_table_to + home + side * 0.9, 0.45, BOARDS - 0.45), 0, 0)
		if side * _aside > 0.0:
			to.z = -1.17
			for thing: Vector3 in [FarmFurniture.STOVE, FarmFurniture.MILK]:
				if absf(to.x - thing.x) < 1.15:
					to.x = thing.x + 1.2 * (1.0 if to.x > thing.x else -1.0)
		var stays := Vector3(t.position.x - _table_to, t.position.y, 0.0) if bare > 0.0 else Vector3.ZERO
		things.chairs[i].position = Vector3(home, 0, 0).lerp(to - Vector3(_table_to, 0, 0), _chairs_back) - stays


## Which board he lifts in the morning: the one over the head of the first of them.
func lifted_board() -> int:
	return int((state.get("folk") as Array)[0]) + 1


## The morning after, t seconds in: the lamp is out, the door open, a board comes up, and it goes on getting light.
func wake(t: float) -> void:
	if _up < 0:
		_up = lifted_board()
		_boards[_up].mesh = _board(_up, false, false, false, Vector2(SAWN, BACK))
		lifted = Node3D.new()
		add_child(lifted)
		var piece := add(MeshKit.new(), "board", lifted)
		piece.mesh = _board(_up, false, false, false, Vector2(0.0, SAWN))
		piece.position = -Vector3(GAP * 0.5, 0, SAWN * 0.5)
		if _rug_at >= 0 and _up >= _rug_at and _up < _rug_at + 3:
			_rug.visible = false
	dark = smoothstep(0.0, 1.8, t)
	day = 0.6 * dark + 0.4 * smoothstep(1.0, AWAY - 2.0, t)
	door = smoothstep(0.4, 1.9, t)
	still = 0.0
	cold = 0.0
	bare = 0.0
	_chairs_back = 0.0
	_rug.scale.x = 1.0
	kettle_boils = 0.0
	key = &"his"
	_up_for = smoothstep(2.8, 4.6, t)
	var k := _up_for
	var right := 1.0 if _up < BOARDS - 2 else -1.0
	lifted.transform = Transform3D(Basis(Vector3.UP, -0.16 * k * right) * Basis(Vector3.BACK, 0.5 * sin(k * PI) * right),
		Vector3(_up + GAP * 0.5 + 1.12 * k * right, 0.12 * smoothstep(0.0, 0.3, k) + 0.75 * sin(k * PI), SAWN * 0.5))
	_morning.show_at(day, t)


func _run_door(dt: float) -> void:
	things.door.rotation.y = -1.6 * door
	shell.wet.visible = door > 0.01
	var pull := 0.0 if _calm() or day > 0.5 else door * (0.75 + 0.5 * sin(_time * 5.3))
	_swing_speed += (pull * 2.6 - _swings * 21.0 - _swing_speed * 0.9) * dt
	_swings += _swing_speed * dt
	things.lamp.rotation.z = _swings
	var long := FarmShell.HIGH - 0.02 - LAMP.y
	lamp.position = Vector3(LAMP.x + sin(_swings) * long, FarmShell.HIGH - 0.02 - cos(_swings) * long - 0.05, LAMP.z)
	_window.light_energy = lerpf(0.55, 1.5, day)
	_window.omni_range = lerpf(3.4, 9.0, day)
	_doorway.light_energy = door * lerpf(0.5, 1.9, day)
	_doorway.omni_range = lerpf(3.4, 9.0, day)
	_doorway.visible = door > 0.01
	for l: OmniLight3D in [_window, _doorway]:
		l.light_color = Color("7fa4d8").lerp(Color("c3d2dc"), day)
		l.shadow_enabled = day > 0.0 # or it would shine through the floor
	for m: ShaderMaterial in [shell.pane, shell.beyond]:
		m.set_shader_parameter("day", day)
	_env.background_color = Color("0a1220").lerp(Color("6f797f"), day)
	_env.ambient_light_energy = lerpf(0.10, 0.22, day)
	_road.visible = day < 0.01


# --- The key of his watch ----------------------------------------------------------------------------------------

func _make_key() -> void:
	_key = Node3D.new()
	add_child(_key)
	var kit := MeshKit.new()
	var brass := Color("e8cf8e")
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		kit.bar(Vector3(cos(a) * 0.05 - 0.06, sin(a) * 0.05, 0), Vector3(cos(b) * 0.05 - 0.06, sin(b) * 0.05, 0), 0.014, 0.014, 5, brass)
	kit.bar(Vector3(-0.01, 0, 0), Vector3(0.12, 0, 0), 0.016, 0.016, 6, brass)
	kit.box(Transform3D(Basis.IDENTITY, Vector3(0.10, -0.03, 0)), Vector3(0.035, 0.05, 0.02), brass)
	add(kit, "plain", _key)
	_glint = Scenery.glow_sprite(0.40)
	_glint.modulate = Color(1.0, 0.86, 0.55, 0.0)
	add_child(_glint)
	_key.visible = false


## Is there something over the wide crack? Then the key stays above.
func crack_covered() -> bool:
	return _rug_at >= 0 and _rug_at <= KEY_CRACK and _rug_at + 3 > KEY_CRACK


## Where the key is. k: 0 it slips from his hand, 0.6 it is at the crack, 1 it lies still. Below 0 he has it.
static func key_at(k: float, covered: bool) -> Vector3:
	var edge := Vector3(KEY_CRACK, 0.05, (HOLE.x + HOLE.y) * 0.5)
	if k < 0.18: # down, with one small bounce
		var u := k / 0.18
		return KEY_FROM + Vector3(-0.1 * u, 1.9 * (1.0 - u * u) + 0.05, 0.05 * u)
	if k < 0.6 or covered: # and round in a curve, slower and slower
		var u := clampf((k - 0.18) / 0.42, 0.0, 1.0)
		var on := 1.0 - (1.0 - u) * (1.0 - u)
		var from := KEY_FROM + Vector3(-0.1, 0.05, 0.05)
		var p := from.lerp(edge + Vector3(0.40 if covered else 0.0, 0, 0), on)
		p.y += _rise(p.z) * (1.0 - smoothstep(0.8, 1.0, absf(p.x - KEY_CRACK - 0.5) * 2.0)) + (0.05 if covered else 0.0) # over whatever stands up there
		return p + Vector3(0, 0.10 * absf(sin(u * 9.0)) * (1.0 - u) * (1.0 - u), 0.45 * sin(on * PI))
	var u := (k - 0.6) / 0.4
	var fall := minf(1.0, u / 0.55)
	var low := Vector3(KEY_CRACK + 0.25, KEY_LIES.y, KEY_LIES.z - 0.1)
	if fall < 1.0:
		return Vector3(lerpf(edge.x, low.x, fall), lerpf(edge.y, low.y, fall * fall), lerpf(edge.z, low.z, fall))
	var slide := smoothstep(0.55, 1.0, u)
	return low.lerp(KEY_LIES, slide) + Vector3(0, 0.12 * sin(slide * PI), 0)


func _run_key(dt: float) -> void:
	match key:
		&"rolls":
			_key_for = minf(0.6, maxf(0.0, _key_for) + dt * 0.6 / KEY_ROLLS)
		&"rug":
			_key_for = 0.6
		&"below":
			_key_for = minf(1.0, maxf(0.6, _key_for) + dt * 0.4 / KEY_FALLS)
		&"up": # a small hand reaches it through the crack
			_key_for = maxf(0.6, _key_for - dt * 0.4 / 1.2) if _key_for >= 0.0 else 0.6
		_:
			_key_for = -1.0
	_key.visible = _key_for >= 0.0
	_glint.modulate.a = 0.0
	if not _key.visible:
		return
	_key.position = key_at(_key_for, crack_covered())
	if key == &"up": # and lays it down beside it
		_key.position += Vector3(0.16, 0.02, 0.0) * (1.0 - smoothstep(0.6, 0.7, _key_for))
	var rolls := 1.0 - smoothstep(0.35, 0.6, _key_for) if key == &"rolls" else sin(inverse_lerp(0.6, 1.0, _key_for) * PI) * 0.5
	_key.rotation = Vector3(-1.2 + rolls * 1.2, 0.5 - _key_for * 3.0, _key_for * 40.0 * float(rolls > 0.01))
	_glint.position = _key.position + Vector3(0, 0.03, 0.06)
	_glint.modulate.a = (smoothstep(0.9, 1.0, _key_for) if key == &"below" else 0.35) * (0.5 + 0.5 * pow(maxf(0.0, sin(_time * 1.7)), 6.0))


## Which boards of the hollow can be seen into from above through the crack. The light falls aslant, away from the lamp, and he
## looks along it: whoever lies under one of these has it on them. Nothing while the rug is over it.
func seen_below() -> PackedInt32Array:
	var out := PackedInt32Array()
	if crack_covered():
		return out
	var to := LAMP.x + (KEY_CRACK - LAMP.x) * (LAMP.y + DEEP - 0.1) / LAMP.y
	for b in range(KEY_CRACK, ceili(to)):
		out.append(b)
	return out


# --- What he will do -------------------------------------------------------------------------------------------

## Shows a line of FarmPlace.plan(): the way he takes, what he sees from there and how far he listens. {} takes it away.
func point(beat: Dictionary) -> void:
	_marks.show_beat(self, beat)


func show_ear(at: int, far: int) -> void:
	_marks.show_ear(self, at, far)


func show_aim(boards: Array, below := false, good := true) -> void:
	_marks.show_aim(boards, below, good)


# --- Where is what -----------------------------------------------------------------------------------------------

## Where something is, by its name: SPOTS; his_chair and my_chair, at the floor; table, glass and notebook, on its top; a clue;
## key, where the wide crack is, and key_below, where it ends up; board_7, where somebody stands there; folk_0 to folk_2, the middle of where they lie.
func spot(name_: StringName) -> Vector3:
	if SPOTS.has(name_):
		return SPOTS[name_]
	var x := float(state.get("table"))
	match name_:
		&"table":
			return Vector3(x + 1.5, FarmFurniture.TABLE_TOP, FarmFurniture.TABLE_Z)
		&"key":
			return Vector3(KEY_CRACK, 0, (HOLE.x + HOLE.y) * 0.5)
		&"key_below":
			return KEY_LIES
		&"notebook":
			return Vector3(x + 0.95, FarmFurniture.TABLE_TOP, FarmFurniture.TABLE_Z + 0.2)
		&"glass":
			return Vector3(x + 1.2, FarmFurniture.TABLE_TOP, FarmFurniture.TABLE_Z + 0.5)
		&"his_chair":
			return Vector3(x + FarmFurniture.SEAT, 0, FarmFurniture.TABLE_Z)
		&"my_chair":
			return Vector3(x + 3.0 - FarmFurniture.SEAT, 0, FarmFurniture.TABLE_Z)
	if things.clues.has(name_):
		return things.clues[name_].global_position
	var parts := String(name_).split("_")
	if parts[0] == "board":
		return on_board(float(parts[1]))
	if parts[0] == "folk":
		return Vector3(float((state.get("folk") as Array)[int(parts[1])]) + 1.0, GROUND, LIE)
	push_error("The farmhouse has no " + name_)
	return Vector3.ZERO


static func board_x(board: float) -> float:
	return board + 0.5


## Where somebody stands whose rules say that he is at this board. 3.5 is between the middles of 3 and 4.
func on_board(board: float) -> Vector3:
	return Vector3(board_x(clampf(board, 0.0, BOARDS - 1.0)), 0, WALK)


## The board under the mouse, or -1. Anywhere over it or under it counts: the walls and the hollow belong to a board too.
func board_at(mouse: Vector2) -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return -1
	var from := cam.project_ray_origin(mouse)
	var dir := cam.project_ray_normal(mouse)
	if dir.y < 0.0: # first where the floor itself is hit
		var p := from + dir * (-from.y / dir.y)
		if p.z <= 0.0 and p.z >= BACK and p.x >= 0.0 and p.x < BOARDS:
			return int(p.x)
	var cut := from + dir * (-from.z / dir.z)
	return int(cut.x) if cut.x >= 0.0 and cut.x < BOARDS and cut.y > GROUND - 0.3 and cut.y < FarmShell.HIGH else -1


## What can be read off the floor now.
func creaks(board: int) -> bool:
	return _loose(board)


## New nails in this board, and nothing over them.
func shows_nails(board: int) -> bool:
	return board >= 0 and board < BOARDS and _drawn[board] & 6 == 2


## Does this clue still lie about?
func lies(clue: StringName) -> bool:
	return things.clues.has(clue) and things.clues[clue].visible


func folk_count() -> int:
	return (state.get("folk") as Array).size()


## What the line that is pointed at finds here: creak, nail, breath, or clues.
func found() -> Array[StringName]:
	return _marks.caught


## Where the key is to be seen now, or INF.
func key_now() -> Vector3:
	return _key.position if _key.visible else Vector3(INF, INF, INF)


## How far a board is pressed down now.
func gives(board: int) -> float:
	return _down[board]


## Which of the three is under the mouse, or -1.
func folk_at(mouse: Vector2) -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null or state == null:
		return -1
	var from := cam.project_ray_origin(mouse)
	var dir := cam.project_ray_normal(mouse)
	var p := from + dir * ((LIE - from.z) / dir.z)
	if p.y > FarmShell.UNDER or p.y < GROUND - 0.15:
		return -1
	var folk: Array = state.get("folk")
	for i in folk.size():
		if p.x >= float(folk[i]) and p.x < float(folk[i]) + 2.0:
			return i
	return -1
