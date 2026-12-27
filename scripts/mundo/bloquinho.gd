extends RefCounted
class_name Bloquinho
# O bloco na mão, no chão, no ícone e na mochila: o mesmo desenho que ele tem no mundo (assets/chao_leve.png).
# O bloco do chão (terra, barro, pedra, areia, terra vermelha) e o azulejo são um cubo, com o quadradinho mais bonito do desenho em cada face; o de construir é o do mundo, com a borda dele.

const DE := {&"terra": Mundo.Bloco.TERRA, &"barro": Mundo.Bloco.LAMA, &"pedra": Mundo.Bloco.PEDRA, &"areia": Mundo.Bloco.AREIA, &"terra_vermelha": Mundo.Bloco.TERRA_VERMELHA, &"azulejo": Mundo.Bloco.AZULEJO}
const SO_DE_AMOSTRA := [&"telha", &"vidro", &"janela"]  # sozinhos no mundo não dizem o que são: a Amostra desenha outra coisa
# De cada bloco: a camada do desenho em cima, embaixo e do lado (da QUEIMADA em diante, o número do bloco: o shader desconta um), e de que quadradinhos dela (de 0 a 7) saem as seis faces, na ordem de MalhaChunk.FACES.
const FACES := {
	Mundo.Bloco.TERRA: {"camadas": [0, 1, 2], "onde": [Vector2(3, 2), Vector2(1, 1), Vector2(0, 5), Vector2(3, 5), Vector2(2, 4), Vector2(5, 5)]},
	Mundo.Bloco.LAMA: {"camadas": [6, 6, 6], "onde": [Vector2(3, 5), Vector2(4, 6), Vector2(3, 6), Vector2(1, 5), Vector2(2, 5), Vector2(1, 6)]},
	Mundo.Bloco.PEDRA: {"camadas": [3, 3, 3], "onde": [Vector2(2, 1), Vector2(0, 1), Vector2(1, 2), Vector2(2, 7), Vector2(7, 2), Vector2(6, 1)]},
	Mundo.Bloco.AREIA: {"camadas": [21, 21, 21], "onde": [Vector2(2, 3), Vector2(5, 1), Vector2(4, 4), Vector2(1, 6), Vector2(6, 2), Vector2(3, 1)]},
	Mundo.Bloco.TERRA_VERMELHA: {"camadas": [22, 22, 22], "onde": [Vector2(1, 2), Vector2(5, 5), Vector2(3, 4), Vector2(6, 1), Vector2(2, 6), Vector2(4, 0)]},
	Mundo.Bloco.AZULEJO: {"camadas": [23, 23, 23], "onde": [Vector2(1, 1), Vector2(2, 1), Vector2(3, 2), Vector2(4, 1), Vector2(5, 3), Vector2(6, 2)]},
}
# No mundo quem pinta a terra vermelha é a altura; no cubo vão quatro das camadas dela, em dezesseis avos, de baixo pra cima.
const FAIXAS := [[0, 4, Canion.VINHO], [4, 9, Canion.TERRACOTA], [9, 11, Canion.CREME], [11, 16, Canion.LARANJA]]
const LADO := 8.0  # quadradinhos em cada lado de uma camada

static var _material: ShaderMaterial
static var _prontos: Dictionary = {}

static func tem(id: StringName) -> bool:
	return Acoes.SOLTOS.has(id) and id not in SO_DE_AMOSTRA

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
	if not DE.has(id):
		_prontos[id] = _de_obra(Acoes.SOLTOS[id])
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
		var tiras: Array = [[0, 16, MalhaChunk._cor_bloco(bloco, normal)]]
		if bloco == Mundo.Bloco.TERRA_VERMELHA:
			tiras = FAIXAS if normal.y == 0 else [[0, 16, Canion.EM_CIMA if normal.y > 0 else Canion.VINHO]]
		for tira: Array in tiras:
			var cor: Color = tira[2]
			cor.a8 = FACES[bloco]["camadas"][mini(k, 2)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				indices.push_back(pontos.size() + i)
			for v: Vector3 in f["verts"]:
				if normal.y == 0:
					v.y = lerpf(tira[0], tira[1], v.y) / 16.0
				pontos.push_back(v - Vector3(0.5, 0, 0.5))
				normais.push_back(normal)
				cores.push_back(cor)
				var na_face := Vector2(v.x, v.z) if normal.y != 0 else Vector2(v.z if normal.x != 0 else v.x, v.y)
				folha.push_back((FACES[bloco]["onde"][k] + na_face) / LADO)
	_prontos[id] = _fechar(pontos, normais, cores, folha, indices)
	return _prontos[id]

# O bloco sozinho no mundo, com o desenho preso nele: o lugar na folha sai do ponto, pelo eixo da face, como no chao.gdshader.
static func _de_obra(bloco: int) -> ArrayMesh:
	var malha := MalhaChunk.no_meio(MalhaChunk.vazia(), Vector3i.ZERO, bloco)
	var folha := PackedVector2Array()
	for n in malha._vertices.size():
		var v := malha._vertices[n]
		var eixo := malha._normais[n].abs()
		folha.push_back((Vector2(v.x, v.z) if eixo.y > maxf(eixo.x, eixo.z) else (Vector2(v.z, v.y) if eixo.x > eixo.z else Vector2(v.x, v.y))) / LADO)
		malha._vertices[n] = v - Vector3(0.5, 0, 0.5)
	return _fechar(malha._vertices, malha._normais, malha._cores, folha, malha._indices)

static func _fechar(pontos: PackedVector3Array, normais: PackedVector3Array, cores: PackedColorArray, folha: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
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
	return m
