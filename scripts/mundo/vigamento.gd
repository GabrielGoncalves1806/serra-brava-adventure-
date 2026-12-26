extends RefCounted
class_name Vigamento
# A madeira e a pedra que nascem sozinhas na parede de bloco: pilar na quina e no encontro, viga no alto e no pé, moldura no vão.
# A regra é uma só: onde a parede acaba, encosta em outra coisa ou muda de material, corre uma peça na beirada da face. Só desenho.

const VIGA := ["#5b3c25", "#57391f", "#5f3f28"]
const DE_PEDRA := ["#a9aeb4", "#9fa4ab", "#b3b8bd"]
const DE_CAL := ["#cfc4ae", "#c3b8a2", "#d8ceb9"]
const PELE := 14  # a camada lisa do desenho do chão
# larga = m na face; fora = m pra frente dela; pe e alto = a de baixo e a de cima; cunhal = pedra comprida e curta, uma em cada fiada
const JEITOS := {
	Mundo.Bloco.TABUA: {"cores": VIGA, "larga": 0.26, "fora": 0.07, "pe": 0.2, "alto": 0.24},
	Mundo.Bloco.BARRO: {"cores": DE_CAL, "larga": 0.24, "fora": 0.05, "pe": 0.24, "alto": 0.18, "cunhal": 0.42},
	Mundo.Bloco.TIJOLO: {"cores": DE_PEDRA, "larga": 0.3, "fora": 0.05, "pe": 0.26, "alto": 0.18, "cunhal": 0.46},
}
const PASSA := 0.06  # quanto a verga e o peitoril passam da moldura
const _LADO_DA_TELHA := {1: 0, -1: 1, MalhaChunk.LADO: 2, -MalhaChunk.LADO: 3}  # o número do lado em Telhas.LADOS
enum { SEGUE, ACABA, SOBRA }  # como a ponta de uma peça termina: emenda na do lado, para ali, ou passa por cima da do vão

static var _moldes: Dictionary = {}
static var _trava := Mutex.new()  # o pedaço pode estar sendo montado em outra linha
static var _lados := _virar()  # por face: [pra direita, quanto o índice da janela anda pra lá]

static func tem(id: int) -> bool:
	return JEITOS.has(id)

static func _virar() -> Array:
	var lista := []
	for k in 6:
		var n: Vector3 = MalhaChunk.FACES[k]["normal"]
		var d := Vector3i(Vector3.UP.cross(n)) if n.y == 0.0 else Vector3i.RIGHT
		lista.append([Vector3(d), d.x + d.z * MalhaChunk.LADO + d.y * MalhaChunk.CAMADA])
	return lista

static func _em(blocos: PackedByteArray, i: int) -> int:
	return blocos[i] if i >= 0 and i < blocos.size() else Mundo.Bloco.AR

# A parede continua pra lá? Mesmo material, e com a frente aberta. Na empena ela segue até o telhado.
static func _segue(blocos: PackedByteArray, i: int, pra: int, frente: int, id: int) -> bool:
	if MalhaChunk._tapa(_em(blocos, i + pra + frente)):
		return false
	var la := _em(blocos, i + pra)
	if la in [Formas.ARCO, Formas.ARCO + 1]:  # o arco é parede
		return Formas.material(la) == id
	return la == id or la == Formas.TELHA and _em(blocos, i + pra - MalhaChunk.CAMADA) == id and Telhas.empena(Formas.volta(blocos, i + pra), _LADO_DA_TELHA[frente])

# As peças da face k (de lado) do bloco p, que está no índice i da janela.
static func por(malha: Malha, blocos: PackedByteArray, i: int, p: Vector3i, k: int, id: int) -> void:
	var frente: int = MalhaChunk.VIZINHO[k]
	var na_frente := _em(blocos, i + frente)
	if na_frente == Formas.TELHA or na_frente >= Formas.CORTE:  # encoberta pelo telhado, ou pela escada encostada
		return
	var dir: int = _lados[k][1]
	var cima := MalhaChunk.CAMADA
	# o meio da parede, que é quase tudo: liso em volta, aberto na frente e atrás. Sai antes de fazer conta
	if i > cima * 2 and i < blocos.size() - cima * 2 and blocos[i + cima] == id and blocos[i - cima] == id and blocos[i + dir] == id and blocos[i - dir] == id \
			and blocos[i - frente] == Mundo.Bloco.AR and blocos[i + frente + cima] == Mundo.Bloco.AR and blocos[i + frente - cima] == Mundo.Bloco.AR \
			and blocos[i + frente + dir] == Mundo.Bloco.AR and blocos[i + frente - dir] == Mundo.Bloco.AR:
		return
	var sobe := _segue(blocos, i, cima, frente, id)
	var desce := _segue(blocos, i, -cima, frente, id)
	var andar := _andar(blocos, i, frente, dir)
	var onde := Transform3D(Basis(), Vector3(p))
	for e: int in [1, -1]:
		if (sobe if e == 1 else desce) and not andar:
			continue
		var pontas := 0
		for lado: int in [1, -1]:
			var ponta := ACABA
			if _segue(blocos, i, dir * lado, frente, id):
				var dele := i + dir * lado
				ponta = SOBRA if _segue(blocos, dele, cima * e, frente, id) and not _andar(blocos, dele, frente, dir) else SEGUE
			pontas = pontas * 3 + ponta
		malha.somar(_molde(id, k, e, pontas, posmod(p.x + p.z, 3)), onde)
	for lado: int in [1, -1]:
		if _segue(blocos, i, dir * lado, frente, id):
			continue
		var quina := not MalhaChunk._tapa(_em(blocos, i + dir * lado))
		malha.somar(_molde(id, k, lado * 2, (2 if quina else 0) + (0 if sobe else 4) + (0 if desce else 8) + posmod(p.y, 2), posmod(p.x + p.z, 3)), onde)

# Atrás desta parede tem piso? Aí passa uma viga embaixo e outra em cima dele. Na quina, atrás fica a outra parede, e o piso está do lado dela.
static func _andar(blocos: PackedByteArray, i: int, frente: int, dir: int) -> bool:
	return MalhaChunk._tapa(_em(blocos, i - frente)) and (_piso(blocos, i - frente + dir) or _piso(blocos, i - frente - dir))

static func _piso(blocos: PackedByteArray, i: int) -> bool:
	return MalhaChunk._tapa(_em(blocos, i)) and not (MalhaChunk._tapa(_em(blocos, i + MalhaChunk.CAMADA)) and MalhaChunk._tapa(_em(blocos, i - MalhaChunk.CAMADA)))

# peca = 1 a viga do alto, -1 a do pé, 2 o pilar da direita, -2 o da esquerda. A chave é um número só: são centenas por pedaço.
static func _molde(id: int, k: int, peca: int, jeito: int, sorte: int) -> Molde:
	var chave := (((id * 8 + k) * 5 + peca + 2) * 16 + jeito) * 3 + sorte
	_trava.lock()
	var m: Molde = _moldes.get(chave)
	if m == null:
		var qual := [id, k, peca, jeito, sorte]
		m = _deitada(qual) if absi(peca) == 1 else _em_pe(qual)
		_moldes[chave] = m
	_trava.unlock()
	return m

static func _cor(j: Dictionary, n: int) -> Color:
	return Color(Color(j["cores"][n]), PELE / 255.0)

# Do bloco com o canto em zero. de e ate andam pra direita da face; y0 e y1, pra cima; fora, pra frente. faces: "a" a ponta da esquerda, "b" a da direita, "c" em cima, "d" embaixo
static func _peca(m: Molde, k: int, de: float, ate: float, y0: float, y1: float, fora: float, cor: Color, faces: String) -> void:
	var n: Vector3 = MalhaChunk.FACES[k]["normal"]
	var d: Vector3 = _lados[k][0]
	var meio := Vector3.ONE * 0.5
	meio.y = 0.0
	var no := func(x: float, y: float, z: float) -> Vector3: return meio + d * (x - 0.5) + Vector3.UP * y + n * (0.5 + z)
	m.quadro(no.call(de, y1, fora), no.call(ate, y1, fora), no.call(ate, y0, fora), no.call(de, y0, fora), cor)
	if faces.contains("a"):
		m.quadro(no.call(de, y1, 0), no.call(de, y1, fora), no.call(de, y0, fora), no.call(de, y0, 0), cor)
	if faces.contains("b"):
		m.quadro(no.call(ate, y1, fora), no.call(ate, y1, 0), no.call(ate, y0, 0), no.call(ate, y0, fora), cor)
	if faces.contains("c"):
		m.quadro(no.call(de, y1, 0), no.call(ate, y1, 0), no.call(ate, y1, fora), no.call(de, y1, fora), cor)
	if faces.contains("d"):
		m.quadro(no.call(de, y0, fora), no.call(ate, y0, fora), no.call(ate, y0, 0), no.call(de, y0, 0), cor)

static func _deitada(qual: Array) -> Molde:
	var j: Dictionary = JEITOS[qual[0]]
	var m := Molde.new()
	var passa: float = j["larga"] + PASSA
	var direita: int = qual[3] / 3
	var esquerda: int = qual[3] % 3
	var de := -passa if esquerda == SOBRA else 0.0
	var ate := 1.0 + passa if direita == SOBRA else 1.0
	var alto: float = j["alto"] if qual[2] == 1 else j["pe"]
	var y := 1.0 - alto if qual[2] == 1 else 0.0
	_peca(m, qual[1], de, ate, y, y + alto, j["fora"], _cor(j, qual[4]), "cd" + ("" if esquerda == SEGUE else "a") + ("" if direita == SEGUE else "b"))
	return m

static func _em_pe(qual: Array) -> Molde:
	var j: Dictionary = JEITOS[qual[0]]
	var m := Molde.new()
	var fora: float = j["fora"] + 0.012  # na frente da deitada
	var larga: float = j["larga"] if qual[3] % 2 == 0 or not j.has("cunhal") else j["cunhal"]
	var passa := fora if qual[3] & 2 else 0.0  # dá a volta na quina
	var faces := ("c" if qual[3] & 4 or j.has("cunhal") else "") + ("d" if qual[3] & 8 or j.has("cunhal") else "")
	if qual[2] > 0:
		_peca(m, qual[1], 1.0 - larga, 1.0 + passa, 0.0, 1.0, fora, _cor(j, qual[4]), "a" + faces)
	else:
		_peca(m, qual[1], -passa, larga, 0.0, 1.0, fora, _cor(j, qual[4]), "b" + faces)
	return m
