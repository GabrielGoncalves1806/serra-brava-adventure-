extends Node
class_name MalhaChunk

const CHUNK := 16
const ALTURA := 64

const FACES := [
	{"offset": Vector3i(0, 1, 0), "normal": Vector3(0, 1, 0), "verts": [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)]},
	{"offset": Vector3i(0, -1, 0), "normal": Vector3(0, -1, 0), "verts": [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0)]},
	{"offset": Vector3i(1, 0, 0), "normal": Vector3(1, 0, 0), "verts": [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0)]},
	{"offset": Vector3i(-1, 0, 0), "normal": Vector3(-1, 0, 0), "verts": [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1)]},
	{"offset": Vector3i(0, 0, 1), "normal": Vector3(0, 0, 1), "verts": [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)]},
	{"offset": Vector3i(0, 0, -1), "normal": Vector3(0, 0, -1), "verts": [Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0)]},
]

static func _cor_bloco(id: int, normal: Vector3) -> Color:
	if id == Mundo.Bloco.GRAMA or id == Mundo.Bloco.TERRA:
		if normal.y > 0:
			return Color(0.4, 0.8, 0.2)  # topo: grama
		return Color(0.5, 0.35, 0.2)  # lateral: terra
	if id == Mundo.Bloco.PEDRA:
		return Color(0.6, 0.6, 0.6)
	if id == Mundo.Bloco.AGUA:
		return Color(0.2, 0.4, 0.8)
	return Color(0.7, 0.7, 0.3)  # minerios / outros

static func construir(mundo, c: Vector3i) -> ArrayMesh:
	var x0 := c.x * CHUNK
	var z0 := c.z * CHUNK

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for x in range(CHUNK):
		for y in range(ALTURA):
			for z in range(CHUNK):
				var p: Vector3i = Vector3i(x0 + x, y, z0 + z)
				if not mundo.solido(p):
					continue
				var id: int = mundo.bloco(p)
				for f in FACES:
					var viz: Vector3i = p + f["offset"]
					if mundo.solido(viz):
						continue
					var base: int = vertices.size()
					for v in f["verts"]:
						vertices.push_back(Vector3(p.x + v.x, p.y + v.y, p.z + v.z))
						normals.push_back(f["normal"])
						colors.push_back(_cor_bloco(id, f["normal"]))
					indices.push_back(base)
					indices.push_back(base + 1)
					indices.push_back(base + 2)
					indices.push_back(base)
					indices.push_back(base + 2)
					indices.push_back(base + 3)

	if vertices.is_empty():
		return null

	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(ArrayMesh.ARRAY_MAX)
	arrays[ArrayMesh.ARRAY_VERTEX] = vertices
	arrays[ArrayMesh.ARRAY_NORMAL] = normals
	arrays[ArrayMesh.ARRAY_COLOR] = colors
	arrays[ArrayMesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(ArrayMesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
