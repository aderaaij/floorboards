class_name FarmMorning
extends Node3D
## What the first daylight shows outside: a wet field that goes up, the road over it, and three people on it who are small
## already. Nobody sees it at night. Left of the house, where the card leaves room for it.

const STEP := 1.6

var _three: Array[Node3D] = []
var _legs: Array[Node3D] = []


func build(room: FarmRoom) -> void:
	var field := MeshKit.new()
	for i in range(-22, 24):
		for k in 11:
			var x := i * STEP
			var z := -6.6 - k * STEP
			field.quad(_at(x, z), _at(x + STEP, z), _at(x + STEP, z - STEP), _at(x, z - STEP), Vector3.UP, Color("6f7c6a") * (0.85 + 0.3 * MeshKit.rnd(i, k, 12)))
	room.add(field, "plain", self)
	var road := MeshKit.new()
	for i in 40:
		var a := way(i / 40.0)
		var b := way((i + 1) / 40.0)
		var side := Vector3(-(b - a).z, 0, (b - a).x).normalized()
		var wa := lerpf(0.75, 0.22, i / 40.0)
		var wb := lerpf(0.75, 0.22, (i + 1) / 40.0)
		var up := Vector3(0, 0.05, 0)
		road.quad(a - side * wa + up, a + side * wa + up, b + side * wb + up, b - side * wb + up, Vector3.UP, Color("b3aca0") * (0.92 + 0.12 * MeshKit.rnd(i, 3)))
		for s: float in [-0.45, 0.45]: # the ruts, with the sky in them
			road.quad(a + side * wa * (s - 0.13) + up * 1.3, a + side * wa * (s + 0.13) + up * 1.3, b + side * wb * (s + 0.13) + up * 1.3, b + side * wb * (s - 0.13) + up * 1.3, Vector3.UP, Color("dfe7ea") if i % 5 < 3 else Color("8d877f"))
	room.add(road, "plain", self)
	var trees := MeshKit.new()
	for i in 7: # bare ones along the road
		var p := way(0.16 + i * 0.13) + Vector3(1.1 if i % 2 else -0.3, 0, -1.5) * lerpf(1.5, 0.6, i / 7.0)
		var size := lerpf(1.0, 0.4, i / 7.0)
		trees.bar(p, p + Vector3(0.05, 1.7, 0) * size, 0.09 * size, 0.05 * size, 5, Color("4d4a48"))
		for b in 7:
			var y := 0.9 + 0.13 * b
			var out := 0.75 - 0.05 * b
			trees.bar(p + Vector3(0.03, y, 0) * size, p + Vector3(out if b % 2 else -out, y + 0.75, 0.2 * sin(b * 2.0)) * size, 0.035 * size, 0.008 * size, 3, Color("4d4a48"))
	room.add(trees, "plain", self)
	var coats: Array[Color] = [Color("6a4c56"), Color("a5565c"), Color("44546a")]
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		_three.append(n)
		var tall := 0.66 if i == 1 else 1.0 - 0.05 * i
		var kit := MeshKit.new()
		var t := Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3.ZERO)
		kit.lathe(t, [Vector2(0.30, 0.62), Vector2(0.27, 1.0), Vector2(0.24, 1.45), Vector2(0.09, 1.66)], 8, coats[i], 0.75)
		kit.ball(Transform3D(Basis.IDENTITY, Vector3(0, 1.86, 0) * tall), Vector3(0.17, 0.20, 0.17) * (tall * 0.5 + 0.55), 5, 8, Color("3b3230") if i else Color("7c6a5c"))
		for side: float in [-1.0, 1.0]: # the two on the outside hold the small one's hands
			var hand := Vector3(side * 0.42, 0.72, 0.0) * tall
			if i == 1:
				hand = Vector3(side * 0.40, 0.92, 0.0)
			elif side == (1.0 if i == 0 else -1.0):
				hand = Vector3(side * 0.42, 0.92, 0.0)
			kit.bar(Vector3(side * 0.21, 1.42, 0) * tall, hand, 0.075 * tall, 0.055 * tall, 5, coats[i] * 0.85)
			var leg := Node3D.new()
			leg.position = Vector3(side * 0.12, 0.72, 0) * tall
			n.add_child(leg)
			_legs.append(leg)
			var l := MeshKit.new()
			l.bar(Vector3.ZERO, Vector3(0, -0.70 * tall, 0), 0.095 * tall, 0.07 * tall, 5, Color("3c3d42"))
			room.add(l, "plain", leg)
		if i != 1: # what they have, on their backs
			kit.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0.24) * tall), Vector3(0.36, 0.46, 0.2), Color("857a62") if i else Color("6f7a6a"), 0.04, i)
		room.add(kit, "plain", n)
	show_at(0.0, 0.0)


static func _at(x: float, z: float) -> Vector3:
	return Vector3(x, -0.24 + 2.7 * pow(smoothstep(-6.0, -24.0, z), 1.2) + 0.12 * sin(x * 0.45 + z * 0.3), z)


## The road from behind the door, round the hill. k: 0 near the house, 1 where it is lost to sight.
static func way(k: float) -> Vector3:
	return _at(-0.6 - 12.5 * k + 3.4 * sin(k * 5.2) * k, -7.2 - 15.0 * k)


## t: seconds since the morning began.
func show_at(day: float, t: float) -> void:
	visible = day > 0.01
	var on := maxf(0.0, t - FarmRoom.AWAY)
	var k := 0.10 + 0.72 * (1.0 - exp(-on / 45.0))
	for i in 3:
		var n := _three[i]
		n.visible = t > FarmRoom.AWAY
		var ahead := way(k + 0.02) - way(k)
		var small := lerpf(0.92, 0.34, k)
		var side := Vector3(-ahead.z, 0, ahead.x).normalized()
		n.position = way(k) + side * (i - 1) * 0.82 * small + Vector3(0, 0.05 + 0.03 * absf(sin(on * 4.2 + i)) * small, 0)
		n.scale = Vector3.ONE * small
		n.rotation.y = atan2(-ahead.x, -ahead.z)
		for s in 2:
			_legs[i * 2 + s].rotation.x = 0.42 * sin(on * 4.2 * (1.35 if i == 1 else 1.0) + i + PI * s)
