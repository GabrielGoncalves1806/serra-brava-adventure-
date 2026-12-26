extends RefCounted
class_name Formas
# Os blocos que não enchem a célula. O número deles começa em DE: a face do vizinho aparece, e quem anda e mira usa as caixas daqui.

const DE := 64
const TELHA := 64
const CORTE := 80  # daqui pra cima, meio bloco e escada: ver Cortes

# De que ele é feito: quem diz a dureza, a lasca, o som e a cor no mapa.
static func material(id: int) -> int:
	if id < DE:
		return id
	return Mundo.Bloco.TABUA if id < CORTE else Cortes.material(id)

# O número sem o jeito em que foi posto: é o que está em Acoes.SOLTOS.
static func base(id: int) -> int:
	if id < CORTE:
		return id
	return id - Cortes.jeito(id) + (0 if Cortes.jeito(id) < Cortes.ESCADA else Cortes.ESCADA)

# Em que jeito o bloco `de` entra no mundo, pela face mirada e por onde o raio bate nela.
static func escolher(de: int, alvo: Dictionary, raio: Dictionary) -> int:
	if de == TELHA:
		return Cortes.lado(raio["dir"])
	if de < CORTE:
		return de
	var caixa: AABB = alvo.get("caixa", AABB(Vector3(alvo["bloco"]), Vector3.ONE))
	var ponto: Variant = caixa.intersects_ray(raio["origem"], raio["dir"])
	return Cortes.escolher(de, alvo["normal"], (ponto as Vector3).y - alvo["bloco"].y if ponto != null else 0.0, raio["dir"])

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
	return Cortes.molde(v) if v[13] >= CORTE else Telhas.molde(v)

# A partir do canto da célula.
static func caixas(mundo: Mundo, p: Vector3i) -> Array[AABB]:
	if mundo.bloco(p) >= CORTE:
		return Cortes.caixas(mundo.bloco(p))
	return Telhas.caixas(volta_no_mundo(mundo, p))
