class_name SoldierLooks
extends RefCounted
## Dresses the bones of a soldier as one of the people in Cast. No badges and no signs: nobody's army.

const LEATHER := Color("5a483c")
const BOOT := Color("2b2826")
const STEEL := Color("8b8f92")


static func dress(rig: BodyRig, who: String, part: Callable) -> Dictionary:
	var me: Dictionary = Cast.PEOPLE[who]
	var g: float = me.girth
	var coat: Color = me.coat
	var out := {}
	rig.shoulder = Vector3(0.125 + 0.035 * g, 0.29, 0.0)
	rig.hip = 0.066 + 0.012 * g
	part.call(rig.chest, func(k: MeshKit) -> void:
		var belly := 0.05 * maxf(0.0, g - 1.0) * 3.0
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0, belly * 0.35)), PackedVector2Array([Vector2(0.15 * g, -0.06), Vector2(0.155 * g + belly * 0.5, 0.07),
			Vector2(0.168 * g, 0.2), Vector2(0.155 * g, 0.3), Vector2(0.085, 0.375), Vector2(0.01, 0.38)]), 12, coat, 0.78, 0.13)
		# the belt, the line of buttons and the strap of what he carries
		k.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0, belly * 0.35)), PackedVector2Array([Vector2(0.16 * g, -0.045), Vector2(0.162 * g + belly * 0.3, 0.012)]), 12, LEATHER, 0.8)
		for i in 3:
			k.box(Transform3D(Basis.IDENTITY, Vector3(0.018, 0.09 + 0.075 * i, 0.128 * g + belly * (0.7 - 0.28 * i))), Vector3(0.022, 0.022, 0.02), STEEL)
		k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.016, 0.13 * g + belly * 0.6)), Vector3(0.05, 0.045, 0.02), STEEL)
		for side: float in [-1.0, 1.0]: # the collar, turned up against the cold
			k.box(Transform3D(Basis(Vector3.BACK, side * 0.35) * Basis(Vector3.RIGHT, -0.3), Vector3(side * 0.06, 0.365, 0.055)), Vector3(0.075, 0.09, 0.022), coat * 0.82)
		k.box(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.385, -0.07)), Vector3(0.15, 0.1, 0.025), coat * 0.82)
		_load(k, who, g))
	part.call(rig.pelvis, func(k: MeshKit) -> void:
		k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(0.135 * g, 0.09, 0.115 * g), 5, 9, coat * 0.7))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var arm := 0.85 + 0.15 * g
		part.call(rig.upper[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3(0.068, 0.06, 0.065) * arm, 5, 8, coat * 0.95, 0.04, i)
			k.bar(Vector3.ZERO, Vector3(0, -rig.upper_arm, 0), 0.062 * arm, 0.052 * arm, 8, coat * 0.95))
		part.call(rig.fore[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.052 * arm, 4, 7, coat * 0.92)
			k.bar(Vector3.ZERO, Vector3(0, -rig.fore_arm + 0.03, 0), 0.05 * arm, 0.054 * arm, 8, coat)
			k.bar(Vector3(0, -rig.fore_arm + 0.055, 0), Vector3(0, -rig.fore_arm + 0.02, 0), 0.06 * arm, 0.06 * arm, 8, coat * 0.78))
		part.call(rig.hands[i], func(k: MeshKit) -> void:
			var glove: Color = me.skin if who != Cast.CAREFUL else Color("6d6258")
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), Vector3(0.04, 0.05, 0.034), 5, 7, glove, 0.04, 2)
			k.bar(Vector3(-side * 0.02, -0.005, 0.02), Vector3(-side * 0.036, -0.04, 0.045), 0.016, 0.013, 5, glove * 0.95))
		part.call(rig.thighs[i], func(k: MeshKit) -> void:
			k.bar(Vector3.ZERO, Vector3(0, -rig.thigh, 0), 0.078, 0.062, 8, coat * 0.62))
		part.call(rig.shins[i], func(k: MeshKit) -> void:
			k.ball(Transform3D.IDENTITY, Vector3.ONE * 0.062, 4, 7, coat * 0.6)
			k.bar(Vector3.ZERO, Vector3(0, -0.09, 0), 0.06, 0.056, 8, coat * 0.6)
			k.bar(Vector3(0, -0.07, 0), Vector3(0, -rig.shin, 0), 0.066, 0.052, 8, BOOT * 1.25))
		part.call(rig.feet[i], func(k: MeshKit) -> void:
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.028, 0.035)), Vector3(0.098, 0.06, 0.19), BOOT * 1.2, 0.012, 3)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(0, -0.018, 0.105)), Vector3(0.05, 0.036, 0.055), 4, 7, BOOT * 1.3)
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.055, 0.03)), Vector3(0.106, 0.014, 0.205), BOOT * 0.7))
	_head(rig, who, me, part, out)
	return out


## What hangs on his back. It is the easiest thing to know him by in the dark.
static func _load(k: MeshKit, who: String, g: float) -> void:
	var back := -0.13 * g
	match who:
		Cast.TALL: # a blanket roll, worn across
			k.bar(Vector3(-0.17, 0.02, back - 0.03), Vector3(0.15, 0.36, back - 0.02), 0.052, 0.052, 8, Color("8b938f"))
			for t: float in [0.25, 0.72]:
				var p := Vector3(-0.17, 0.02, back - 0.03).lerp(Vector3(0.15, 0.36, back - 0.02), t)
				k.bar(p - Vector3(0.012, 0.013, 0), p + Vector3(0.012, 0.013, 0), 0.057, 0.057, 8, LEATHER)
			k.bar(Vector3(-0.15, 0.03, 0.09), Vector3(0.12, 0.34, 0.08), 0.014, 0.014, 5, LEATHER)
		Cast.EAGER: # far more than anyone needs for one night
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, 0.2, back - 0.09)), Vector3(0.3, 0.36, 0.17), Color("6b6250"), 0.03, 4)
			k.bar(Vector3(-0.18, 0.42, back - 0.09), Vector3(0.18, 0.42, back - 0.09), 0.06, 0.06, 8, Color("8b9a7f"))
			k.bar(Vector3(0.17, 0.13, back - 0.1), Vector3(0.21, 0.1, back - 0.1), 0.055, 0.055, 8, STEEL * 0.8) # a pan
			k.bar(Vector3(0.19, 0.12, back - 0.1), Vector3(0.2, 0.34, back - 0.1), 0.012, 0.012, 5, STEEL * 0.7)
			for x: float in [-0.09, 0.09]:
				k.bar(Vector3(x, 0.02, 0.115), Vector3(x, 0.32, 0.075), 0.015, 0.015, 5, LEATHER)
		Cast.SERGEANT:
			k.bar(Vector3(-0.13, 0.33, 0.1), Vector3(0.17, -0.02, 0.135), 0.017, 0.017, 5, LEATHER * 1.15)
			k.box(Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.21, -0.06, -0.03)), Vector3(0.055, 0.15, 0.17), LEATHER, 0.01, 5)
		Cast.THIRSTY: # a canteen, a cup, and room for one bottle more
			k.ball(Transform3D(Basis.IDENTITY, Vector3(-0.19, -0.06, -0.04)), Vector3(0.05, 0.075, 0.07), 5, 8, Color("75806f"))
			k.bar(Vector3(-0.19, 0.0, -0.04), Vector3(-0.19, 0.035, -0.04), 0.02, 0.018, 6, STEEL)
			k.bar(Vector3(0.185, -0.02, -0.06), Vector3(0.19, -0.09, -0.06), 0.035, 0.03, 7, STEEL)
			k.bar(Vector3(0.13, 0.33, 0.09), Vector3(-0.18, 0.0, 0.1), 0.014, 0.014, 5, LEATHER)
		Cast.CAREFUL:
			k.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.16, back - 0.045)), Vector3(0.22, 0.24, 0.085), LEATHER * 0.95, 0.012, 6)
			for x: float in [-0.06, 0.06]:
				k.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.13, back - 0.092)), Vector3(0.022, 0.13, 0.012), LEATHER * 1.4)


static func _head(rig: BodyRig, who: String, me: Dictionary, part: Callable, out: Dictionary) -> void:
	var skin: Color = me.skin
	var hair: Color = me.hair
	var cap: Color = me.cap
	var size: Vector3 = {Cast.TALL: Vector3(0.105, 0.148, 0.118), Cast.EAGER: Vector3(0.13, 0.128, 0.124), Cast.SERGEANT: Vector3(0.132, 0.138, 0.13),
		Cast.THIRSTY: Vector3(0.136, 0.13, 0.128), Cast.CAREFUL: Vector3(0.112, 0.138, 0.12)}[who]
	var mid := Vector3(0, size.y + 0.012, 0.012)
	part.call(rig.head, func(k: MeshKit) -> void:
		k.bar(Vector3(0, -0.05, -0.01), Vector3(0, 0.05, 0.0), 0.058, 0.06, 8, skin * 0.88)
		var jaw: float = {Cast.TALL: 0.8, Cast.EAGER: 0.82, Cast.SERGEANT: 1.0, Cast.THIRSTY: 1.02, Cast.CAREFUL: 0.74}[who]
		Folk.head(k, mid, size, jaw, 0.1, skin, hair, 0.62, 1.55 if who != Cast.EAGER else 1.4)
		for side: float in [-1.0, 1.0]:
			var ear := 0.04 if who == Cast.EAGER else 0.028
			k.ball(Transform3D(Basis(Vector3.UP, side * 0.5), mid + Vector3(side * (size.x + ear * 0.35), -0.012, 0.0)), Vector3(ear * 0.6, ear * 1.15, ear * 0.7), 4, 7, skin * 0.93)
		_nose(k, who, mid + Vector3(0, 0, size.z), skin))
	var hat := Node3D.new()
	rig.head.add_child(hat)
	out.hat = hat
	hat.position = mid
	part.call(hat, func(k: MeshKit) -> void: _hat(k, who, size, cap))
	var ink := Color("1c1f27")
	out.face = Face.make(rig.head, part, mid + Vector3(0, 0.012 if who != Cast.EAGER else -0.004, size.z * 0.985), 0.047 if who != Cast.TALL else 0.04, 0.0145,
		3.4, ink, hair * 0.75, Color("5a3436"))
	if who == Cast.SERGEANT:
		var beard := Node3D.new()
		rig.head.add_child(beard)
		beard.position = mid + Vector3(0, -0.043, size.z + 0.006)
		part.call(beard, func(k: MeshKit) -> void:
			for side: float in [-1.0, 1.0]:
				k.bar(Vector3(side * 0.002, 0.004, 0.006), Vector3(side * 0.05, -0.012, -0.002), 0.021, 0.017, 6, hair)
				k.bar(Vector3(side * 0.05, -0.012, -0.002), Vector3(side * 0.09, 0.016, -0.022), 0.017, 0.004, 6, hair * 1.1))
		out.moustache = beard
	if who == Cast.CAREFUL:
		part.call(rig.head, func(k: MeshKit) -> void:
			for side: float in [-1.0, 1.0]:
				var c := mid + Vector3(side * 0.047, 0.012, size.z + 0.012)
				for i in 9:
					var a := TAU * i / 9.0
					var b := TAU * (i + 1) / 9.0
					k.bar(c + Vector3(cos(a), sin(a), 0) * 0.032, c + Vector3(cos(b), sin(b), 0) * 0.032, 0.0055, 0.0055, 4, Color("d4dadb"))
				k.bar(c + Vector3(side * 0.03, 0, 0), mid + Vector3(side * (size.x + 0.012), 0.005, 0.0), 0.0045, 0.0045, 4, Color("d4dadb"))
			k.bar(mid + Vector3(-0.016, 0.016, size.z + 0.014), mid + Vector3(0.016, 0.016, size.z + 0.014), 0.0045, 0.0045, 4, Color("d4dadb")))
	if who == Cast.TALL or who == Cast.THIRSTY:
		part.call(rig.head, func(k: MeshKit) -> void:
			k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, -0.045, 0.004)), PackedVector2Array([Vector2(0.075, -0.012), Vector2(0.105, 0.012), Vector2(0.104, 0.045), Vector2(0.08, 0.07)]), 10, me.scarf, 0.95, 0.16))


static func _hat(k: MeshKit, who: String, size: Vector3, cap: Color) -> void:
	var r := size.x
	match who:
		Cast.TALL: # a soft cap with the flaps down
			k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(0, 0.03, -0.006)), PackedVector2Array([Vector2(r * 1.1, 0.0), Vector2(r * 1.13, 0.05), Vector2(r * 1.02, 0.12), Vector2(0.01, 0.135)]), 11, cap, 1.12, 0.12)
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, 0.062, size.z + 0.024)), Vector3(0.15, 0.013, 0.07), cap * 0.7)
			for side: float in [-1.0, 1.0]:
				k.box(Transform3D(Basis(Vector3.BACK, side * 0.12), Vector3(side * (r + 0.012), -0.02, -0.01)), Vector3(0.02, 0.12, 0.09), cap * 0.9, 0.01, 3)
		Cast.EAGER: # made for a bigger head
			k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, 0.032, 0)), PackedVector2Array([Vector2(r * 1.14, 0.0), Vector2(r * 1.16, 0.06), Vector2(r * 1.62, 0.105), Vector2(r * 1.55, 0.135), Vector2(0.01, 0.15)]), 12, cap, 1.0, 0.12)
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0.044, size.z + 0.03)), Vector3(0.19, 0.014, 0.08), Color("23282a"))
			k.lathe(Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, 0.032, 0)), PackedVector2Array([Vector2(r * 1.17, 0.004), Vector2(r * 1.185, 0.034)]), 12, Color("23282a"))
		Cast.SERGEANT: # the flat one, brushed
			k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0.052, 0)), PackedVector2Array([Vector2(r * 1.04, 0.0), Vector2(r * 1.05, 0.055), Vector2(r * 1.36, 0.095), Vector2(r * 1.3, 0.115), Vector2(0.01, 0.12)]), 12, cap, 1.03, 0.1)
			k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0.052, 0)), PackedVector2Array([Vector2(r * 1.065, 0.004), Vector2(r * 1.075, 0.03)]), 12, Color("8f8a86"), 1.03)
			k.box(Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0.06, size.z + 0.022)), Vector3(0.17, 0.013, 0.07), Color("201d24"))
		Cast.THIRSTY: # knitted, and pushed back
			k.lathe(Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, 0.12), Vector3(0, 0.03, -0.016)), PackedVector2Array([Vector2(r * 1.13, 0.0), Vector2(r * 1.15, 0.045), Vector2(r * 1.05, 0.055),
				Vector2(r * 1.0, 0.1), Vector2(r * 0.62, 0.15), Vector2(0.012, 0.17)]), 11, cap * 1.1, 1.0, 0.16)
			k.ball(Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.2, -0.068)), Vector3.ONE * 0.032, 5, 7, cap * 1.5, 0.2, 5)
		Cast.CAREFUL: # pulled down on one side
			k.lathe(Transform3D(Basis(Vector3.BACK, 0.14), Vector3(0, 0.056, -0.004)), PackedVector2Array([Vector2(r * 1.06, 0.0), Vector2(r * 1.08, 0.03), Vector2(r * 1.42, 0.05), Vector2(r * 1.3, 0.09), Vector2(0.01, 0.105)]), 11, cap, 1.06, 0.12)


static func _nose(k: MeshKit, who: String, front: Vector3, skin: Color) -> void:
	match who:
		Cast.TALL: # long, and it runs
			k.bar(front + Vector3(0, 0.02, -0.018), front + Vector3(0, -0.032, 0.03), 0.016, 0.022, 6, skin * 0.95)
			k.ball(Transform3D(Basis.IDENTITY, front + Vector3(0, -0.036, 0.03)), Vector3(0.022, 0.018, 0.018), 4, 6, Color("c48b7c"))
		Cast.EAGER:
			k.ball(Transform3D(Basis.IDENTITY, front + Vector3(0, -0.014, 0.004)), Vector3.ONE * 0.02, 4, 6, skin * 1.04)
		Cast.SERGEANT:
			k.ball(Transform3D(Basis.IDENTITY, front + Vector3(0, -0.01, 0.006)), Vector3(0.03, 0.028, 0.026), 5, 7, skin * 0.98)
		Cast.THIRSTY:
			k.ball(Transform3D(Basis.IDENTITY, front + Vector3(0, -0.012, 0.01)), Vector3(0.034, 0.03, 0.03), 5, 7, Color("c0655a"))
			for side: float in [-1.0, 1.0]:
				k.ball(Transform3D(Basis.IDENTITY, front + Vector3(side * 0.066, -0.028, -0.034)), Vector3(0.03, 0.022, 0.02), 4, 6, Color("cc8272"))
		Cast.CAREFUL:
			k.bar(front + Vector3(0, 0.015, -0.012), front + Vector3(0, -0.028, 0.02), 0.011, 0.017, 6, skin * 0.97)
