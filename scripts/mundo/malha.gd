extends RefCounted
class_name Malha
# Junta faces de caixas numa malha só, com cor por vértice. Serve pro chão e pros modelos.

static var _material: StandardMaterial3D

var _vertices := PackedVector3Array()
var _normais := PackedVector3Array()
var _cores := PackedColorArray()
var _indices := PackedInt32Array()

static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
	return _material

func face(canto: Vector3, tamanho: Vector3, f: Dictionary, cor: Color, giro := Basis.IDENTITY, centro := Vector3.ZERO) -> void:
	var base := _vertices.size()
	for v: Vector3 in f["verts"]:
		_vertices.push_back(giro * (canto + v * tamanho) + centro)
		_normais.push_back(giro * (f["normal"] as Vector3))
		_cores.push_back(cor)
	for i: int in [0, 1, 2, 0, 2, 3]:
		_indices.push_back(base + i)

func fechar() -> ArrayMesh:
	if _vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normais
	arrays[Mesh.ARRAY_COLOR] = _cores
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh

# Cada parte: [largura, altura, fundo, x, y, z, cor, giro_y opcional], x/y/z no centro da caixa.
static func voxels(partes: Array) -> ArrayMesh:
	var malha := Malha.new()
	for p: Array in partes:
		var tam := Vector3(p[0], p[1], p[2])
		var giro := Basis(Vector3.UP, p[7] if p.size() > 7 else 0.0)
		for f: Dictionary in MalhaChunk.FACES:
			malha.face(-tam / 2.0, tam, f, Color(p[6] as String), giro, Vector3(p[3], p[4], p[5]))
	return malha.fechar()
