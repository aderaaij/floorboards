class_name DogFigure
extends Node3D
## The dog: long nose, long ears, and it means no harm. It works nose first, and would like something for it.
## It looks along +z, like the people.

signal spoke(key: String) ## A sound it makes. See GameAudio.cue().

const FUR := Color("94735a")
const FUR_DARK := Color("4a3d36")
const PALE := Color("cfc2ae")
const NOSE := Color("15171b")
const HIGH := 0.335 ## Its back above the ground.
const UPPER := 0.15
const LOWER := 0.155

var mood := "" ## "" | "yawn": there is nothing here | "beg": it wants what is in his pocket | "gaze": something in the field
var master := Vector3(INF, INF, INF) ## Who it begs from, in the world.

var _hips: Node3D
var _ribs: Node3D
var _neck: Node3D
var _head: Node3D
var _jaw: Node3D
var _tongue: Node3D
var _ears: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _bones: Array[Array] = [] ## Of each leg: upper, lower, and for the hind legs the hock, and the paw.
var _mat: ShaderMaterial
var _spot := Vector3.ZERO
var _turn := 0.0
var _was_turn := 0.0
var _stride := 0.0
var _sniff := 0.0
var _sit := 0.0
var _walk := 0.0
var _pace := 0.0
var _bend := 0.0
var _time := 0.0
var _found_for := 0.0
var _mood_for := 0.0
var _moods: Dictionary[String, float] = {"yawn": 0.0, "beg": 0.0, "gaze": 0.0}
var _ear := Vector2.ZERO
var _ear_speed := Vector2.ZERO
var _blink := 2.0


func _ready() -> void:
	_mat = HayProps.matte()
	_mat.set_shader_parameter("rim", Color(0.45, 0.62, 0.78, 0.34))
	_ribs = _part(self, func(k: MeshKit) -> void:
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.12)), Vector3(0.092, 0.115, 0.125), 6, 10, FUR, 0.05, 3)
		k.bar(Vector3(0, 0.01, 0.1), Vector3(0, 0.02, -0.1), 0.09, 0.074, 10, FUR)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.035, 0.2)), Vector3(0.056, 0.075, 0.05), 5, 8, PALE, 0.05, 4)
		k.bar(Vector3(0, 0.085, 0.14), Vector3(0, 0.082, -0.08), 0.032, 0.026, 6, FUR_DARK))
	_hips = _part(_ribs, func(k: MeshKit) -> void:
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.005, -0.09)), Vector3(0.078, 0.09, 0.1), 6, 9, FUR_DARK.lerp(FUR, 0.5), 0.05, 4)
		k.ball(Transform3D.IDENTITY, Vector3(0.075, 0.075, 0.08), 5, 9, FUR, 0.04, 6))
	_hips.position = Vector3(0, 0.02, -0.12)
	_neck = _part(_ribs, func(k: MeshKit) -> void:
		k.bar(Vector3(0, -0.03, -0.03), Vector3(0, 0.02, 0.13), 0.075, 0.052, 9, FUR)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0, 0.0, 0.055)), PackedVector2Array([Vector2(0.068, -0.013), Vector2(0.07, 0.013)]), 10, Color("9a8f72"))
		k.bar(Vector3(0, -0.07, 0.06), Vector3(0, -0.085, 0.062), 0.016, 0.016, 6, Color("a9adb0")))
	_neck.position = Vector3(0, 0.045, 0.205)
	_head = _part(_neck, func(k: MeshKit) -> void:
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.022, 0.03)), Vector3(0.064, 0.06, 0.075), 6, 10, FUR, 0.04, 6)
		k.bar(Vector3(0, 0.012, 0.07), Vector3(0, 0.0, 0.195), 0.042, 0.028, 8, FUR.lerp(PALE, 0.45))
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.006, 0.202)), Vector3(0.021, 0.018, 0.018), 4, 7, NOSE)
		for x: float in [-1.0, 1.0]:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(x * 0.026, 0.066, 0.075)), Vector3(0.014, 0.01, 0.014), 3, 6, PALE)) # eyebrows, very useful to a dog
	_head.position = Vector3(0, 0.02, 0.135)
	_jaw = _part(_head, func(k: MeshKit) -> void: k.bar(Vector3.ZERO, Vector3(0, -0.004, 0.11), 0.026, 0.017, 6, PALE * 0.92))
	_jaw.position = Vector3(0, -0.022, 0.065)
	_tongue = _part(_jaw, func(k: MeshKit) -> void:
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.014, 0.085)), Vector3(0.026, 0.008, 0.08), Color("c77f86"))
		k.box(Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0, 0.0, 0.137)), Vector3(0.026, 0.008, 0.05), Color("c77f86")))
	for x: float in [-1.0, 1.0]:
		var ear := _part(_head, func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(x * 0.012, -0.05, 0.004), 0.022, 0.034, 7, FUR_DARK)
			k.bar(Vector3(x * 0.012, -0.05, 0.004), Vector3(x * 0.01, -0.105, 0.01), 0.034, 0.014, 7, FUR_DARK * 0.92))
		ear.position = Vector3(x * 0.058, 0.055, 0.012)
		_ears.append(ear)
		var eye := _part(_head, func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(0.011, 0.013, 0.009), 4, 7, NOSE)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0.003, 0.005, 0.007)), Vector3.ONE * 0.0035, 3, 4, Color("e8eef0")))
		eye.position = Vector3(x * 0.038, 0.04, 0.088)
		eye.rotation.y = x * 0.5
		_eyes.append(eye)
	var from: Node3D = _hips
	for i in 4:
		var r := 0.024 - 0.004 * i
		var tail := _part(from, func(k: MeshKit) -> void: k.bar(Vector3.ZERO, Vector3(0, 0, -0.078), r, r - 0.004, 7, PALE if i == 3 else FUR_DARK.lerp(FUR, 0.25 * i)))
		tail.position = Vector3(0, 0.045, -0.165) if i == 0 else Vector3(0, 0, -0.074)
		_tail.append(tail)
		from = tail
	for i in 4:
		var front := i < 2
		var fur := FUR if front else FUR_DARK.lerp(FUR, 0.5)
		var leg: Array[Node3D] = [_part(self, func(k: MeshKit) -> void:
				k.bar(Vector3(0, 0.02, 0), Vector3(0, -UPPER, 0), 0.044 if front else 0.056, 0.027, 7, fur)),
			_part(self, func(k: MeshKit) -> void:
				k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.027, 4, 6, FUR)
				k.bar(Vector3.ZERO, Vector3(0, -(LOWER if front else 0.12), 0), 0.026, 0.02, 7, FUR))]
		if not front:
			leg.append(_part(self, func(k: MeshKit) -> void:
				k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.021, 4, 6, FUR)
				k.bar(Vector3.ZERO, Vector3(0, -0.09, 0), 0.02, 0.019, 7, PALE)))
		leg.append(_part(self, func(k: MeshKit) -> void:
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.002, 0.014)), Vector3(0.028, 0.018, 0.036), 4, 7, PALE)))
		_bones.append(leg)


func _part(parent: Node3D, make: Callable) -> Node3D:
	var kit := MeshKit.new()
	make.call(kit)
	return HayProps.instance(kit, _mat, parent)


func place(at: Vector3) -> void:
	_spot = at
	position = at
	_sit = 0.0
	_found_for = 0.0
	mood = ""


## Where the leash is tied.
func collar() -> Vector3:
	return _neck.to_global(Vector3(0, 0.06, 0.05))


## to: where it should be. sniffing: nose down. found: it sits down and says so.
func act(dt: float, to: Vector3, gaze: Vector3, sniffing: bool, found: bool, speed: float) -> void:
	var d := dt * speed
	_time += d
	var before := _spot
	_spot = _spot.lerp(to, 1.0 - exp(-dt * 11.0 * speed))
	position = _spot
	var moved := Vector2(_spot.x - before.x, _spot.z - before.z).length() / global_basis.get_scale().x
	var ease := 1.0 - exp(-d * 7.0)
	_pace = lerpf(_pace, moved / maxf(d, 0.001), 1.0 - exp(-d * 9.0))
	_walk = lerpf(_walk, smoothstep(0.05, 0.4, _pace), ease)
	_sniff = lerpf(_sniff, 1.0 if sniffing and not found and mood == "" else 0.0, ease)
	_sit = lerpf(_sit, 1.0 if found or (mood == "beg" and _walk < 0.3) else 0.0, 1.0 - exp(-d * 5.0))
	_was_turn = _turn
	_turn = lerp_angle(_turn, atan2(gaze.x, gaze.z), 1.0 - exp(-d * 6.0))
	rotation.y = _turn
	_bend = lerpf(_bend, clampf(angle_difference(_was_turn, _turn) / maxf(d, 0.001) * 0.12, -0.6, 0.6), ease)
	for m: String in _moods:
		_moods[m] = lerpf(_moods[m], 1.0 if mood == m else 0.0, 1.0 - exp(-d * 6.0))
	_mood_for = _mood_for + d if mood != "" else 0.0
	var was := _found_for
	_found_for = _found_for + d if found else 0.0
	if found and mood == "" and floorf(was / 1.9) != floorf(_found_for / 1.9):
		spoke.emit("dog_whine")

	# a walk goes one foot after the other, a trot two and two across
	var trot := smoothstep(1.0, 1.8, _pace)
	var stride := clampf(0.34 + 0.26 * _pace, 0.3, 1.05)
	_stride = fposmod(_stride + moved / stride, 1.0)
	var bob := sin(_stride * TAU * 2.0) * _walk
	var breath := sin(_time * (5.0 if _walk > 0.4 else 2.4))
	var yawn: float = BodyRig.swell(fmod(_mood_for, 4.0) - 0.4, 1.9, 0.6, 0.4) * _moods.yawn
	var beg: float = _moods.beg
	var high := HIGH + 0.012 * bob * (0.5 + trot) - 0.035 * _sniff
	_ribs.position = Vector3(0, high - 0.025 * _sit, 0.02 * _sit).lerp(Vector3(0, high - 0.055, 0.01), _sit)
	_ribs.rotation = Vector3(-0.82 * _sit + 0.08 * _sniff - 0.02 * bob, _bend * 0.4, 0.03 * sin(_stride * TAU) * _walk)
	_ribs.scale = Vector3(1.0 + 0.02 * breath, 1.0, 1.0)
	_hips.rotation = Vector3(-0.12 * _sit, -_bend * 1.1 - 0.06 * sin(_stride * TAU) * _walk, 0)

	# the nose: to and fro over the ground, and up when it has something to say
	var sweep := sin(_time * 2.3) + 0.4 * sin(_time * 5.1)
	var whine := maxf(0.0, sin(_found_for * TAU / 1.9 * 1.0)) * _sit * (1.0 if mood == "" else 0.0)
	var pitch := lerpf(-0.42 - 0.05 * bob, 0.82, _sniff)
	pitch = lerpf(pitch, 0.5 - 0.35 * whine, _sit)
	var yaw := 0.42 * sweep * _sniff * 0.6 + _bend * 0.8
	var nod := lerpf(0.34 + 0.04 * bob, 0.32 + 0.05 * sin(_time * 17.0), _sniff)
	nod = lerpf(nod, 0.5 - 0.5 * whine, _sit)
	pitch -= 0.35 * yawn
	nod -= 0.55 * yawn
	var tilt := 0.0
	if beg > 0.01 and master.is_finite():
		var at := to_local(master) - Vector3(0, 0.45, 0.2)
		yaw = lerpf(yaw, clampf(atan2(at.x, at.z), -1.0, 1.0), beg)
		nod = lerpf(nod, -0.1, beg)
		tilt = 0.28 * sin(_time * 0.9) * beg
	var gaze_: float = _moods.gaze
	pitch = lerpf(pitch, -0.55, gaze_)
	nod = lerpf(nod, 0.35, gaze_)
	yaw = lerpf(yaw, 0.8 * sin(_time * 0.8), gaze_)
	_neck.rotation = Vector3(pitch, yaw * 0.6, 0)
	_head.rotation = Vector3(nod, yaw * 0.6, tilt)
	var pant := (0.5 + 0.5 * sin(_time * 19.0)) * (1.0 - _sniff) * (1.0 - _sit * 0.6)
	_jaw.rotation.x = 0.1 * pant + 0.95 * yawn + 0.16 * whine
	_tongue.visible = _jaw.rotation.x > 0.03 and _sniff < 0.4
	_tongue.rotation.x = -0.45 * yawn
	_blink -= d
	if _blink < -0.12:
		_blink = randf_range(1.5, 4.0)
	for e in _eyes:
		e.scale.y = 0.15 if _blink < 0.0 or yawn > 0.4 else 1.0

	# ears that come after the head
	var force := Vector2(bob * 0.5 + 0.3 * sin(_time * 17.0) * _sniff, _bend)
	var h := minf(d, 0.04)
	_ear_speed += (force * 40.0 - _ear * 90.0 - _ear_speed * 8.0) * h
	_ear += _ear_speed * h
	var hang := _neck.rotation.x + _head.rotation.x + _ribs.rotation.x
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var up := 0.5 * gaze_ + 0.35 * beg + 0.15 * _sit
		_ears[i].rotation = Vector3(-clampf(hang, -0.7, 0.9) * 0.8 + _ear.x * 0.4, 0, x * (0.22 + up + 0.25 * absf(_ear.x)) + _ear.y * 0.4)

	var wag := sin(_time * (7.0 + 6.0 * _sit * (1.0 - yawn) + 4.0 * beg)) * lerpf(0.22 + 0.12 * _sniff, 0.5, maxf(_sit * (1.0 - _moods.yawn * 0.8), beg))
	for i in 4:
		var lift := lerpf(0.5 + 0.12 * i, 0.32 + 0.05 * i, _sniff)
		lift = lerpf(lift, 0.72 if i == 0 else 0.12, _sit)
		_tail[i].rotation = Vector3(lift * (1.0 if i == 0 else 0.55), wag * (0.6 + 0.2 * i) - _bend * 0.3, 0)
	_place_legs(stride, trot, beg, whine)


func _place_legs(stride: float, trot: float, beg: float, whine: float) -> void:
	const WALK := [0.25, 0.75, 0.0, 0.5] # front +x, front -x, hind +x, hind -x
	const TROT := [0.0, 0.5, 0.5, 0.0]
	var duty := lerpf(0.66, 0.48, trot)
	for i in 4:
		var front := i < 2
		var x := 0.058 if i % 2 == 0 else -0.058
		var p := fposmod(_stride + lerpf(WALK[i], TROT[i], trot), 1.0)
		var reach := minf(stride * duty, 0.34)
		var step := Vector2.ZERO
		if p < duty:
			step.x = reach * (0.5 - p / duty)
		else:
			var q := (p - duty) / (1.0 - duty)
			step = Vector2(reach * (smoothstep(0.0, 1.0, q) - 0.5), (0.05 + 0.03 * trot) * sin(PI * q))
		step *= _walk
		var paw := Vector3(x * 0.95, 0.02 + step.y, (0.16 if front else -0.22) + step.x)
		var top: Vector3
		if front:
			top = _ribs.transform * Vector3(x, -0.03, 0.14)
			paw = paw.lerp(Vector3(x * 0.9, 0.02, 0.17), _sit)
			if i == 0: # give
				var up := maxf(beg * (0.5 + 0.5 * sin(_time * 3.0)), whine * 0.6) * _sit
				paw += Vector3(0, 0.13, 0.12) * up
		else:
			top = _ribs.transform * (_hips.transform * Vector3(x, -0.01, -0.09))
			paw = paw.lerp(Vector3(x * 1.35, 0.02, 0.0), _sit)
		var leg := _bones[i]
		if front:
			var elbow := BodyRig._bend(top, paw, UPPER, LOWER, Vector3(0, 0, -1))
			var wrist := elbow + (paw - elbow).limit_length(LOWER)
			leg[0].transform = BodyRig._bone(top, elbow, Vector3.BACK, 1.0)
			leg[1].transform = BodyRig._bone(elbow, wrist, Vector3.BACK, 1.0)
			leg[2].position = wrist
			leg[2].rotation.x = 0.9 * clampf((wrist.y - 0.03) * 12.0, 0.0, 1.0)
		else:
			var hock := paw + Vector3(0, 0.088, -0.03).lerp(Vector3(0, 0.012, -0.09), _sit)
			var knee := BodyRig._bend(top, hock, UPPER, 0.12, Vector3(0, 0.1, 1))
			var end := knee + (hock - knee).normalized() * 0.12
			leg[0].transform = BodyRig._bone(top, knee, Vector3.BACK, 1.0)
			leg[1].transform = BodyRig._bone(knee, end, Vector3.BACK, 1.0)
			leg[2].transform = BodyRig._bone(end, paw, Vector3.BACK, 1.0)
			leg[3].position = paw
