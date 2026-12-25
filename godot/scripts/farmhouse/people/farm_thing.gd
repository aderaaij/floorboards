class_name FarmThing
extends Node3D
## Something small that people take up and put down: a glass, a cap, a pipe. Whoever has it says so in every frame, with carry();
## when nobody does, it goes back to where it was put.

var size := 1.0 ## As big as whoever it belongs to.
var rest := Transform3D.IDENTITY
var taken := 0.0 ## 0: lying there, 1: in a hand.

var _hand := Transform3D.IDENTITY
var _carried := false
var level := 1.0: ## Of the milk.
	set(v):
		level = v
		if _milk:
			_milk.visible = v > 0.02
			_milk.scale = Vector3(1, maxf(0.02, v), 1)

var _milk: Node3D
var _still := true


func carry(at: Transform3D) -> void:
	_hand = Transform3D(at.basis.orthonormalized(), at.origin)
	_carried = true


func put(at: Vector3, turn := 0.0) -> void:
	rest = Transform3D(Basis(Vector3.UP, turn), at)


func settle(dt: float) -> void:
	taken = move_toward(taken, 1.0 if _carried else 0.0, dt * 4.5)
	_carried = false
	var k := smoothstep(0.0, 1.0, taken)
	var at := rest.interpolate_with(_hand, k) if k > 0.001 else rest
	global_transform = Transform3D(at.basis.scaled_local(Vector3.ONE * size), at.origin)


static func make(part: Callable, build: Callable) -> FarmThing:
	var t := FarmThing.new()
	part.call(t, build)
	return t


## All of them stand on their middle: y = 0 is half way up, where a hand takes them.
static func glass(part: Callable) -> FarmThing:
	var t := FarmThing.new()
	t._milk = Node3D.new()
	t.add_child(t._milk)
	t._milk.position.y = -0.052
	part.call(t._milk, func(k: MeshKit) -> void:
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.032, 0.08), Vector2(0.0, 0.08)]), 14, Color("f3f1e6")))
	var kit := MeshKit.new()
	kit.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, -0.058), Vector2(0.03, -0.058), Vector2(0.0375, 0.055), Vector2(0.035, 0.055), Vector2(0.028, -0.05)]), 14, Color.WHITE)
	var m := MeshInstance3D.new()
	m.mesh = kit.mesh()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.88, 0.95, 0.2)
	mat.roughness = 0.08
	mat.rim_enabled = true
	mat.rim = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(m)
	return t


static func cup(part: Callable) -> FarmThing:
	return make(part, func(k: MeshKit) -> void:
		var c := Color("d9d3c4")
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, -0.034), Vector2(0.024, -0.034), Vector2(0.038, -0.005), Vector2(0.04, 0.036), Vector2(0.036, 0.036), Vector2(0.03, -0.02), Vector2(0.0, -0.026)]), 12, c, 1.0, 0.04)
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.012, 0)), PackedVector2Array([Vector2(0.0398, 0.0), Vector2(0.0412, 0.008)]), 12, Color("6d8794"))
		for i in 3: # the crack that he keeps it for
			var a := 1.9 + 0.09 * (i % 2)
			var b := 1.9 + 0.09 * ((i + 1) % 2)
			k.bar(Vector3(cos(a) * 0.0405, 0.036 - i * 0.012, sin(a) * 0.0405), Vector3(cos(b) * 0.0395, 0.024 - i * 0.012, sin(b) * 0.0395), 0.0012, 0.001, 3, Color("5a5048"))
		var last := Vector3(0.037, 0.022, 0)
		for p: Vector3 in [Vector3(0.062, 0.016, 0), Vector3(0.06, -0.012, 0), Vector3(0.034, -0.016, 0)]:
			k.bar(last, p, 0.0055, 0.0055, 5, c * 0.95)
			last = p)


## Open in a hand: the face is up (y), the crown and the chain at -z.
static func watch(part: Callable) -> FarmThing:
	return make(part, func(k: MeshKit) -> void:
		var silver := Color("b9bcbb")
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, -0.008), Vector2(0.026, -0.007), Vector2(0.032, 0.0), Vector2(0.031, 0.006), Vector2(0.027, 0.006)]), 18, silver)
		k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.027, 0.005), Vector2(0.0, 0.0055)]), 18, Color("ece7d8"))
		for i in 12:
			var d := Vector3(sin(TAU * i / 12.0), 0, -cos(TAU * i / 12.0))
			k.bar(Vector3(0, 0.0062, 0) + d * 0.0205, Vector3(0, 0.0062, 0) + d * 0.0245, 0.0007, 0.0007, 4, Color("2c2f35"))
		k.bar(Vector3(0, 0.0068, 0), Vector3(-0.011, 0.0068, -0.009), 0.001, 0.0007, 4, Color("22252b"))
		k.bar(Vector3(0, 0.0068, 0), Vector3(0.012, 0.0068, 0.016), 0.0008, 0.0006, 4, Color("22252b"))
		k.bar(Vector3(0, 0, -0.03), Vector3(0, 0, -0.041), 0.004, 0.0045, 7, silver * 0.9)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, -1.2), Vector3(0, 0.012, 0.045)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.029, 0.001), Vector2(0.032, 0.005)]), 18, silver * 1.05)) # the lid


## Its bit is at +y, the ring at -y. No longer than a finger is wide.
static func key(part: Callable) -> FarmThing:
	return make(part, func(k: MeshKit) -> void:
		var c := Color("d8d6c4")
		k.bar(Vector3(0, -0.006, 0), Vector3(0, 0.026, 0), 0.0024, 0.002, 6, c)
		k.box(Transform3D(Basis.IDENTITY, Vector3(0.0035, 0.022, 0)), Vector3(0.006, 0.005, 0.002), c)
		var last := Vector3(0, -0.006, 0)
		for i in 9:
			var a := TAU * (i + 1) / 9.0
			var p := Vector3(sin(a) * 0.0095, -0.0155 + cos(a) * 0.0095, 0)
			k.bar(last, p, 0.0022, 0.0022, 5, c)
			last = p)


static func book(part: Callable) -> FarmThing:
	return make(part, func(k: MeshKit) -> void: # open, the lines along x
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.004, 0)), Vector3(0.24, 0.006, 0.165), Color("2c2a2e"))
		for side: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.BACK, side * 0.05), Vector3(side * 0.057, 0.003, 0)), Vector3(0.112, 0.008, 0.155), Color("e6dfca"))
			for i in 7:
				if side > 0.0 or i < 5:
					k.box(Transform3D(Basis(Vector3.BACK, side * 0.05), Vector3(side * 0.057, 0.0075, -0.055 + 0.018 * i)), Vector3(0.092, 0.0006, 0.0008), Color("a9a596")))


static func pen(part: Callable) -> FarmThing:
	return make(part, func(k: MeshKit) -> void: # the point is at 0
		k.bar(Vector3.ZERO, Vector3(0, 0.018, 0), 0.0012, 0.0042, 6, Color("b7b1a3"))
		k.bar(Vector3(0, 0.018, 0), Vector3(0, 0.135, 0), 0.0048, 0.0042, 7, Color("202a33")))


## A flat cap with a peak and nothing on it. The peak is at +z.
static func cap(part: Callable, cloth: Color) -> FarmThing:
	return make(part, func(k: MeshKit) -> void:
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3.ZERO), PackedVector2Array([Vector2(0.112, -0.025), Vector2(0.114, 0.014), Vector2(0.15, 0.046), Vector2(0.145, 0.062), Vector2(0.09, 0.072), Vector2(0.001, 0.082)]), 16, cloth, 1.08, 0.05)
		k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3.ZERO), PackedVector2Array([Vector2(0.1155, -0.022), Vector2(0.117, 0.006)]), 16, cloth * 0.55, 1.08)
		for i in 5: # the peak
			var a := (i - 2) * 0.33
			k.box(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.34), Basis(Vector3.UP, a) * Vector3(0, -0.028, 0.138)), Vector3(0.056, 0.007, 0.062), Color("17181b")))


## One glove, empty, over the edge of a hand or on a table.
static func glove(part: Callable, leather: Color, side: float) -> FarmThing:
	return make(part, func(k: MeshKit) -> void: # flat in x and z, the fingers to -x
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0.0, 0, 0)), Vector3(0.05, 0.011, 0.034), 5, 9, leather)
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0.055, 0, 0)), Vector3(0.036, 0.012, 0.038), 5, 9, leather * 0.92)
		for i in 4:
			var z := (0.024 - 0.0155 * i) * side
			k.bar(Vector3(-0.036, 0, z), Vector3(-0.1 + 0.008 * absf(i - 1.0), -0.003, z * 1.35 + 0.004 * (i % 2)), 0.0098, 0.0075, 6, leather * (1.0 - 0.04 * (i % 2)))
		k.bar(Vector3(0.0, 0, 0.026 * side), Vector3(-0.046, -0.002, 0.058 * side), 0.0105, 0.008, 6, leather * 0.96))
