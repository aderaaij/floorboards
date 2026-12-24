class_name Beyond
extends RefCounted
## The ground beside and under the block at the well. It has the same layers and soon goes dark, so that the picture has no
## edge when it is turned or when the window is wide.

const FAR := 160.0


static func mesh() -> ArrayMesh:
	var kit := MeshKit.new()
	var soil := Color(0, 0.5, 0)
	var turf := Color(0.75, 0.5, 0)
	var bottom := float(Sim.SURFACE - Sim.H)
	for side: Array in [[-FAR, 0.0], [float(Sim.W), Sim.W + FAR]]:
		kit.quad(Vector3(side[0], 0, 0), Vector3(side[1], 0, 0), Vector3(side[1], bottom, 0), Vector3(side[0], bottom, 0), Vector3.BACK, soil)
		kit.quad(Vector3(side[0], 0, 0), Vector3(side[1], 0, 0), Vector3(side[1], 0, -8), Vector3(side[0], 0, -8), Vector3.UP, turf)
	kit.quad(Vector3(-FAR, bottom, 0), Vector3(Sim.W + FAR, bottom, 0), Vector3(Sim.W + FAR, bottom - 80, 0), Vector3(-FAR, bottom - 80, 0), Vector3.BACK, soil)
	return kit.mesh()
