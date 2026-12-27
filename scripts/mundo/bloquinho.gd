extends RefCounted
class_name Bloquinho
# O bloco do chão na mão, no chão, no ícone e na mochila: um cubo com o mesmo desenho que ele tem no mundo (assets/chao_leve.png).

const DE := {&"terra": Mundo.Bloco.TERRA, &"barro": Mundo.Bloco.LAMA, &"pedra": Mundo.Bloco.PEDRA}
# De cada bloco: a camada do desenho em cima, embaixo e do lado, e de que quadradinhos dela (de 0 a 7) saem as seis faces, na ordem de MalhaChunk.FACES.
const FACES := {
	Mundo.Bloco.TERRA: {"camadas": [0, 1, 2], "onde": [Vector2(3, 2), Vector2(1, 1), Vector2(0, 5), Vector2(3, 5), Vector2(2, 4), Vector2(5, 5)]},
	Mundo.Bloco.LAMA: {"camadas": [6, 6, 6], "onde": [Vector2(3, 5), Vector2(4, 6), Vector2(3, 6), Vector2(1, 5), Vector2(2, 5), Vector2(1, 6)]},
	Mundo.Bloco.PEDRA: {"camadas": [3, 3, 3], "onde": [Vector2(2, 1), Vector2(0, 1), Vector2(1, 2), Vector2(2, 7), Vector2(7, 2), Vector2(6, 1)]},
}
const LADO := 8.0  # quadradinhos em cada lado de uma camada

static var _material: ShaderMaterial
static var _prontos: Dictionary = {}

static func tem(id: StringName) -> bool:
	return DE.has(id)

static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://scripts/mundo/bloquinho.gdshader")
		_material.set_shader_parameter("camadas", load(Pintura.DESENHO))
	return _material

# Um metro de lado, com a origem no meio do pé, como a Amostra.
static func malha(id: StringName) -> ArrayMesh:
	if _prontos.has(id):
		return _prontos[id]
	var bloco: int = DE[id]
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var folha := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in 6:
		var f: Dictionary = MalhaChunk.FACES[k]
		var normal: Vector3 = f["normal"]
		var cor := MalhaChunk._cor_bloco(bloco, normal)
		cor.a8 = FACES[bloco]["camadas"][mini(k, 2)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			indices.push_back(pontos.size() + i)
		for v: Vector3 in f["verts"]:
			pontos.push_back(v - Vector3(0.5, 0, 0.5))
			normais.push_back(normal)
			cores.push_back(cor)
			var na_face := Vector2(v.x, v.z) if normal.y != 0 else Vector2(v.z if normal.x != 0 else v.x, v.y)
			folha.push_back((FACES[bloco]["onde"][k] + na_face) / LADO)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pontos
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = folha
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, material())
	_prontos[id] = m
	return m
