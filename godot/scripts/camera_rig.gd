class_name CameraRig
extends Camera3D
## Orbits a point on the cut face. The player can turn, move and zoom; the search moves it by itself until they do.

const FOV_V := 28.0
const NEAREST := 8.0
const FARTHEST := 66.0
const MAX_YAW := 0.95
const LOWEST := 0.02
const HIGHEST := 0.75

# What belongs to a place, see settle().
var home := Vector3.ZERO
var home_half := Vector2(17.6, 11.75)
var home_yaw := 0.3
var home_pitch := 0.2
var bounds := Rect2(0, -15, 40, 17)
var closest := 19.0
var widest := MAX_YAW ## How far it may be turned either way.

var focus := Vector3.ZERO
var distance := 48.0
var yaw := 0.3
var pitch := 0.2
var to_focus := focus
var to_distance := distance
var to_yaw := yaw
var to_pitch := pitch
var pace := 9.0 ## How fast it follows. Low while it directs itself.
var off_centre := Callable() ## How far the free part of the window lies beside its middle, where buttons stand on one side.
var guided := false ## True while the search moves the camera.

var tremble := 0.0 ## 0 to 1. What the hands of whoever holds the camera do, for the search to set.
var _push := 0.0 ## Towards the block, in tiles. A spring that comes back by itself.
var _push_speed := 0.0
var _shake := 0.0
var _time := 0.0


func _ready() -> void:
	fov = FOV_V
	near = 0.5
	far = 900.0
	current = true
	Ink.on(self)


## The standard view of a place: where it looks, half of what must fit, how far it is turned, how far it may wander, and
## how near the search may bring it.
func settle(at: Vector3, half: Vector2, yaw_: float, pitch_: float, bounds_: Rect2, closest_: float, widest_ := MAX_YAW) -> void:
	widest = widest_
	home = at
	home_half = half
	home_yaw = yaw_
	home_pitch = pitch_
	bounds = bounds_
	closest = closest_


func _aspect() -> float:
	var r := get_viewport().get_visible_rect().size
	return r.x / maxf(1.0, r.y)


func standard_distance() -> float:
	var half := tan(deg_to_rad(FOV_V / 2))
	return maxf(home_half.x / (half * _aspect()), home_half.y / half)


func standard(layer: int) -> void:
	guided = false
	pace = 9.0
	to_focus = home - Vector3(0, 0, layer)
	to_distance = standard_distance()
	to_yaw = home_yaw
	to_pitch = home_pitch
	if off_centre.is_valid():
		aside(off_centre.call())


## The view from the standard place, further in on the chosen layer.
func follow_layer(layer: int) -> void:
	to_focus.z = -layer


func snap() -> void:
	focus = to_focus
	distance = to_distance
	yaw = to_yaw
	pitch = to_pitch
	_put()


## Where in the window a point will be, once the camera is where it is going.
func lands_at(p: Vector3) -> Vector2:
	var b := Basis(Vector3.UP, to_yaw) * Basis(Vector3.RIGHT, -to_pitch)
	var local := Transform3D(b, to_focus + b * Vector3(0, 0, to_distance)).affine_inverse() * p
	var size := get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(FOV_V / 2)) * maxf(0.1, -local.z)
	return Vector2(0.5 + local.x / (half * _aspect()) / 2, 0.5 - local.y / half / 2) * size


## Moves where it is going, so that the picture shifts by so much of the window's width.
func aside(by: float) -> void:
	var scale_ := 2.0 * to_distance * tan(deg_to_rad(FOV_V / 2)) / get_viewport().get_visible_rect().size.y
	to_focus -= Basis(Vector3.UP, to_yaw).x * by * scale_


func take_over() -> void:
	guided = false
	pace = 9.0


func turn(by: Vector2) -> void:
	take_over()
	to_yaw = clampf(to_yaw - by.x, -widest, widest)
	to_pitch = clampf(to_pitch + by.y, LOWEST, HIGHEST)


func slide(by: Vector2) -> void:
	take_over()
	var scale_ := 2.0 * distance * tan(deg_to_rad(FOV_V / 2)) / get_viewport().get_visible_rect().size.y
	to_focus += (-global_basis.x * by.x + Vector3.UP * by.y) * scale_
	_keep_in()


func zoom(factor: float, mouse: Vector2) -> void:
	take_over()
	var before := to_distance
	to_distance = clampf(to_distance * factor, NEAREST, minf(FARTHEST, standard_distance() * 1.3))
	var hit: Variant = on_layer(mouse, -focus.z)
	if hit != null: # what is under the mouse stays under the mouse
		to_focus += ((hit as Vector3) - focus) * (1.0 - to_distance / before)
	_keep_in()


func _keep_in() -> void:
	to_focus.x = clampf(to_focus.x, bounds.position.x, bounds.end.x)
	to_focus.y = clampf(to_focus.y, bounds.position.y, bounds.end.y)


## Aims so that the box fits in the free part of the window, above the dock.
func frame(low: Vector3, high: Vector3, margin: float, to_yaw_: float, to_pitch_: float) -> void:
	var half := tan(deg_to_rad(FOV_V / 2))
	var size := high - low
	var d := maxf((size.y / 2 + margin) / (half * 0.76), (size.x / 2 + margin) / (half * _aspect() * 0.9))
	to_distance = clampf(d, closest, standard_distance())
	to_focus = (low + high) / 2 - Vector3(0, to_distance * half * 0.06, 0)
	to_yaw = to_yaw_
	to_pitch = to_pitch_


## Moves whatever was framed last towards two points, as close as both allow. by 0: not at all, 1: all the way.
func lean_in(a: Vector3, b: Vector3, by: float) -> void:
	if Settings.get_value("calm"):
		by *= 0.5
	var half := tan(deg_to_rad(FOV_V / 2))
	var need := maxf((absf(a.y - b.y) / 2 + 1.5) / (half * 0.74), (absf(a.x - b.x) / 2 + 2.0) / (half * _aspect() * 0.85))
	to_distance = lerpf(to_distance, minf(to_distance, maxf(closest * 0.55, need)), by)
	to_focus = to_focus.lerp((a + b) / 2 - Vector3(0, to_distance * half * 0.05, 0), by)


## The weight of a job in the hand. 1 is stone.
func push(by: float) -> void:
	_push_speed = clampf(_push_speed + by * (1.2 if Settings.get_value("calm") else 5.5), -9.0, 9.0)


func shake(by: float) -> void:
	if not Settings.get_value("calm"):
		_shake = minf(1.0, _shake + by)


## Where the mouse meets the front of a layer, or null.
func on_layer(mouse: Vector2, layer: float) -> Variant:
	var plane := Plane(Vector3.BACK, -layer)
	return plane.intersects_ray(project_ray_origin(mouse), project_ray_normal(mouse))


func _process(dt: float) -> void:
	var k := 1.0 - exp(-dt * pace)
	focus = focus.lerp(to_focus, k)
	distance = lerpf(distance, to_distance, k)
	yaw = lerpf(yaw, to_yaw, k)
	pitch = lerpf(pitch, to_pitch, k)
	_time += dt
	_shake = maxf(0.0, _shake - dt * 1.8)
	var left := minf(dt, 0.1)
	while left > 0.0: # in small steps, or a slow frame would blow the spring up
		var step := minf(left, 0.008)
		_push_speed += (-_push * 420.0 - _push_speed * 34.0) * step
		_push += _push_speed * step
		left -= step
	_put()


func _put() -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	var eye := focus + b * Vector3(0, 0, distance - _push)
	var hands := 0.0 if Settings.get_value("calm") else tremble * 0.0022
	var hard := _shake * _shake * 0.016 # squared, so a small knock stays small
	if hands + hard > 0.0:
		b *= Basis.from_euler(Vector3(_wave(0.0) * hands + _wave(9.0, 14.0) * hard, _wave(3.0) * hands + _wave(5.0, 14.0) * hard, _wave(7.0, 11.0) * hard))
	global_transform = Transform3D(b, eye)


## A slow wandering between about -1 and 1.
func _wave(from: float, fast := 1.0) -> float:
	var t := _time * fast + from * 17.0
	return sin(t * 1.3) * 0.5 + sin(t * 2.17 + 1.0) * 0.3 + sin(t * 3.71 + 2.0) * 0.2
