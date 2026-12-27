extends RefCounted
class_name Vigamento
# A borda que nasce sozinha no bloco de construção: fina, e só no contorno. Um bloco sozinho é uma caixa emoldurada; vários juntos viram um painel só.
# A regra é uma: onde o grupo acaba, encosta em outra coisa ou muda de material, corre uma tira na beirada da face. Na quina de uma parede alta a tira
# engrossa e vira o pilar da casa; na de pedra, uma pedra comprida e uma curta, em cada fiada. Só desenho.

const VIGA := ["#6b4a2e", "#67472c", "#6f4d31"]
const DE_PEDRA := ["#a9aeb4", "#9fa4ab", "#b3b8bd"]
const DE_CAL := ["#cfc4ae", "#c3b8a2", "#d8ceb9"]
const PELE := 14  # a camada lisa do desenho do chão
const FINA := 1.0 / 16.0  # m na face: um quadradinho do desenho
const SAI := 0.022        # e pra frente dela
const CHANFRO := 0.02     # a tira desce até a face numa rampa, que pega outra luz
const PILAR_SAI := 0.055
const ALTA := 3           # blocos em pé: daí pra cima é parede de casa, e a quina ganha pilar
# pilar = a largura dele em cada fiada; canto = o reforço no canto da moldura, só no bloco sozinho e na ponta da fila
const JEITOS := {
	Mundo.Bloco.TABUA: {"cores": VIGA, "pilar": [0.23, 0.23], "canto": 0.13},
	Mundo.Bloco.BARRO: {"cores": DE_CAL, "pilar": [0.24, 0.4]},
	Mundo.Bloco.TIJOLO: {"cores": DE_PEDRA, "pilar": [0.26, 0.44]},
}
const SOLTO := 2          # no lugar da fiada: o bloco sozinho, com o canto reforçado
const _LADO_DA_TELHA := {1: 0, -1: 1, MalhaChunk.LADO: 2, -MalhaChunk.LADO: 3}  # o número do lado em Telhas.LADOS
enum { DIREITA = 1, ESQUERDA = 2, CIMA = 4, BAIXO = 8, CANTO = 16 }  # CANTO e os três depois dele: em cima à direita, em cima à esquerda, embaixo à direita, embaixo à esquerda

static var _moldes: Dictionary = {}
static var _trava := Mutex.new()  # o pedaço pode estar sendo montado em outra linha
static var _lados := _virar()  # por face: [pra direita, quanto o índice da janela anda pra lá, pra cima, quanto anda pra lá]

static func tem(id: int) -> bool:
	return JEITOS.has(id)

static func _virar() -> Array:
	var lista := []
	for k in 6:
		var n: Vector3 = MalhaChunk.FACES[k]["normal"]
		var d := Vector3i(Vector3.UP.cross(n)) if n.y == 0.0 else Vector3i.RIGHT
		var c := Vector3i.UP if n.y == 0.0 else Vector3i.BACK
		lista.append([Vector3(d), _anda(d), Vector3(c), _anda(c)])
	return lista

static func _anda(d: Vector3i) -> int:
	return d.x + d.z * MalhaChunk.LADO + d.y * MalhaChunk.CAMADA

static func _em(blocos: PackedByteArray, i: int) -> int:
	return blocos[i] if i >= 0 and i < blocos.size() else Mundo.Bloco.AR

# O grupo continua pra lá? Mesmo material, e com a frente aberta. Na empena a parede segue até o telhado.
static func _segue(blocos: PackedByteArray, i: int, pra: int, frente: int, id: int) -> bool:
	if MalhaChunk._tapa(_em(blocos, i + pra + frente)):
		return false
	var la := _em(blocos, i + pra)
	if la == id:
		return true
	if absi(frente) == MalhaChunk.CAMADA:
		return false
	if la in [Formas.ARCO, Formas.ARCO + 1]:  # o arco é parede
		return Formas.material(la) == id
	return la == Formas.TELHA and _em(blocos, i + pra - MalhaChunk.CAMADA) == id and Telhas.empena(Formas.volta(blocos, i + pra), _LADO_DA_TELHA[frente])

# As tiras da face k do bloco p, que está no índice i da janela.
static func por(malha: Malha, blocos: PackedByteArray, i: int, p: Vector3i, k: int, id: int) -> void:
	var frente: int = MalhaChunk.VIZINHO[k]
	var na_frente := _em(blocos, i + frente)
	if na_frente == Formas.TELHA or na_frente >= Formas.CORTE:  # encoberta pelo telhado, ou pela escada encostada
		return
	var x: int = _lados[k][1]
	var y: int = _lados[k][3]
	var ar := Mundo.Bloco.AR
	# o meio da parede ou do piso, que é quase tudo: liso em volta e aberto na frente. Sai antes de fazer conta
	var longe := i > MalhaChunk.CAMADA * 2 and i < blocos.size() - MalhaChunk.CAMADA * 2  # do alto e do fundo do mapa: dá pra ler direto
	if longe and blocos[i + x] == id and blocos[i - x] == id and blocos[i + y] == id and blocos[i - y] == id \
			and blocos[i + x + y] == id and blocos[i + x - y] == id and blocos[i - x + y] == id and blocos[i - x - y] == id and (k < 2 or blocos[i - frente] == ar):
		var f := i + frente
		if blocos[f + x] == ar and blocos[f - x] == ar and blocos[f + y] == ar and blocos[f - y] == ar and blocos[f + x + y] == ar and blocos[f + x - y] == ar and blocos[f - x + y] == ar and blocos[f - x - y] == ar:
			return
	var pra := [x, -x, y, -y]
	var falta := 0
	var aberto := 0  # de que lados não tem nada: a tira dá a volta na quina
	for n in 4:
		var la: int = i + pra[n]
		if longe and blocos[la] == id and blocos[la + frente] == ar:  # o caso de quase sempre, sem chamar ninguém
			continue
		if not _segue(blocos, i, pra[n], frente, id):
			falta |= 1 << n
			if not MalhaChunk._tapa(_em(blocos, i + pra[n])):
				aberto |= 1 << n
	for n in 4 if falta & 15 != 15 else 0:  # os dois lados seguem, e o canto entre eles não
		if falta & ((1 << (n & 1)) | (CIMA << (n >> 1))) != 0:
			continue
		var la: int = i + pra[n & 1] + pra[2 + (n >> 1)]
		if longe and blocos[la] == id and blocos[la + frente] == ar:
			continue
		if not _segue(blocos, i + pra[n & 1], pra[2 + (n >> 1)], frente, id):
			falta |= CANTO << n
	var pilar := 0
	if k > 1:
		if falta & (CIMA | BAIXO) == 0 and _andar(blocos, i, frente, x):
			falta = falta & 15 | CIMA | BAIXO
		for s: int in [DIREITA, ESQUERDA]:
			if aberto & s and _quina(blocos, i, frente, x if s == DIREITA else -x, id):
				pilar |= s
	if falta != 0:
		var fiada := posmod(p.y, 2) if pilar else 0
		# só ali faltam três lados ou os quatro
		if pilar == 0 and falta & 15 in [7, 11, 13, 14, 15] and JEITOS[id].has("canto") and _iguais(blocos, i, id) < 2:
			fiada = SOLTO
		malha.somar(_molde(id, k, falta, aberto, pilar, fiada, posmod(p.x + p.z, 3)), Transform3D(Basis(), Vector3(p)))

# Quantos do mesmo encostam nele: nenhum no bloco sozinho, um na ponta da fila.
static func _iguais(blocos: PackedByteArray, i: int, id: int) -> int:
	var n := 0
	for pra: int in MalhaChunk.VIZINHO:
		n += int(_em(blocos, i + pra) == id)
	return n

# O lado `pra` desta face é a quina da casa? Olha a coluna, e não só este bloco: a janela e a porta do lado deixam a quina com os dois lados abertos.
# Tem que estar aberta ali por ALTA blocos em pé, e em algum deles só esse lado acaba e a outra parede vem de trás. Na ponta de um muro solto acabam os dois.
# Vê dois pra cima e dois pra baixo: a sombra de colocar não enxerga mais longe que isso.
static func _quina(blocos: PackedByteArray, i: int, frente: int, pra: int, id: int) -> bool:
	var em_pe := 0
	var vem_de_tras := false
	for sobe: int in [1, -1]:
		for n in range(0 if sobe == 1 else 1, ALTA):
			var c := i + sobe * n * MalhaChunk.CAMADA
			if _em(blocos, c) != id or MalhaChunk._tapa(_em(blocos, c + pra)):
				break
			em_pe += 1
			vem_de_tras = vem_de_tras or MalhaChunk._tapa(_em(blocos, c - pra)) and MalhaChunk._tapa(_em(blocos, c - frente)) and not MalhaChunk._tapa(_em(blocos, c + frente))
	return em_pe >= ALTA and vem_de_tras

# Atrás desta parede tem piso? Aí passa uma viga embaixo e outra em cima dele. Na quina, atrás fica a outra parede, e o piso está do lado dela.
static func _andar(blocos: PackedByteArray, i: int, frente: int, dir: int) -> bool:
	return MalhaChunk._tapa(_em(blocos, i - frente)) and (_piso(blocos, i - frente + dir) or _piso(blocos, i - frente - dir))

static func _piso(blocos: PackedByteArray, i: int) -> bool:
	return MalhaChunk._tapa(_em(blocos, i)) and not (MalhaChunk._tapa(_em(blocos, i + MalhaChunk.CAMADA)) and MalhaChunk._tapa(_em(blocos, i - MalhaChunk.CAMADA)))

# A moldura inteira da face, de uma vez. A chave é um número só: são centenas por pedaço.
static func _molde(id: int, k: int, falta: int, aberto: int, pilar: int, fiada: int, sorte: int) -> Molde:
	var chave := (((((id * 8 + k) * 256 + falta) * 16 + aberto) * 4 + pilar) * 3 + fiada) * 3 + sorte
	_trava.lock()
	var m: Molde = _moldes.get(chave)
	if m == null:
		m = _fazer(id, k, falta, aberto, pilar, fiada, sorte)
		_moldes[chave] = m
	_trava.unlock()
	return m

static func _cor(c: String, claro := 1.0) -> Color:
	var cor := Color(c)
	return Color(cor.r * claro, cor.g * claro, cor.b * claro, PELE / 255.0)

# O ponto da face k: x pra direita e y pra cima, de 0 a 1; z pra frente dela.
static func _no(k: int, x: float, y: float, z: float) -> Vector3:
	return Vector3.ONE * 0.5 + _lados[k][0] * (x - 0.5) + _lados[k][2] * (y - 0.5) + MalhaChunk.FACES[k]["normal"] * (0.5 + z)

# Quatro pontos [x, y, z] da face, virados pra `pra`.
static func _quadro(m: Molde, k: int, q: Array, pra: Vector3, cor: Color) -> void:
	var v := q.map(func(c: Array) -> Vector3: return _no(k, c[0], c[1], c[2]))
	if (v[2] - v[0]).cross(v[1] - v[0]).dot(pra) < 0.0:
		v.reverse()
	m.quadro(v[0], v[1], v[2], v[3], cor)

static func _fazer(id: int, k: int, falta: int, aberto: int, pilar: int, fiada: int, sorte: int) -> Molde:
	var j: Dictionary = JEITOS[id]
	var m := Molde.new()
	var frente: Vector3 = MalhaChunk.FACES[k]["normal"]
	var cor := _cor(j["cores"][sorte])
	var rampa := _cor(j["cores"][sorte], 0.84)
	var fim := func(b: int, borda: float, pra: float) -> float: return borda + pra * SAI if aberto & b else borda  # dá a volta na quina
	var x1: float = fim.call(DIREITA, 1.0, 1.0)
	var x0: float = fim.call(ESQUERDA, 0.0, -1.0)
	var y1: float = fim.call(CIMA, 1.0, 1.0)
	var y0: float = fim.call(BAIXO, 0.0, -1.0)
	# até onde vai a parte de dentro, e onde a rampa encosta na face
	var de := Vector2(FINA if falta & ESQUERDA else 0.0, FINA if falta & BAIXO else 0.0)
	var ate := Vector2(1.0 - FINA if falta & DIREITA else 1.0, 1.0 - FINA if falta & CIMA else 1.0)
	var pe_de := de + Vector2(CHANFRO if falta & ESQUERDA else 0.0, CHANFRO if falta & BAIXO else 0.0)
	var pe_ate := ate - Vector2(CHANFRO if falta & DIREITA else 0.0, CHANFRO if falta & CIMA else 0.0)
	for b: int in [CIMA, BAIXO]:
		if falta & b:
			var fora := y1 if b == CIMA else y0
			var dentro := ate.y if b == CIMA else de.y
			var pe := pe_ate.y if b == CIMA else pe_de.y
			_quadro(m, k, [[x0, fora, SAI], [x1, fora, SAI], [x1, dentro, SAI], [x0, dentro, SAI]], frente, cor)
			if k != 1:  # por baixo ninguém vê
				_quadro(m, k, [[de.x, dentro, SAI], [ate.x, dentro, SAI], [pe_ate.x, pe, 0.0], [pe_de.x, pe, 0.0]], frente, rampa)
	for b: int in [DIREITA, ESQUERDA]:
		if falta & b and not pilar & b:
			var fora := x1 if b == DIREITA else x0
			var dentro := ate.x if b == DIREITA else de.x
			var pe := pe_ate.x if b == DIREITA else pe_de.x
			_quadro(m, k, [[dentro, ate.y, SAI], [fora, ate.y, SAI], [fora, de.y, SAI], [dentro, de.y, SAI]], frente, cor)
			if k != 1:
				_quadro(m, k, [[dentro, ate.y, SAI], [dentro, de.y, SAI], [pe, pe_de.y, 0.0], [pe, pe_ate.y, 0.0]], frente, rampa)
	for n in 4:
		if falta & (CANTO << n):
			var x := 1.0 - (n & 1)
			var y := 1.0 - (n >> 1)
			_quadro(m, k, [[x, y, SAI], [absf(x - FINA), y, SAI], [absf(x - FINA), absf(y - FINA), SAI], [x, absf(y - FINA), SAI]], frente, cor)
		if fiada == SOLTO and falta & (1 << (n & 1)) and falta & (CIMA << (n >> 1)):
			var x := ate.x if n & 1 == 0 else de.x
			var y := ate.y if n >> 1 == 0 else de.y
			var pra: Vector2 = Vector2(-1.0 if n & 1 == 0 else 1.0, -1.0 if n >> 1 == 0 else 1.0) * j["canto"]
			var v := [_no(k, x, y, SAI), _no(k, x + pra.x, y, SAI), _no(k, x, y + pra.y, SAI)]
			if (v[2] - v[0]).cross(v[1] - v[0]).dot(frente) < 0.0:
				v.reverse()
			m.triangulo(v[0], v[1], v[2], cor)
	for b: int in [DIREITA, ESQUERDA]:
		if pilar & b:
			_pilar(m, k, 1.0 if b == DIREITA else 0.0, j["pilar"][fiada], aberto, j["pilar"][0] != j["pilar"][1], cor, rampa)
	return m

# O da quina: na beirada x da face, com o lado de dentro, e a tampa onde a parede acaba ou a fiada muda de largura.
static func _pilar(m: Molde, k: int, x: float, larga: float, aberto: int, em_fiadas: bool, cor: Color, rampa: Color) -> void:
	var pra := 1.0 if x > 0.5 else -1.0
	var fora := x + pra * PILAR_SAI
	var dentro := x - pra * larga
	_quadro(m, k, [[dentro, 1.0, PILAR_SAI], [fora, 1.0, PILAR_SAI], [fora, 0.0, PILAR_SAI], [dentro, 0.0, PILAR_SAI]], MalhaChunk.FACES[k]["normal"], cor)
	_quadro(m, k, [[dentro, 1.0, PILAR_SAI], [dentro, 0.0, PILAR_SAI], [dentro, 0.0, 0.0], [dentro, 1.0, 0.0]], _lados[k][0] * -pra, rampa)
	for y: float in [1.0, 0.0]:
		if em_fiadas or aberto & (CIMA if y > 0.5 else BAIXO):
			_quadro(m, k, [[dentro, y, 0.0], [fora, y, 0.0], [fora, y, PILAR_SAI], [dentro, y, PILAR_SAI]], Vector3.UP * (y - 0.5), cor)
