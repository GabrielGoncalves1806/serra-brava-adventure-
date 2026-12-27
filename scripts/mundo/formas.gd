extends RefCounted
class_name Formas
# Os blocos que não enchem a célula. O número deles começa em DE: a face do vizinho aparece, e quem anda e mira usa as caixas daqui.

const DE := 64
const TELHA := 64
const VIDRO := 65
const JANELA := 66  # até 69: mais o lado de Telhas.LADOS pra onde fica a rua, onde vão as folhas de madeira
const PILAR := 70   # de madeira
const COLUNA := 71  # de pedra
const VIGA := 72    # ao longo do x; 73, do z
const ARCO := 74    # de tijolo de pedra; 75, de barro
const PARAPEITO := 76  # de gelo; dois, um em cima do outro
const CORDA := 77      # o piso da ponte de corda, na metade de baixo da célula; 78, na de cima. Quem desenha é a PonteDeCorda, e ninguém quebra
const COGUMELO := 79   # o corpo dos cogumelos do bosque de outono: célula cheia. Quem desenha é o CogumeloGigante e o CogumeloMola, e ninguém quebra
const CORTE := 80  # daqui pra cima, meio bloco e escada: ver Cortes

static var _vistos: Dictionary = {}  # a volta, em texto -> Molde
static var _trava := Mutex.new()

# De que ele é feito: quem diz a dureza, a lasca, o som e a cor no mapa.
static func material(id: int) -> int:
	if id < DE:
		return id
	if id >= CORTE:
		return Cortes.material(id)
	return {COLUNA: Mundo.Bloco.TIJOLO, ARCO: Mundo.Bloco.TIJOLO, ARCO + 1: Mundo.Bloco.BARRO, PARAPEITO: Mundo.Bloco.NEVE, COGUMELO: Mundo.Bloco.TERRA}.get(id, Mundo.Bloco.TABUA)

# Que parte da casa ele é, pra jornada: "parede", "telha", "escada", "janela" ou "".
static func parte(id: int) -> String:
	if id in [Mundo.Bloco.TABUA, Mundo.Bloco.LISA, Mundo.Bloco.TRONCO, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO, Mundo.Bloco.AZULEJO]:
		return "parede"
	if id >= CORTE:
		return "escada" if Cortes.jeito(id) >= Cortes.ESCADA else ""
	return {TELHA: "telha", VIDRO: "janela", JANELA: "janela"}.get(id, "")

# O número sem o jeito em que foi posto: é o que está em Acoes.SOLTOS.
static func base(id: int) -> int:
	if id < CORTE:
		return JANELA if id >= JANELA and id < PILAR else (VIGA if id == VIGA + 1 else id)
	return id - Cortes.jeito(id) + (0 if Cortes.jeito(id) < Cortes.ESCADA else Cortes.ESCADA)

# Em que jeito o bloco `de` entra no mundo, pela face mirada e por onde o raio bate nela.
static func escolher(de: int, alvo: Dictionary, raio: Dictionary) -> int:
	if de in [TELHA, JANELA, VIGA]:  # estas ainda olham em volta: ver Acoes.destino
		return Cortes.lado(raio["dir"])
	if de < CORTE:
		return de
	var caixa: AABB = alvo.get("caixa", AABB(Vector3(alvo["bloco"]), Vector3.ONE))
	var ponto: Variant = caixa.intersects_ray(raio["origem"], raio["dir"])
	return Cortes.escolher(de, alvo["normal"], (ponto as Vector3).y - alvo["bloco"].y if ponto != null else 0.0, raio["dir"])

# Só existe porque alguém pôs?
static func de_obra(id: int) -> bool:
	return id >= Mundo.Bloco.TABUA and id not in [Mundo.Bloco.CARVAO, Mundo.Bloco.GELO, Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA, Mundo.Bloco.AREIA, Mundo.Bloco.TERRA_VERMELHA]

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

# A mesma vizinhança dá sempre a mesma forma: a conta se faz uma vez só. O pedaço pode estar sendo montado em outra linha.
static func molde(v: PackedByteArray) -> Molde:
	var chave := v.hex_encode()
	_trava.lock()
	var m: Molde = _vistos.get(chave)
	_trava.unlock()
	if m == null:
		m = _quem(v[13]).molde(v)
		_trava.lock()
		_vistos[chave] = m
		_trava.unlock()
	return m

# Quem sabe a forma deste número.
static func _quem(id: int) -> GDScript:
	if id >= CORTE:
		return Cortes
	if id == TELHA:
		return Telhas
	if id < PILAR:
		return Vidraca
	if id == PARAPEITO:
		return Parapeito
	if id == CORDA or id == CORDA + 1:
		return PonteDeCorda
	if id == COGUMELO:
		return CogumeloMola
	return Esteios if id < ARCO else Arcos

# A partir do canto da célula.
static func caixas(mundo: Mundo, p: Vector3i) -> Array[AABB]:
	return _quem(mundo.bloco(p)).caixas(volta_no_mundo(mundo, p))
