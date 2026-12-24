class_name DuelHat
extends RefCounted
## Makes the hider in the yard the player that sits on the cards: the second one wears a knitted hat and a coat the colour of
## wine. The clothes hang on the figure of the single player, which knows nothing about it.

const HAT := Color("8c4b5b")


static func dress(figure: HiderFigure, who: int) -> void:
	if figure == null or figure.get_meta("who", 0) == who:
		return
	figure.set_meta("who", who)
	if not figure.has_meta("hat"):
		var kit := MeshKit.new()
		var tilt := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.142, 0.008))
		kit.lathe(tilt, PackedVector2Array([Vector2(0.164, 0.045), Vector2(0.18, 0.055), Vector2(0.182, 0.095), Vector2(0.168, 0.106)]), 12, HAT.lightened(0.25), 0.97, 0.1)
		kit.lathe(tilt, PackedVector2Array([Vector2(0.17, 0.098), Vector2(0.166, 0.14), Vector2(0.13, 0.195), Vector2(0.07, 0.226), Vector2(0.004, 0.234)]), 12, HAT, 0.97, 0.14)
		kit.ball(tilt * Transform3D(Basis.IDENTITY, Vector3(0, 0.255, 0)), Vector3.ONE * 0.045, 5, 8, HAT.lightened(0.35), 0.12, 3)
		var hat := MeshInstance3D.new()
		hat.mesh = kit.mesh()
		hat.material_override = figure._mat
		figure._rig.head.add_child(hat)
		figure.set_meta("hat", hat)
	(figure.get_meta("hat") as MeshInstance3D).visible = who == 1
	for m: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if m == figure.get_meta("hat") or not m.mesh is ArrayMesh:
			continue
		if not m.has_meta("coats"):
			m.set_meta("coats", [m.mesh, _dyed(m.mesh as ArrayMesh)])
		m.mesh = m.get_meta("coats")[who]


## The same mesh with the blue cloth dyed. Hair and earth are darker, and stay as they are.
static func _dyed(mesh: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	var changed := false
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		if a[Mesh.ARRAY_COLOR] != null:
			var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for k in colours.size():
				var c := colours[k]
				if c.h > 0.5 and c.h < 0.62 and c.s > 0.22 and c.v > 0.36:
					var to := DuelFaces.COATS[1] if c.s < 0.39 else DuelFaces.DARKS[1]
					var was := HiderFigure.COAT if c.s < 0.39 else HiderFigure.COAT_DARK
					var by := c.v / was.v
					colours[k] = Color(to.r * by, to.g * by, to.b * by, c.a)
					changed = true
			a[Mesh.ARRAY_COLOR] = colours
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(i), a)
	return out if changed else mesh
