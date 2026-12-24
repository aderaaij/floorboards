class_name Buried
extends Node3D
## What lies in the ground and is no use to anybody: pebbles, roots, and a few lost things. Whoever digs one up finds it on a
## stone beside the well afterwards. All of it follows from the tiles, so undo buries it again.

const FINDS: Dictionary[String, Vector3i] = {
	"coin": Vector3i(21, 11, 2), "spoon": Vector3i(20, 11, 3), "horseshoe": Vector3i(21, 11, 4), "clay_pipe": Vector3i(23, 11, 2),
	"boot": Vector3i(22, 11, 3), "bottle": Vector3i(20, 13, 2), "bone": Vector3i(22, 13, 4), "key": Vector3i(26, 9, 4),
	"horse": Vector3i(22, 16, 4), "shell": Vector3i(23, 12, 2), "bone_b": Vector3i(9, 16, 0), "bottle_b": Vector3i(29, 11, 1),
}
const SHELF := Vector3(18.1, 0.0, -5.75)
const PEBBLES := 460
const ROOTS := 64

signal found(key: String)

var _pebbles: MultiMeshInstance3D
var _roots: Array[MultiMeshInstance3D] = []
var _things: Dictionary[String, MeshInstance3D] = {}
var _up: Dictionary[String, bool] = {}
var _since: Dictionary[String, float] = {} ## How long ago it came out of the ground.
var _shelf: MeshInstance3D
var _state: GameState


func build(scenery: Scenery) -> void:
	var kit := MeshKit.new()
	kit.ball(Transform3D.IDENTITY, Vector3(1.0, 0.78, 0.55), 4, 6, Color.WHITE, 0.5, 3)
	_pebbles = _many(kit.mesh(), scenery)
	for k in 4:
		_roots.append(_many(_root(k), scenery))
	for key in FINDS:
		var m := scenery._add(_thing(key.trim_suffix("_b")), Color.WHITE, 1, self)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(m.material_override as ShaderMaterial).set_shader_parameter("glow", Color(0.34, 0.35, 0.42, 0.05)) # never a black hole in the shade
		_things[key] = m
		_up[key] = false
	var flat := MeshKit.new()
	flat.box(Transform3D(Basis(Vector3.UP, 0.06), Vector3(0, 0.05, 0)), Vector3(2.7, 0.14, 0.62), Color("66727b"), 0.09, 5)
	_shelf = scenery._add(flat.mesh(), Color.WHITE, 0, self)
	_shelf.position = SHELF


func _many(mesh: Mesh, scenery: Scenery) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = scenery._material(Color.WHITE, 1)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


## One root with its branches. It hangs from its own origin.
static func _root(k: int) -> Mesh:
	var kit := MeshKit.new()
	var at := Vector3.ZERO
	var tone := Color("6b574a")
	var long := 3 + k
	for i in long:
		var to := at + Vector3((MeshKit.rnd(k, i, 1) - 0.5) * 0.16, -0.17 - 0.05 * MeshKit.rnd(k, i, 2), (MeshKit.rnd(k, i, 3) - 0.5) * 0.03)
		var thick := 0.034 * (1.0 - float(i) / long)
		kit.bar(at, to, thick + 0.008, thick + 0.002, 4, tone * (1.0 - 0.12 * MeshKit.rnd(k, i)))
		if i > 0:
			var side := -1.0 if (i + k) % 2 else 1.0
			var tip := at + Vector3(side * (0.12 + 0.12 * MeshKit.rnd(k, i, 5)), -0.10 - 0.1 * MeshKit.rnd(k, i, 6), 0.01)
			kit.bar(at, tip, thick * 0.6 + 0.004, 0.003, 3, tone * 0.92)
		at = to
	return kit.mesh()


static func _thing(key: String) -> Mesh:
	var kit := MeshKit.new()
	match key:
		"coin":
			kit.bar(Vector3(0, 0, -0.02), Vector3(0, 0, 0.02), 0.13, 0.13, 10, Color("8fa39b"))
			kit.bar(Vector3(0, 0, 0.02), Vector3(0, 0, 0.032), 0.085, 0.08, 8, Color("6f857e"))
		"spoon":
			kit.bar(Vector3(-0.3, -0.04, 0), Vector3(0.1, 0.02, 0), 0.02, 0.016, 5, Color("93a1a8"))
			kit.ball(Transform3D(Basis(Vector3.BACK, 0.14), Vector3(0.2, 0.04, 0)), Vector3(0.12, 0.075, 0.03), 4, 8, Color("a5b3b9"))
		"horseshoe":
			var last := Vector3.ZERO
			for i in 9:
				var a := lerpf(-0.75, PI + 0.75, i / 8.0)
				var p := Vector3(cos(a) * 0.2, sin(a) * 0.23, 0)
				if i:
					kit.bar(last, p, 0.045, 0.045, 5, Color("7d6a62") if i % 3 else Color("6b5a55"))
				last = p
		"clay_pipe":
			kit.bar(Vector3(-0.34, 0.02, 0), Vector3(0.16, -0.05, 0), 0.016, 0.026, 6, Color("c9c4b8"))
			kit.lathe(Transform3D(Basis(Vector3.BACK, -0.25), Vector3(0.18, -0.07, 0)), [Vector2(0.03, -0.02), Vector2(0.075, 0.07), Vector2(0.06, 0.19), Vector2(0.03, 0.18)], 8, Color("d2cdc0"))
		"boot":
			kit.lathe(Transform3D(Basis.IDENTITY, Vector3(-0.08, -0.08, 0)), [Vector2(0.1, 0.0), Vector2(0.095, 0.2), Vector2(0.125, 0.34), Vector2(0.09, 0.32)], 8, Color("5d4a40"), 0.85, 0.2)
			kit.box(Transform3D(Basis.IDENTITY, Vector3(0.05, -0.13, 0)), Vector3(0.36, 0.13, 0.17), Color("574438"), 0.05, 7)
			kit.box(Transform3D(Basis(Vector3.BACK, -0.22), Vector3(0.08, -0.22, 0)), Vector3(0.36, 0.035, 0.18), Color("3a302b"), 0.02, 8) # the sole has come loose
		"bottle":
			kit.lathe(Transform3D(Basis(Vector3.BACK, 1.2), Vector3(0.18, -0.06, 0)), [Vector2(0.001, 0.0), Vector2(0.1, 0.01), Vector2(0.1, 0.24), Vector2(0.035, 0.34), Vector2(0.035, 0.46), Vector2(0.045, 0.47)], 9, Color("52796d"), 1.0, 0.2)
		"bone":
			kit.bar(Vector3(-0.22, -0.03, 0), Vector3(0.22, 0.04, 0), 0.035, 0.035, 6, Color("c4bdab"))
			for x: float in [-1.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					kit.ball(Transform3D(Basis.IDENTITY, Vector3(x * 0.24, x * 0.037 + y * 0.045, 0)), Vector3.ONE * 0.058, 4, 6, Color("cdc6b4"))
		"key":
			kit.bar(Vector3(-0.1, 0, 0), Vector3(0.26, 0, 0), 0.02, 0.02, 5, Color("7e6d60"))
			for x: float in [0.17, 0.24]:
				kit.box(Transform3D(Basis.IDENTITY, Vector3(x, -0.05, 0)), Vector3(0.035, 0.09, 0.02), Color("7e6d60"))
			for i in 7:
				var a := TAU * i / 7.0
				var b := TAU * (i + 1) / 7.0
				kit.bar(Vector3(-0.19 + cos(a) * 0.085, sin(a) * 0.085, 0), Vector3(-0.19 + cos(b) * 0.085, sin(b) * 0.085, 0), 0.02, 0.02, 4, Color("7e6d60"))
		"horse": # a toy, carved with a knife, one leg short
			var wood := Color("a1886a")
			kit.box(Transform3D.IDENTITY, Vector3(0.36, 0.15, 0.11), wood, 0.03, 11)
			kit.box(Transform3D(Basis(Vector3.BACK, -0.6), Vector3(0.2, 0.14, 0)), Vector3(0.1, 0.25, 0.085), wood * 0.95, 0.02, 12)
			kit.box(Transform3D(Basis(Vector3.BACK, -0.25), Vector3(0.31, 0.22, 0)), Vector3(0.2, 0.09, 0.08), wood, 0.02, 13)
			for i in 3:
				kit.box(Transform3D(Basis(Vector3.BACK, 0.08 * (i - 1)), Vector3([-0.13, -0.1, 0.13][i], -0.16, [-0.035, 0.035, 0.0][i])), Vector3(0.05, 0.2, 0.045), wood * 0.9, 0.012, 14 + i)
			kit.bar(Vector3(-0.17, 0.04, 0), Vector3(-0.27, -0.1, 0), 0.022, 0.01, 4, Color("6b5a49"))
		"shell": # turned to stone long before there was a well
			for i in 20:
				var a := i * 0.52
				var r := 0.025 + i * 0.0098
				kit.ball(Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * r, sin(a) * r, 0)), Vector3(0.028 + i * 0.0021, 0.034 + i * 0.0028, 0.05), 3, 5, Color("9a968f") if i % 2 else Color("85827e"))
	return kit.mesh()


static func _dirt(s: GameState, cut: PackedInt32Array, x: float, y: float) -> bool:
	var tx := floori(x)
	var ty := Sim.SURFACE + floori(-y)
	if tx < 0 or tx >= Sim.W or ty < Sim.SURFACE or ty >= Sim.H:
		return false
	var z := cut[ty * Sim.W + tx]
	return z < s.depth and s.tile(Vector3i(tx, ty, z)) == Sim.Tile.DIRT


## cut: for each column the first layer that is still there, as in EarthMesh.
func show_state(s: GameState, cut: PackedInt32Array) -> void:
	# only what the last job dug up makes a show of it, not everything in a night that is opened again
	var new_ := 0
	for key in FINDS:
		if not _up[key] and s.tile(FINDS[key]) != Sim.Tile.DIRT:
			new_ += 1
	var fresh := _state == null or new_ > 1
	_state = s
	var at: Array[Transform3D] = []
	var tones := PackedColorArray()
	for i in PEBBLES:
		# most of them in two gravel beds, the rest anywhere
		var x := MeshKit.rnd(i, 61) * 40.0
		var lift := sin(x * 0.17) * 0.5 + sin(x * 0.6 + 1.7) * 0.12
		var y := -MeshKit.rnd(i, 62) * 14.5 - 0.4
		if i % 5 < 2:
			y = -1.75 + lift - (MeshKit.rnd(i, 63) - 0.5) * 0.4
		elif i % 5 == 2:
			y = -6.9 + lift - (MeshKit.rnd(i, 63) - 0.5) * 0.7
		var r := 0.028 + 0.075 * pow(MeshKit.rnd(i, 64), 2.6)
		var tx := clampi(floori(x), 0, Sim.W - 1)
		var ty := clampi(Sim.SURFACE + floori(-y), Sim.SURFACE, Sim.H - 1)
		var z := cut[ty * Sim.W + tx]
		if MeshKit.rnd(i, z, 65) < 0.35: # another cut shows other stones
			continue
		if not (_dirt(s, cut, x - 0.16, y) and _dirt(s, cut, x + 0.16, y) and _dirt(s, cut, x, y - 0.14) and _dirt(s, cut, x, y + 0.14)):
			continue
		at.append(Transform3D(Basis(Vector3.BACK, MeshKit.rnd(i, z) * TAU).scaled(Vector3.ONE * r), Vector3(x, y, -float(z))))
		tones.append([Color("8a8078"), Color("75706f"), Color("94867a"), Color("655c5e")][i % 4])
	_fill(_pebbles, at, tones)
	for k in _roots.size():
		at.clear()
		tones.clear()
		for i in ROOTS:
			if i % _roots.size() != k:
				continue
			var x := (i + 0.2 + MeshKit.rnd(i, 71) * 0.6) * 40.0 / ROOTS
			var size := 0.75 + 0.75 * MeshKit.rnd(i, 72)
			var z := cut[Sim.SURFACE * Sim.W + clampi(floori(x), 0, Sim.W - 1)]
			for b in s.bushes: # the ones under a bush are thick and long
				if absf(b.x + 0.5 - x) < 0.9:
					size = maxf(size, 1.75 - 0.35 * absi(b.y - z))
			var deep := (3 + k) * 0.2 * size + 0.14
			if not (_dirt(s, cut, x - 0.25, -0.3) and _dirt(s, cut, x + 0.25, -0.3) and _dirt(s, cut, x, -minf(deep, 1.9))):
				continue
			at.append(Transform3D(Basis(Vector3.UP, PI if i % 3 == 0 else 0.0).scaled(Vector3(size, size, 1.0)), Vector3(x, -0.13, -float(z) + 0.012)))
			tones.append(Color.WHITE * (0.8 + 0.3 * MeshKit.rnd(i, 73)))
		_fill(_roots[k], at, tones)
	var any := false
	for key in FINDS:
		var p := FINDS[key]
		var out := s.tile(p) != Sim.Tile.DIRT
		var m := _things[key]
		if out:
			any = true
			if not _up[key]:
				_since[key] = 2.0 if fresh else 0.0
				if not fresh:
					found.emit(key)
		else:
			# half in the earth, and only in the face that is being worked on
			m.visible = cut[p.y * Sim.W + p.x] == p.z
			m.position = MeshKit.at(p) + Vector3((MeshKit.rnd(p.x, p.z) - 0.5) * 0.3, (MeshKit.rnd(p.y, p.z) - 0.5) * 0.3, 0.485)
			m.rotation = Vector3(0, 0.25, (MeshKit.rnd(p.x, p.y) - 0.5) * 2.2)
			m.scale = Vector3(1, 1, 0.8)
			(m.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.72, 0.67, 0.65))
		_up[key] = out
	_shelf.visible = any


static func _fill(to: MultiMeshInstance3D, at: Array[Transform3D], tones: PackedColorArray) -> void:
	to.multimesh.instance_count = at.size()
	for i in at.size():
		to.multimesh.set_instance_transform(i, at[i])
		to.multimesh.set_instance_color(i, tones[i])


func _process(dt: float) -> void:
	for key in _since:
		if not _up[key]:
			continue
		var t := _since[key]
		if t > 3.0:
			continue
		_since[key] = t + dt
		_carry(key, t + dt)


## Out of the hole towards the eye, a turn in the air, and then onto the stone beside the well.
func _carry(key: String, t: float) -> void:
	var m := _things[key]
	var from := MeshKit.at(FINDS[key]) + Vector3(0, 0, 0.5)
	var n := FINDS.keys().find(key)
	var to := SHELF + Vector3(-1.12 + (n % 7) * 0.37, 0.2, 0.12 - 0.22 * floorf(n / 7.0))
	var mat := m.material_override as ShaderMaterial
	m.visible = true
	if t < 1.1:
		var k := t / 1.1
		m.position = from + Vector3(0.35 * k, 2.6 * k - 2.3 * k * k, 1.5 * smoothstep(0.0, 0.5, k))
		m.rotation = Vector3(0, TAU * smoothstep(0.0, 1.0, k), 0.2)
		m.scale = Vector3.ONE * (1.0 + 0.7 * sin(PI * minf(1.0, k * 1.1))) * smoothstep(1.1, 0.92, k)
		mat.set_shader_parameter("tint", Color(1.15, 1.15, 1.15))
	else:
		var k := clampf((t - 1.1) / 0.5, 0.0, 1.0)
		m.position = to + Vector3(0, 0.8 * (1.0 - k * k), 0)
		m.rotation = Vector3(-0.35, (MeshKit.rnd(n, 3) - 0.5) * 0.8, 0)
		m.scale = Vector3.ONE * 0.78 * smoothstep(0.0, 0.3, k)
		mat.set_shader_parameter("tint", Color.WHITE)
