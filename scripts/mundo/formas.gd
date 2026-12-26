extends RefCounted
class_name Formas
# Os blocos que não enchem a célula. O número deles começa em DE: a face do vizinho aparece, e quem anda e mira usa as caixas daqui.

const DE := 64
const TELHA := 64

# De que ele é feito: quem diz a dureza, a lasca, o som e a cor no mapa.
static func material(id: int) -> int:
	if id < DE:
		return id
	return Mundo.Bloco.TABUA

# Só existe porque alguém pôs?
static func de_obra(id: int) -> bool:
	return id >= Mundo.Bloco.TABUA and id != Mundo.Bloco.CARVAO

# A camada do desenho do chão em cada face de um bloco que a pessoa põe.
static func pele(id: int, de_lado: bool) -> int:
	if id == Mundo.Bloco.TABUA:
		return 17 if de_lado else id
	return Mundo.Bloco.TABUA if id == Mundo.Bloco.LISA else id

# Os 27 em volta do bloco no índice i da janela, na ordem x + z * 3 + y * 9.
static func volta(blocos: PackedByteArray, i: int) -> PackedByteArray:
	var v := PackedByteArray()
	for y in [-1, 0, 1]:
		var n: int = i + y * MalhaChunk.CAMADA - 1
		if n < MalhaChunk.LADO or n + MalhaChunk.LADO + 2 >= blocos.size():  # passou do alto ou do fundo do mapa
			v.append_array([0, 0, 0, 0, 0, 0, 0, 0, 0])
			continue
		for z in [-1, 0, 1]:
			v.append_array(blocos.slice(n + z * MalhaChunk.LADO, n + z * MalhaChunk.LADO + 3))
	return v

static func volta_no_mundo(mundo: Mundo, p: Vector3i) -> PackedByteArray:
	var v := PackedByteArray()
	for y in [-1, 0, 1]:
		if p.y + y < 0 or p.y + y >= Mundo.TAM.y:
			v.append_array([0, 0, 0, 0, 0, 0, 0, 0, 0])
			continue
		for z in [-1, 0, 1]:
			v.append_array(mundo.linha(p.x - 1, p.y + y, p.z + z, 3))
	return v

static func molde(v: PackedByteArray) -> Molde:
	return Telhas.molde(v)

# A partir do canto da célula.
static func caixas(mundo: Mundo, p: Vector3i) -> Array[AABB]:
	return Telhas.caixas(volta_no_mundo(mundo, p))
