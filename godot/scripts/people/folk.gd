class_name Folk
extends RefCounted
## Shapes that every person is made of.


## A head in one piece, so that no two skins rub against each other: skull, cheeks and jaw, with the hair as a colour of it.
## jaw: how wide the lower half is against the upper one. chin: how far it sticks out. line: how far down the forehead the
## hair comes, 1 for the crown and 0 for the eyes. back: how far round the head the face goes, in radians from the front.
static func head(k: MeshKit, mid: Vector3, size: Vector3, jaw: float, chin: float, skin: Color, hair: Color, line := 0.55, back := 1.35, thick := 0.05) -> void:
	var rings := 24 if MeshKit.drawn else 9
	var sides := 40 if MeshKit.drawn else 14
	var speckle := 0.0 if MeshKit.drawn else 1.0
	k._round = MeshKit.drawn
	var at: Array[Vector3] = []
	for r in rings + 1:
		var a := PI * r / rings
		var y := cos(a)
		for i in sides:
			var b := TAU * (i + 0.5) / sides
			var e := Vector3(sin(b) * sin(a), y, cos(b) * sin(a))
			var low := smoothstep(0.1, -0.9, y)
			var wide := lerpf(1.0, jaw, low)
			var p := Vector3(e.x * wide, e.y, e.z * lerpf(1.0, 0.95, low) + chin * low * maxf(0.0, e.z + 0.2))
			at.append(p)
	var is_hair := func(p: Vector3) -> bool:
		return p.y > line or (absf(atan2(p.x, p.z)) > back + maxf(0.0, -p.y) * 0.5 and p.y > -0.62)
	for r in rings:
		for i in sides:
			var j := (i + 1) % sides
			var q := [at[r * sides + i], at[r * sides + j], at[(r + 1) * sides + j], at[(r + 1) * sides + i]]
			var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var hairy: bool = is_hair.call(c)
			var tone := (hair if hairy else skin) * (1.0 - (0.14 if hairy else 0.04) * speckle * MeshKit.rnd(r, i, 5))
			if speckle > 0.0 and not hairy and c.y < -0.15 and absf(c.x) > 0.55:
				tone = tone * 0.96
			for n in 4:
				q[n] = mid + (q[n] as Vector3) * size * (1.0 + (thick if hairy else 0.0))
			var out := c * Vector3(1.0 / size.x, 1.0 / size.y, 1.0 / size.z)
			if r > 0:
				k.tri(q[0], q[1], q[2], out, tone)
			if r < rings - 1:
				k.tri(q[0], q[2], q[3], out, tone)


## A lock of hair, a twist of straw: thick at the root, a point at the end.
static func lock(k: MeshKit, root: Vector3, tip: Vector3, r: float, colour: Color) -> void:
	k.bar(root, root.lerp(tip, 0.5) + Vector3(0, r * 0.3, 0), r, r * 0.75, 5, colour)
	k.bar(root.lerp(tip, 0.5) + Vector3(0, r * 0.3, 0), tip, r * 0.75, r * 0.08, 5, colour * 1.08)
