class_name FarmAir
extends Node3D
## Sky, haze and moonlight over the farmyard, the same from inside the hay and for the one who searches it. The moon hangs low
## over the hills where the yard leaves the sky free.

const MOON := Vector3(-0.1645, 0.0, -0.986)

var weather := Weather.new()
var env: Environment
var moon: DirectionalLight3D
var _back: DirectionalLight3D ## The moon in the picture: it only draws edges.
var _sky: ShaderMaterial
var _dim := 0.0
var _drift := 0.0


func _ready() -> void:
	env = Diorama.night_air()
	var sky := Sky.new()
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://shaders/sky.gdshader")
	_sky.set_shader_parameter("moon_dir", (MOON + Vector3(0, MOON_UP, 0)).normalized())
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 0.9
	env.fog_depth_curve = 0.75
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.shadow_blur = 1.8
	moon.shadow_bias = 0.05
	moon.shadow_normal_bias = 2.0
	add_child(moon)
	moon.look_at_from_position(Vector3(-9, 13, 12), Vector3.ZERO)
	_back = DirectionalLight3D.new()
	_back.light_cull_mask = Scenery.BACK_LAYER
	_back.shadow_enabled = false
	add_child(_back)
	_back.look_at_from_position(Vector3(-5.0, 7.0, -20.0), Vector3.ZERO)
	reach(33.0)
	set_weather(weather)
	Graphics.bus.changed.connect(_quality)
	_quality()


const MOON_UP := 0.012


func _quality() -> void:
	_back.visible = Graphics.level > 0


func set_weather(w: Weather) -> void:
	weather = w
	_sky.set_shader_parameter("clouds", w.clouds)
	_sky.set_shader_parameter("drift", w.wind)
	_sky.set_shader_parameter("stars", w.stars)
	_sky.set_shader_parameter("low", w.sky_low)
	_sky.set_shader_parameter("top", w.sky_top)
	_sky.set_shader_parameter("day", w.day)
	env.fog_light_color = w.haze
	env.ambient_light_color = w.shade
	moon.light_color = w.tint
	_back.light_color = w.tint
	dim(_dim)


## 0: working light, 1: as dark as the search.
func dim(d: float) -> void:
	_dim = d
	var cloud := smoothstep(0.35, 1.0, 0.5 + 0.32 * sin(_drift * 0.21) + 0.26 * sin(_drift * 0.087 + 1.3)) * weather.clouds
	var open := (1.0 - 0.34 * cloud) * weather.moon
	moon.light_energy = lerpf(1.18, 0.40, d) * open
	_back.light_energy = lerpf(0.8, 0.55, d) * open
	env.ambient_light_energy = lerpf(0.42, 0.22, d) * weather.fill


## The haze begins behind the yard, and the shadow map is spent on the stack, however far away the eye is.
func reach(far: float) -> void:
	env.fog_depth_begin = far + 13.0
	env.fog_depth_end = far + 205.0
	moon.directional_shadow_max_distance = far + 26.0
	moon.directional_shadow_split_1 = clampf((far - 8.0) / (far + 26.0), 0.05, 0.9)


func _process(dt: float) -> void:
	_drift += dt * (0.6 + weather.wind)
	dim(_dim)
