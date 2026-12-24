class_name Chips
extends Node3D
## What a job does to its tile in the third of a second after the click: earth and hay crumble towards the eye, boards and clay
## are pressed into place. Undo plays the same thing backwards.

enum { CRUMBLE, PRESS, GATHER, LIFT } ## GATHER is CRUMBLE and LIFT is PRESS the other way round.

const ACROSS := 3
const HOLD := 0.045 ## The short stop between the blow and what comes of it.
const LONG: Dictionary[int, float] = {CRUMBLE: 0.62, PRESS: 0.24, GATHER: 0.34, LIFT: 0.22}
const MOST := 18 ## At a time.
const TAKES: Array[int] = [Place.Job.DIG, Place.Job.REMOVE, Place.Job.PULL]
const PUTS: Array[int] = [Place.Job.BOARDS, Place.Job.CLAY, Place.Job.PIPE, Place.Job.WALL, Place.Job.HOSE, Place.Job.STUFF, Place.Job.BOARD, Place.Job.COMB,
	Place.Job.STONE, Place.Job.STRAW, Place.Job.BRACE]


class Burst extends MultiMeshInstance3D:
	var how := CRUMBLE
	var since := 0.0
	var number := 0


var _all: Array[Burst] = []
var _next := 0
static var _piece: ArrayMesh


func _burst() -> Burst:
	if _all.size() < MOST:
		if _piece == null:
			var kit := MeshKit.new()
			kit.box(Transform3D.IDENTITY, Vector3(0.36, 0.36, 0.2), Color.WHITE, 0.13, 4)
			_piece = kit.mesh()
		var b := Burst.new()
		b.multimesh = MultiMesh.new()
		b.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		b.multimesh.mesh = _piece
		b.multimesh.instance_count = ACROSS * ACROSS
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.roughness = 1.0
		m.metallic_specular = 0.0
		b.material_override = m
		add_child(b)
		_all.append(b)
		return b
	_next = (_next + 1) % MOST
	return _all[_next]


## after: seconds to wait, for when many tiles change one after the other.
func play(tile: Vector3i, how: int, colour: Color, after := 0.0) -> void:
	var b := _burst()
	b.how = how
	b.since = -after
	b.number += 1
	b.position = MeshKit.at(tile) + Vector3(0, 0, 0.5)
	(b.material_override as StandardMaterial3D).albedo_color = colour
	b.visible = false


func _process(dt: float) -> void:
	for b in _all:
		if b.since > LONG[b.how]:
			b.visible = false
			continue
		b.since += dt
		b.visible = b.since >= 0.0 and b.since <= LONG[b.how]
		if not b.visible:
			continue
		var t := b.since / LONG[b.how]
		match b.how:
			CRUMBLE:
				_crumble(b, maxf(0.0, b.since - HOLD))
			GATHER:
				_crumble(b, (1.0 - t * t) * (LONG[CRUMBLE] - HOLD) * 0.8)
			PRESS:
				_press(b, t)
			LIFT:
				_press(b, 1.0 - t)


func _crumble(b: Burst, s: float) -> void:
	var k := s / (LONG[CRUMBLE] - HOLD)
	for i in ACROSS * ACROSS:
		@warning_ignore("integer_division")
		var home := Vector3(i % ACROSS - 1, i / ACROSS - 1, 0.0) * 0.32
		var r := Vector3(MeshKit.rnd(i, b.number, 1), MeshKit.rnd(i, b.number, 2), MeshKit.rnd(i, b.number, 3))
		var v := Vector3(home.x * 3.2 + r.x - 0.5, 1.3 + r.y * 1.6 + home.y, 1.4 + r.z * 1.8)
		var at := home + v * s + Vector3(0, -6.5 * s * s, 0)
		var turn := Basis.from_euler((r - Vector3.ONE * 0.5) * 14.0 * s)
		var big := (1.0 - k * k) * (0.72 + 0.4 * r.y)
		b.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * maxf(0.001, big)), at))


## Comes in too wide, is pressed too flat, and is then what is really there.
func _press(b: Burst, t: float) -> void:
	var swell := 1.0 + 0.34 * pow(1.0 - t, 2.0) * cos(t * 9.0)
	var thick := (1.0 - t) * (1.0 - t)
	for i in ACROSS * ACROSS:
		@warning_ignore("integer_division")
		var home := Vector3((i % ACROSS - 1) * swell, (i / ACROSS - 1) * (2.0 - swell), 0.0) * 0.33
		b.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.96 * swell, 0.96 * (2.0 - swell), maxf(0.002, thick))), home + Vector3(0, 0, thick * 0.25)))
