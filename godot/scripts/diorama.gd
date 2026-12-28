class_name Diorama
extends Node3D
## The picture of the well: the block of earth and what is in it, the night around it, the two people and the smoke.

var scenery: Scenery
var soldier: SoldierFigure
var hider: HiderFigure
var marks: Marks
var dust: Dust

var _state: GameState
var _layer := 2
var _open_view := false ## The search view: the earth is cut away as far as each room lies.
var _earth: MeshInstance3D
var _old_earth: MeshInstance3D
var _works: MeshInstance3D
var _works_mat: ShaderMaterial
var _base: MeshInstance3D
var _beyond: MeshInstance3D
var _air: MeshInstance3D
var _air_mat: ShaderMaterial
var _fade := 1.0
var _deeper := true
var _env: Environment
var _moon: DirectionalLight3D
var _dim := 0.0
var _dim_to := 0.0
var _lit_a: ImageTexture3D
var _lit_b: ImageTexture3D
var _smoke_a: ImageTexture3D
var _smoke_b: ImageTexture3D
var _room: ImageTexture3D
var _shown := -1
var _with_mix: Array[ShaderMaterial] = []
var _smoke_here := false
var _back: DirectionalLight3D ## The moon in the picture, behind the hills: it only draws the edges of what stands in the open.
var _sky_mat: ShaderMaterial
var _shaft_light: SpotLight3D
var _shaft: MeshInstance3D
var _lamp_shaft: MeshInstance3D ## What falls down the well from his lantern.
var _lamp_power := 0.0
var _lamp_to := 0.0
var _weather := Weather.new()
var _drift := 0.0 ## Runs with the clouds, for the slow change in the light.
var _building := false


func _ready() -> void:
	_light()
	_lit_a = _volume(Image.FORMAT_R8)
	_lit_b = _volume(Image.FORMAT_R8)
	_smoke_a = _volume(Image.FORMAT_RF)
	_smoke_b = _volume(Image.FORMAT_RF)
	_room = _volume(Image.FORMAT_R8)
	scenery = Scenery.new()
	add_child(scenery)
	_earth = _earth_instance()
	_old_earth = _earth_instance()
	_old_earth.visible = false
	_works = MeshInstance3D.new()
	_works_mat = ShaderMaterial.new()
	_works_mat.shader = preload("res://shaders/matte.gdshader")
	_works.material_override = _works_mat
	add_child(_works)
	_base = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(40, 40, 5)
	_base.mesh = box
	var rock := StandardMaterial3D.new()
	rock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rock.albedo_color = Color("171820")
	_base.material_override = rock
	add_child(_base)
	_beyond = _earth_instance()
	_beyond.mesh = Beyond.mesh()
	_beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_beyond.material_override as ShaderMaterial).set_shader_parameter("beyond", 1.0)
	_make_air()
	hider = HiderFigure.new()
	add_child(hider)
	soldier = SoldierFigure.new()
	add_child(soldier)
	soldier.visible = false
	soldier.shine(0.0)
	marks = Marks.new()
	add_child(marks)
	for m in scenery.lit_materials():
		_use_volumes(m)
	_use_volumes(_earth.material_override)
	_use_volumes(_old_earth.material_override)
	_use_volumes(_works_mat)
	_use_volumes(_beyond.material_override)
	for m: MeshInstance3D in [_earth, _old_earth]:
		(m.material_override as ShaderMaterial).set_shader_parameter("room", _room)
	(_earth.material_override as ShaderMaterial).set_shader_parameter("has_room", 1.0)
	_use_volumes(_air_mat)
	dust = Dust.new()
	add_child(dust)
	_moonshaft()
	_lamp_shaft = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE
	sheet.center_offset = Vector3(0, -0.5, 0)
	_lamp_shaft.mesh = sheet
	var lamp := ShaderMaterial.new()
	lamp.shader = preload("res://shaders/lamp_shaft.gdshader")
	_lamp_shaft.material_override = lamp
	_lamp_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_shaft.visible = false
	add_child(_lamp_shaft)
	Graphics.bus.changed.connect(_quality)
	_quality()


# --- Light -------------------------------------------------------------------------------------------------------

## The air of a night, for any place: dim, cool, with a lens that lets the lantern glow.
static func night_air() -> Environment:
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8790b4")
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	e.tonemap_white = 4.0
	e.ssao_enabled = false
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.6
	e.ssao_power = 1.4
	e.ssao_light_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.1
	return e


func _light() -> void:
	_env = night_air()
	var sky := Sky.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL # the clouds move, but nothing is lit by them
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.fog_enabled = true
	# haze that begins behind the yard, so the hills lie one behind the other and the block stays clear
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_density = 0.9
	_env.fog_depth_curve = 0.75
	_env.fog_depth_begin = 58.0
	_env.fog_depth_end = 250.0
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color("cbdaee")
	_moon.shadow_enabled = true
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_moon.directional_shadow_max_distance = 95.0
	_moon.shadow_blur = 0.6
	_moon.shadow_bias = 0.05
	_moon.shadow_normal_bias = 2.6
	add_child(_moon)
	_moon.look_at_from_position(Vector3(-9, 15, 13), Vector3.ZERO)
	_back = DirectionalLight3D.new()
	_back.light_cull_mask = Scenery.BACK_LAYER
	_back.shadow_enabled = false
	add_child(_back)
	_back.look_at_from_position(Vector3(-3.0, 9.0, -20.0), Vector3.ZERO)
	_set_dim(0.0)


## Tonight's sky, haze and moonlight.
func set_weather(w: Weather) -> void:
	_weather = w
	_sky_mat.set_shader_parameter("clouds", w.clouds)
	_sky_mat.set_shader_parameter("drift", w.wind)
	_sky_mat.set_shader_parameter("stars", w.stars)
	_sky_mat.set_shader_parameter("low", w.sky_low)
	_sky_mat.set_shader_parameter("top", w.sky_top)
	_sky_mat.set_shader_parameter("day", w.day)
	_env.fog_light_color = w.haze
	_env.ambient_light_color = w.shade
	_moon.light_color = w.tint
	_back.light_color = w.tint
	_air_mat.set_shader_parameter("drift", w.wind)
	scenery.set_weather(w)
	_set_dim(_dim)


func _quality() -> void:
	_air_mat.set_shader_parameter("steps", [24, 40, 56][Graphics.level])
	_back.visible = Graphics.level > 0


## The bit of moonlight that falls down the well: a narrow light, and a pale beam to see it by.
func _moonshaft() -> void:
	_shaft_light = SpotLight3D.new()
	_shaft_light.light_color = Color("9cc4dc")
	_shaft_light.spot_angle = 7.0
	_shaft_light.spot_range = 13.0
	_shaft_light.spot_attenuation = 0.8
	_shaft_light.position = Vector3(20.5, 5.0, -2.5)
	_shaft_light.rotation.x = -PI / 2
	add_child(_shaft_light)
	var kit := MeshKit.new()
	kit.verts.append_array([Vector3(-0.36, 0.3, 0), Vector3(0.36, 0.3, 0), Vector3(0.36, -4.9, 0), Vector3(-0.36, 0.3, 0), Vector3(0.36, -4.9, 0), Vector3(-0.36, -4.9, 0)])
	kit.uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
	for i in 6:
		kit.normals.append(Vector3.BACK)
		kit.colors.append(Color.WHITE)
	_shaft = MeshInstance3D.new()
	_shaft.mesh = kit.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/moonshaft.gdshader")
	_shaft.material_override = mat
	_shaft.position = Vector3(20.5, 0, -2.45)
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shaft)


## 0: working light, 1: as dark as the search.
func _set_dim(d: float) -> void:
	# a cloud before the moon: slow enough that nobody sees it happen
	var cloud := smoothstep(0.35, 1.0, 0.5 + 0.32 * sin(_drift * 0.21) + 0.26 * sin(_drift * 0.087 + 1.3)) * _weather.clouds
	var open := (1.0 - 0.34 * cloud) * _weather.moon
	_moon.light_energy = lerpf(1.32, 0.46, d) * open
	_back.light_energy = lerpf(0.85, 0.62, d) * open
	_env.ambient_light_energy = lerpf(0.46, 0.25, d) * _weather.fill
	if _shaft_light:
		_shaft_light.light_energy = lerpf(5.0, 1.6, d) * open
		(_shaft.material_override as ShaderMaterial).set_shader_parameter("power", lerpf(1.0, 0.45, d) * open)
	for m: MeshInstance3D in [_earth, _old_earth]:
		if m:
			(m.material_override as ShaderMaterial).set_shader_parameter("room_light", Vector3(0.52, 0.56, 0.66) * lerpf(1.05, 0.58, d))


func dim(on: bool) -> void:
	_dim_to = 1.0 if on else 0.0


# --- Volumes -----------------------------------------------------------------------------------------------------

func _volume(format: Image.Format) -> ImageTexture3D:
	var t := ImageTexture3D.new()
	var images: Array[Image] = []
	for z in 5:
		images.append(Image.create_empty(Sim.W, Sim.H, false, format))
	t.create(format, Sim.W, Sim.H, 5, false, images)
	return t


func _upload(t: ImageTexture3D, format: Image.Format, data: PackedByteArray) -> void:
	var slice := data.size() / 5
	var images: Array[Image] = []
	for z in 5:
		images.append(Image.create_from_data(Sim.W, Sim.H, false, format, data.slice(z * slice, (z + 1) * slice)))
	t.update(images)


func _use_volumes(m: ShaderMaterial) -> void:
	m.set_shader_parameter("lit_a", _lit_a)
	m.set_shader_parameter("lit_b", _lit_b)
	_with_mix.append(m)


func _upload_lit(t: ImageTexture3D, lit: PackedInt32Array) -> void:
	var data := PackedByteArray()
	data.resize(Sim.W * Sim.H * 5)
	for i in lit:
		data[i] = 255
	_upload(t, Image.FORMAT_R8, data)


func _upload_smoke(t: ImageTexture3D, smoke: PackedFloat32Array) -> void:
	if smoke.is_empty():
		smoke = PackedFloat32Array()
		smoke.resize(Sim.W * Sim.H * 5)
	_upload(t, Image.FORMAT_RF, smoke.to_byte_array())


func _make_air() -> void:
	_air = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(40, 20, 5)
	_air.mesh = box
	_air.position = Vector3(20, -5, -2.5)
	_air_mat = ShaderMaterial.new()
	_air_mat.shader = preload("res://shaders/smoke.gdshader")
	_air_mat.render_priority = 1
	_air_mat.set_shader_parameter("smoke_a", _smoke_a)
	_air_mat.set_shader_parameter("smoke_b", _smoke_b)
	_air_mat.set_shader_parameter("room", _room)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.045
	n.fractal_octaves = 3
	var tex := NoiseTexture3D.new()
	tex.width = 48
	tex.height = 48
	tex.depth = 48
	tex.seamless = true
	tex.noise = n
	_air_mat.set_shader_parameter("noise", tex)
	_air.material_override = _air_mat
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air.visible = false
	add_child(_air)


# --- The block ---------------------------------------------------------------------------------------------------

func _earth_instance() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/earth.gdshader")
	mat.set_shader_parameter("soil_color", preload("res://assets/textures/Ground103_1K-JPG_Color.jpg"))
	mat.set_shader_parameter("soil_normal", preload("res://assets/textures/Ground103_1K-JPG_NormalGL.jpg"))
	mat.set_shader_parameter("rock_color", preload("res://assets/textures/Rock030_1K-JPG_Color.jpg"))
	m.material_override = mat
	add_child(m)
	return m


## For each column, the first layer that is still there.
func _cut() -> PackedInt32Array:
	var cut := PackedInt32Array()
	cut.resize(Sim.W * Sim.H)
	if not _open_view:
		cut.fill(_layer)
		return cut
	# Every room is laid open, however deep it is, and a room in front of the well keeps the earth around it.
	var s := _state
	var level := s.well.y
	cut.fill(level)
	var first := PackedInt32Array()
	first.resize(cut.size())
	first.fill(-1)
	for y in range(Sim.SURFACE, Sim.H):
		for x in Sim.W:
			for z in s.depth:
				var t := s.tile(Vector3i(x, y, z))
				if t != Sim.Tile.DIRT and t != Sim.Tile.STONE:
					first[y * Sim.W + x] = z
					break
	for y in range(Sim.SURFACE, Sim.H):
		for x in Sim.W:
			var i := y * Sim.W + x
			if first[i] >= 0:
				cut[i] = first[i]
				continue
			var most := 9
			var slope := level
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var nx := x + dx
					var ny := y + dy
					if nx < 0 or nx >= Sim.W or ny < Sim.SURFACE or ny >= Sim.H:
						continue
					var room := first[ny * Sim.W + nx]
					if room < 0:
						continue
					var far := maxi(absi(dx), absi(dy))
					if far == 1: # a room keeps the earth right beside it
						most = mini(most, room)
					if y > Sim.SURFACE: # and the way to a deep one widens in steps, so nothing stands before it
						slope = maxi(slope, room - far)
			cut[i] = mini(slope, most)
	return cut


## Draws the state as seen from this layer, or cut open for the search.
func show_state(s: GameState, layer: int, open_view: bool, building: bool) -> void:
	var other := layer != _layer or open_view != _open_view
	var dug := _state == null or _state.grid != s.grid
	var heap_or_bush := _state == null or _state.bushes != s.bushes
	_state = s
	if other and _earth.mesh != null:
		_old_earth.mesh = _earth.mesh
		_deeper = open_view or layer > _layer
		_fade = 0.0
	_layer = layer
	_open_view = open_view
	if dug or other:
		var cut := _cut()
		_earth.mesh = EarthMesh.build(s, cut)
		_works.mesh = Works.build(s, cut)
		scenery.buried.show_state(s, cut)
		var room := PackedByteArray()
		room.resize(Sim.W * Sim.H * 5)
		for i in s.grid.size():
			var t := s.grid[i]
			@warning_ignore("integer_division")
			var gone := i / (Sim.W * Sim.H) < cut[i % (Sim.W * Sim.H)] and i % (Sim.W * Sim.H) >= Sim.SURFACE * Sim.W
			room[i] = 255 if (t == Sim.Tile.OPEN or t == Sim.Tile.SKY or t == Sim.Tile.BOARDS) and not gone else 0
		_upload(_room, Image.FORMAT_R8, room)
		var low := Vector3i(s.well.x, Sim.SURFACE, s.well.y)
		var high := low
		for i in range(Sim.SURFACE * Sim.W, s.grid.size()):
			if room[i] and i % (Sim.W * Sim.H) >= Sim.SURFACE * Sim.W:
				var p := Senses.pos_of(i)
				low = low.min(p)
				high = high.max(p)
		# smoke that leaves by the well or a vent drifts up above the grass
		var box := AABB(Vector3(low.x - 0.5, Sim.SURFACE - high.y - 1.3, -high.z - 1.0), Vector3.ZERO).expand(Vector3(high.x + 1.5, 5.0, -low.z))
		_air_mat.set_shader_parameter("low", box.position)
		_air_mat.set_shader_parameter("high", box.end)
		(_air.mesh as BoxMesh).size = box.size
		_air.position = box.get_center()
	if heap_or_bush:
		scenery.set_bushes(s.bushes)
	var front := s.well.y if open_view else layer
	scenery.set_cut(-front)
	_base.position = Vector3(20, -35.0, -2.6 - front)
	_beyond.position.z = -front
	for m: ShaderMaterial in [_works_mat, _earth.material_override, _old_earth.material_override]:
		m.set_shader_parameter("front", -float(front))
	scenery.set_heap(s.spoil)
	hider.set_xray(not open_view and s.player.z > layer)
	hider.set_shadow(open_view or s.player.z >= layer)
	marks.show_layers(s, layer, building)
	(_earth.material_override as ShaderMaterial).set_shader_parameter("grid", 1.0 if building else 0.0)
	_shaft.visible = front <= s.well.y


func _process(dt: float) -> void:
	# spend the shadow map on the block, however far away the eye is
	var cam := get_viewport().get_camera_3d() as CameraRig
	if cam:
		var reach := cam.distance + 24.0
		_moon.directional_shadow_max_distance = reach
		_env.fog_depth_begin = cam.distance + 9.0
		_env.fog_depth_end = cam.distance + 215.0
		_moon.directional_shadow_split_1 = clampf((cam.distance - 11.0) / reach, 0.05, 0.9)
	if _fade < 1.0:
		_fade = minf(1.0, _fade + dt * 4.5)
		# the view with more earth in front is the one that dissolves; the other waits behind it
		(_earth.material_override as ShaderMaterial).set_shader_parameter("fade", 1.0 if _deeper else _fade)
		(_old_earth.material_override as ShaderMaterial).set_shader_parameter("fade", 1.0 - _fade if _deeper else 1.0)
		_old_earth.visible = _fade < 1.0
	if absf(_dim - _dim_to) > 0.001:
		_dim = lerpf(_dim, _dim_to, 1.0 - exp(-dt * 1.8))
	_drift += dt * (0.6 + _weather.wind)
	_lamp_power = move_toward(_lamp_power, _lamp_to, dt * 5.0)
	_lamp_shaft.visible = _lamp_power > 0.01
	(_lamp_shaft.material_override as ShaderMaterial).set_shader_parameter("power", _lamp_power * (1.0 + 0.04 * sin(_drift * 9.0)))
	_set_dim(_dim)


# --- The search --------------------------------------------------------------------------------------------------

func start_search() -> void:
	_shown = -1
	_smoke_here = false
	soldier.visible = true
	soldier.shine(1.0)
	_air.visible = true
	dim(true)
	_beam(1.0)


func end_search() -> void:
	_shown = -1
	soldier.visible = false
	soldier.shine(0.0)
	_air.visible = false
	_upload_lit(_lit_a, PackedInt32Array())
	_upload_lit(_lit_b, PackedInt32Array())
	marks.clear_giveaway()
	dim(false)
	_beam(0.0)
	_lamp_to = 0.0


func _beam(on: float) -> void:
	for m in _with_mix:
		m.set_shader_parameter("beam", on)
	for m in hider.materials:
		m.set_shader_parameter("beam", on)


## The sheet of light hangs from his lantern, as far down the shaft as his light goes and no further.
func _hang_light(lit: PackedInt32Array) -> void:
	var well := _state.well
	var low := Sim.SURFACE - 1
	for y in range(Sim.SURFACE, Sim.H):
		if not lit.has(_state.idx(Vector3i(well.x, y, well.y))):
			break
		low = y
	var from := soldier.lantern.global_position
	_lamp_to = 1.0 if low >= Sim.SURFACE and from.y > -0.5 else 0.0
	if _lamp_to > 0.0:
		var long_ := float(low - Sim.SURFACE + 1) + 0.25
		_lamp_shaft.position = Vector3(well.x + 0.5, 0.25, -well.y - 0.45)
		_lamp_shaft.scale = Vector3(0.94, long_, 1.0)
		(_lamp_shaft.material_override as ShaderMaterial).set_shader_parameter("long_", long_)


## Light and smoke between two frames.
func show_frame(a: Dictionary, b: Dictionary, index: int, part: float) -> void:
	if index != _shown:
		_shown = index
		_upload_lit(_lit_a, a.lit)
		_upload_lit(_lit_b, b.lit)
		var smoke: bool = not (a.smoke as PackedFloat32Array).is_empty() or not (b.smoke as PackedFloat32Array).is_empty()
		if smoke or _smoke_here:
			_upload_smoke(_smoke_a, a.smoke)
			_upload_smoke(_smoke_b, b.smoke)
		_smoke_here = smoke
		_hang_light(a.lit)
	for m in _with_mix:
		m.set_shader_parameter("lit_mix", part)
	_air_mat.set_shader_parameter("smoke_mix", part)
	_air_mat.set_shader_parameter("lantern", soldier.light.global_position)
	_air_mat.set_shader_parameter("lantern_power", 1.0)
	_air_mat.set_shader_parameter("ember", soldier._pot.global_position + Vector3(0, 0.3, 0))
	_air_mat.set_shader_parameter("ember_power", soldier.pot_glow())

