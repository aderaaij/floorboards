class_name FarmRoom
extends Node3D
## The kitchen of the farmhouse, and what is under it. Everything that belongs to the evening can be read off it: boards that
## creak, nails, the rug, what still lies about, where the table stands, who has a blanket. It knows no rules; it draws the
## state it is given. x counts boards from the left, y is 0 on the floor, and the house is cut open along z = 0.

const BOARDS := 14
const LAMP := Vector3(7.5, 4.2, -2.6)
const BACK := FarmShell.BACK
const GROUND := FarmShell.GROUND
const MAN := 2.0 ## How big to make the figures.
const FOLK := 2.05
const PATH_Z := -1.55 ## Where people walk, before the stove and behind nothing.
const FOLK_Z := -1.25 ## Where the three of them lie.
const WOOD: Array[Color] = [Color("a8805a"), Color("9c7552"), Color("b08a62"), Color("a07a58"), Color("967052")]
const GAP := 0.05
const GRAINS := 220

## Where things are, by the names that the visit uses.
const SPOTS: Dictionary[StringName, Vector3] = {
	&"door": Vector3(1.0, 0, -3.9), &"stove": Vector3(3.4, 0, -2.9), &"dresser": Vector3(10.35, 0, -3.55), &"window": Vector3(12.65, 0, -3.9),
	&"clock": Vector3(6.05, 3.5, -5.0), &"hooks": Vector3(3.3, 2.4, -4.9), &"kettle": Vector3(3.13, 1.7, -4.3), &"lamp": LAMP,
}

var shell: FarmShell
var things: FarmFurniture
var state: Object
var lamp: OmniLight3D
var lamp_glass: StandardMaterial3D
var halo: Sprite3D
var kettle_boils := 0.4 ## 0 to 1.
var still := 0.0 ## 1: the clock has stopped, and the steam hangs.
var dark := 0.0 ## 1: the lamp is out.
var cold := 0.0 ## 1: he has stopped being friendly.

var _mats: Dictionary[String, ShaderMaterial] = {}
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
	_threads()
	_dust()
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
	for n in who.find_children("*", "GeometryInstance3D", true, false) + [who]:
		if not n is GeometryInstance3D:
			continue
		var m := (n as GeometryInstance3D).material_override as ShaderMaterial
		if m and m.shader == preload("res://shaders/matte.gdshader"):
			m.shader = preload("res://shaders/farm_matte.gdshader")
			_lit.append(m)


func _light() -> void:
	_env = Diorama.night_air()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("0a1220")
	_env.ambient_light_energy = 0.10
	_env.fog_enabled = false
	_env.glow_intensity = 0.65
	_env.glow_hdr_threshold = 1.0
	_env.ssao_intensity = 2.2
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	lamp = OmniLight3D.new()
	lamp.position = LAMP + Vector3(0, -0.05, 0)
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.omni_range = 15.0
	lamp.omni_attenuation = 0.75
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.04
	lamp.shadow_blur = 1.6
	add_child(lamp)
	var night := OmniLight3D.new() # what comes in at the window
	night.position = Vector3(12.6, 2.9, BACK + 0.7)
	night.light_color = Color("7fa4d8")
	night.light_energy = 0.55
	night.omni_range = 3.4
	add_child(night)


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
	_rug_at = -1
	for i in BOARDS:
		var f := int(boards[i])
		if f & rug and _rug_at < 0:
			_rug_at = i
		var look := (1 if f & creaks else 0) + (2 if f & nailed else 0)
		if look != _drawn[i]:
			_drawn[i] = look
			_boards[i].mesh = _board(i, look & 1 and not look & 2, look & 2)
	if _rug_at != _rug_was:
		_rug_was = _rug_at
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
			_covers[i].position = Vector3(float(folk[i]), GROUND, FOLK_Z)
	_folded.mesh = _pile(2 - used)


## One board from the cut to the back wall. A loose one has its end up; a nailed one is flat, with new heads in it.
func _board(i: int, loose: bool, nailed: bool) -> ArrayMesh:
	var kit := MeshKit.new()
	var c := WOOD[(i * 7 + 2) % WOOD.size()]
	c = Color(c.r, c.g, c.b) * (0.90 + 0.2 * MeshKit.rnd(i, 8))
	var x0 := GAP * 0.5
	var x1 := 1.0 - GAP * 0.5
	var zs: Array[float] = [0.0, -0.18, -0.4, -0.7, -1.1, -1.7, -3.4, BACK]
	var rise := func(z: float) -> float: return 0.17 * pow(smoothstep(-1.25, 0.03, z), 1.5) if loose else 0.0
	for k in zs.size() - 1:
		var a := zs[k]
		var b := zs[k + 1]
		var ya: float = rise.call(a)
		var yb: float = rise.call(b)
		var u := FarmShell.UNDER
		kit.quad(Vector3(x0, ya, a), Vector3(x1, ya, a), Vector3(x1, yb, b), Vector3(x0, yb, b), Vector3.UP, c)
		kit.quad(Vector3(x0, ya + u, a), Vector3(x1, ya + u, a), Vector3(x1, yb + u, b), Vector3(x0, yb + u, b), Vector3.DOWN, c * 0.7)
		kit.quad(Vector3(x0, ya, a), Vector3(x0, yb, b), Vector3(x0, yb + u, b), Vector3(x0, ya + u, a), Vector3.LEFT, c * 0.6)
		kit.quad(Vector3(x1, ya, a), Vector3(x1, yb, b), Vector3(x1, yb + u, b), Vector3(x1, ya + u, a), Vector3.RIGHT, c * 0.6)
	var y: float = rise.call(0.0)
	var end := c.lerp(Color("d8b98c"), 0.55 if loose else 0.35)
	kit.quad(Vector3(x0, y, 0), Vector3(x1, y, 0), Vector3(x1, y + FarmShell.UNDER, 0), Vector3(x0, y + FarmShell.UNDER, 0), Vector3.BACK, end)
	for r in 3: # the rings of the tree
		kit.quad(Vector3(x0 + 0.1 + r * 0.05, y - 0.035 - r * 0.035, 0.002), Vector3(x1 - 0.1 - r * 0.07, y - 0.03 - r * 0.035, 0.002), Vector3(x1 - 0.1 - r * 0.07, y - 0.042 - r * 0.035, 0.002),
			Vector3(x0 + 0.1 + r * 0.05, y - 0.047 - r * 0.035, 0.002), Vector3.BACK, end * 0.72)
	if loose: # a split that opens a little further every winter
		kit.quad(Vector3(0.44, y + 0.003, 0), Vector3(0.50, y + 0.003, 0), Vector3(0.485, 0.003, -1.3), Vector3(0.475, 0.003, -1.3), Vector3.UP, Color("2c1f1a"))
	for z: float in [-0.32, -2.1, -4.4]:
		for x: float in [0.24, 0.76]:
			if nailed:
				kit.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)), [Vector2(0.115, 0.002), Vector2(0.115, 0.004), Vector2(0.0, 0.005)], 9, Color("e6cfa2")) # where the hammer slipped
				kit.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)), [Vector2(0.062, 0.0), Vector2(0.058, 0.03), Vector2(0.0, 0.045)], 8, Color("eef4f8"))
			elif not loose:
				kit.lathe(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)), [Vector2(0.034, 0.0), Vector2(0.0, 0.006)], 6, Color("4a3a30"))
	if nailed: # and at the cut they are seen going in
		for x: float in [0.24, 0.76]:
			kit.quad(Vector3(x - 0.055, 0.03, 0.006), Vector3(x + 0.055, 0.03, 0.006), Vector3(x + 0.055, -0.01, 0.006), Vector3(x - 0.055, -0.01, 0.006), Vector3.BACK, Color("eef4f8"))
			kit.tri(Vector3(x - 0.022, -0.01, 0.006), Vector3(x + 0.022, -0.01, 0.006), Vector3(x, -0.21, 0.006), Vector3.BACK, Color("d5dee6"))
	return kit.mesh()


func _rug_mesh() -> ArrayMesh:
	var kit := MeshKit.new()
	var stripes: Array[Color] = [Color("7c4a57"), Color("cdbfa8"), Color("4f6878"), Color("cdbfa8"), Color("7c4a57"), Color("93626a"), Color("4f6878"), Color("93626a")]
	var n := 26
	for i in n: # across the boards, as it is woven
		var z0 := -0.02 - i * 4.4 / n
		var z1 := -0.02 - (i + 1) * 4.4 / n
		var c := stripes[i % stripes.size()]
		var w0 := 0.02 * sin(i * 1.3)
		kit.quad(Vector3(0.05 + w0, 0.045, z0), Vector3(2.95 + w0, 0.045, z0), Vector3(2.95 + w0, 0.045, z1), Vector3(0.05 + w0, 0.045, z1), Vector3.UP, c)
		for x: float in [0.05 + w0, 2.95 + w0]:
			kit.quad(Vector3(x, 0.045, z0), Vector3(x, 0.045, z1), Vector3(x, 0.0, z1), Vector3(x, 0.0, z0), Vector3(x - 1.5, 0, 0), c * 0.7)
	# it hangs over the cut, and so lies over nails and cracks there too
	for i in 12:
		var x := 0.05 + i * 2.9 / 12.0
		var c := stripes[0] if i % 2 else stripes[5]
		kit.quad(Vector3(x, 0.05, 0.03), Vector3(x + 2.9 / 12.0, 0.05, 0.03), Vector3(x + 2.9 / 12.0, -0.09, 0.035), Vector3(x, -0.09, 0.035), Vector3.BACK, c)
		kit.quad(Vector3(x, 0.05, 0.03), Vector3(x + 2.9 / 12.0, 0.05, 0.03), Vector3(x + 2.9 / 12.0, 0.05, -0.05), Vector3(x, 0.05, -0.05), Vector3.UP, c)
		for k in 3:
			kit.bar(Vector3(x + 0.04 + k * 0.08, -0.09, 0.035), Vector3(x + 0.045 + k * 0.08, -0.17, 0.04), 0.011, 0.008, 3, Color("cdbfa8"))
	return kit.mesh()


## Over somebody who lies with the head to the right.
func _blanket(i: int) -> MeshKit:
	var kit := MeshKit.new()
	var a := [Color("7f8ba3"), Color("8d7f94"), Color("7d9290")][i] as Color
	var h := func(u: float, v: float) -> float:
		return 0.05 + 0.40 * exp(-pow((v - 0.5) * 3.4, 2.0)) * (0.75 + 0.25 * sin(u * 5.0 + i)) + 0.02 * sin(u * 17.0 + v * 9.0)
	for x in 12:
		for z in 9:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (x + c.x) / 12.0
				var v := (z + c.y) / 9.0
				p.append(Vector3(-0.02 + u * 1.32, h.call(u, v), -0.52 + v * 1.0))
			kit.quad(p[0], p[1], p[2], p[3], Vector3.UP, a if (x + z) % 2 else a * 0.86)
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
		var c := [Color("7f8ba3"), Color("8d7f94")][i] as Color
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
	var gaps := PackedFloat32Array()
	gaps.resize(BOARDS + 1)
	for n in BOARDS + 1:
		var a := _down[n - 1] if n > 0 else 0.0
		var b := _down[n] if n < BOARDS else 0.0
		var loose := (n > 0 and _drawn[n - 1] == 1) or (n < BOARDS and _drawn[n] == 1)
		gaps[n] = 0.0 if n == 0 or n == BOARDS else GAP + (0.022 if loose else 0.0) + minf(0.11, absf(a - b) * 1.5)
	var shades := PackedVector4Array()
	var x := things.table.position.x
	# the shadow of the table, from the lamp to the floor
	var k := LAMP.y / (LAMP.y - FarmFurniture.TABLE_TOP)
	shades.append(Vector4(LAMP.x + (x + 0.16 - LAMP.x) * k, LAMP.x + (x + FarmFurniture.TABLE_WIDE - 0.16 - LAMP.x) * k, LAMP.z - 0.88 * k, LAMP.z + 0.88 * k))
	if _rug_at >= 0:
		shades.append(Vector4(_rug_at + 0.05, _rug_at + 2.95, -4.42, 0.03))
	for who in _feet:
		for p in _feet[who]:
			if p.y < 0.3 and shades.size() < 12:
				shades.append(Vector4(p.x - 0.17, p.x + 0.17, p.z - 0.30, p.z + 0.30))
	while shades.size() < 12:
		shades.append(Vector4.ZERO)
	var power := (1.0 - dark) * (1.0 + 0.022 * sin(_time * 9.1) * sin(_time * 3.7) + 0.012 * sin(_time * 23.0))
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


# --- Whoever walks on it -----------------------------------------------------------------------------------------

## Where the feet of somebody are now, every frame. Nothing for who has gone. They cover the cracks they stand on.
func feet(who: int, at: PackedVector3Array) -> void:
	_feet[who] = at


## A boot comes down here. hard: 0 to 1.
func tread(at: Vector3, hard := 0.6) -> void:
	var b := clampi(floori(at.x), 0, BOARDS - 1)
	_speed[b] += 1.5 * hard * (1.6 if _drawn[b] == 1 else 0.35 if _drawn[b] == 3 or _drawn[b] == 2 else 1.0)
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
		var give: float = 0.075 if _drawn[i] == 1 else 0.012 if _drawn[i] >= 2 else 0.035
		var want := minf(1.0, load_[i]) * give
		_speed[i] += ((want - _down[i]) * 260.0 - _speed[i] * 17.0) * dt
		_down[i] = clampf(_down[i] + _speed[i] * dt, -0.03, 0.12)
		_boards[i].position.y = -_down[i]
	things.table.position.x = lerpf(things.table.position.x, _table_to, 1.0 - exp(-dt * 7.0))
	things.breathe(dt, still)
	_run_clock(dt)
	for i in GRAINS:
		if _grain_life[i] <= 0.0:
			continue
		var p := _grain_at[i]
		_grain_speed[i] = _grain_speed[i].lerp(Vector3(sin(_time * 1.3 + i) * 0.05, -0.20 - 0.10 * (i % 5) * 0.4, 0), 1.0 - exp(-dt * 1.6))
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
	things.pendulum.rotation.z = 0.22 * sin(_time * PI) * (1.0 - still)


# --- Where is what -----------------------------------------------------------------------------------------------

## Where something is, by its name: SPOTS, "chair_l", "chair_r", "table", a clue, "board_7", or "folk_0". Feet stand on y = 0.
func spot(name_: StringName) -> Vector3:
	if SPOTS.has(name_):
		return SPOTS[name_]
	var x := float(state.get("table"))
	match name_:
		&"table":
			return Vector3(x + 1.5, FarmFurniture.TABLE_TOP, FarmFurniture.TABLE_Z)
		&"chair_l":
			return Vector3(x + 0.02, 0, FarmFurniture.TABLE_Z + 0.1)
		&"chair_r":
			return Vector3(x + 2.98, 0, FarmFurniture.TABLE_Z + 0.1)
	if things.clues.has(name_):
		return things.clues[name_].global_position
	var parts := String(name_).split("_")
	if parts[0] == "board":
		return on_board(float(parts[1]))
	if parts[0] == "folk":
		return Vector3(float((state.get("folk") as Array)[int(parts[1])]) + 1.0, GROUND, FOLK_Z)
	push_error("The farmhouse has no " + name_)
	return Vector3.ZERO


## Where somebody stands whose rules say that he is at this board. 3.0 is the left edge of board 3.
func on_board(board: float) -> Vector3:
	return Vector3(clampf(board, 0.0, BOARDS - 1.0) + 0.5, 0, PATH_Z)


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


## Which of the three is under the mouse, or -1.
func folk_at(mouse: Vector2) -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null or state == null:
		return -1
	var from := cam.project_ray_origin(mouse)
	var dir := cam.project_ray_normal(mouse)
	var p := from + dir * ((FOLK_Z - from.z) / dir.z)
	if p.y > FarmShell.UNDER or p.y < GROUND - 0.15:
		return -1
	var folk: Array = state.get("folk")
	for i in folk.size():
		if p.x >= float(folk[i]) and p.x < float(folk[i]) + 2.0:
			return i
	return -1
