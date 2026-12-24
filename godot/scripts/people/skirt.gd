class_name Skirt
extends MeshInstance3D
## The lower half of a long coat. It hangs from the waist, swings after its owner, and goes round the legs.

const SIDES := 12
const RINGS := 4

var colour := Color.WHITE
var long := 0.3 ## From the waist to the hem.
var wide := 0.255 ## Of the hem.
var top := 0.158
var deep := 0.8 ## Front to back, against side to side.
var leg := 0.085

var _mesh := ArrayMesh.new()
var _tones := PackedColorArray()
var _swing := Vector3.ZERO
var _speed := Vector3.ZERO


func _ready() -> void:
	mesh = _mesh
	for k in RINGS - 1:
		for i in SIDES:
			var c := colour * (0.9 - 0.16 * MeshKit.rnd(i, k, 3) - (0.12 if k == RINGS - 2 else 0.0))
			if i == 0: # where it is buttoned
				c = colour * 0.72
			for n in 6:
				_tones.append(c)


## push: which way the coat is left behind, in the space of the figure.
func hang(rig: BodyRig, push: Vector3, dt: float) -> void:
	var n := maxi(1, ceili(dt / 0.02))
	for i in n:
		var h := dt / n
		_speed += ((push - _swing) * 90.0 - _speed * 9.0) * h
		_swing += _speed * h
	_swing = _swing.limit_length(0.16)
	var waist := rig.pelvis.transform
	var at := PackedVector3Array()
	at.resize(RINGS * SIDES)
	for k in RINGS:
		var t := float(k) / (RINGS - 1)
		for i in SIDES:
			var a := TAU * (i - 0.5) / SIDES
			var out := Vector3(sin(a), 0, cos(a) * deep)
			var p := waist * (out * top + Vector3(0, 0.05, 0))
			if k > 0:
				p += out * (wide - top) * pow(t, 0.8) + _swing * t * t
				p.y -= long * t * (1.0 - 0.02 * (i % 3))
				var way := out.normalized()
				var side := 0 if out.x < 0.0 else 1
				for s in 2:
					if s != side and absf(out.x) > 0.4:
						continue
					var hip := rig.hips[s]
					var knee := rig.knees[s]
					var foot := rig.ankles[s]
					var here: Vector3
					if p.y >= knee.y:
						here = hip.lerp(knee, clampf((hip.y - p.y) / maxf(0.02, hip.y - knee.y), 0.0, 1.0))
					else:
						here = knee.lerp(foot, clampf((knee.y - p.y) / maxf(0.02, knee.y - foot.y), 0.0, 1.0))
					var far := (here - p).dot(way) + leg
					if knee.y > p.y:
						far = maxf(far, (knee - p).dot(way) + leg * 0.8)
					if far > 0.0:
						p += way * far
				p.y = maxf(p.y, 0.02 + 0.01 * (i % 2))
			at[k * SIDES + i] = p
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	verts.resize((RINGS - 1) * SIDES * 6)
	normals.resize(verts.size())
	var v := 0
	for k in RINGS - 1:
		for i in SIDES:
			var j := (i + 1) % SIDES
			var a := at[k * SIDES + i]
			var b := at[k * SIDES + j]
			var c := at[(k + 1) * SIDES + j]
			var d := at[(k + 1) * SIDES + i]
			var m := (d - a).cross(b - a).normalized()
			var l := (d - b).cross(c - b).normalized()
			verts[v] = a
			verts[v + 1] = b
			verts[v + 2] = d
			verts[v + 3] = b
			verts[v + 4] = c
			verts[v + 5] = d
			for q in 3:
				normals[v + q] = m
				normals[v + 3 + q] = l
			v += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = _tones
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
