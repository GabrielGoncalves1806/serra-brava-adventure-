extends RefCounted
class_name Carpintaria
# O desenho das peças da casa: viga escura aparente, tábua clara no meio, pedra embaixo. O telhado é do Telhado.
# A origem é o pilar da quina; a parede corre no +x e o lado de fora é -z. Um módulo tem 4 m.

const VIGA := ["#5b3c25", "#4f331f", "#63432a"]
const TABUA := ["#c9a06a", "#bf9460", "#d2ab76", "#b98d58"]
const CHAO := ["#a8794a", "#9c6f43", "#b18552", "#a37546"]
const PEDRA := ["#8f949b", "#7f848c", "#9da2a8", "#878c94", "#747a83"]
const FOLHA := ["#54785a", "#4a6c50"]
const FERRO := "#3a3f45"
const M := 4.0
const ALTA := 2.9       # até onde vai a tábua da parede, por baixo da viga
const FORA := 0.46      # a pedra passa da parede

static var _prontos: Dictionary = {}

# Escolhe sempre a mesma cor pro mesmo número.
static func _um(cores: Array, n: int) -> Color:
	return Color(cores[posmod(hash(n), cores.size())])

# Faz uma vez só cada desenho.
static func guardado(chave: String, fazer: Callable) -> Molde:
	if not _prontos.has(chave):
		_prontos[chave] = fazer.call()
	return _prontos[chave]

static func pilar() -> Molde:
	if not _prontos.has("pilar"):
		var m := Molde.new()
		m.caixa(Vector3(0, 1.5, 0), Vector3(0.44, 3.0, 0.44), Color(VIGA[0]))
		m.caixa(Vector3(0, 0.14, 0), Vector3(0.56, 0.28, 0.56), Color(VIGA[1]))
		m.caixa(Vector3(0, 2.84, 0), Vector3(0.56, 0.24, 0.56), Color(VIGA[1]))
		_prontos["pilar"] = m
	return _prontos["pilar"]

# tipo: parede, parede_porta ou parede_janela. fora: tem lado de fora (escora e veneziana)?
static func parede(tipo: String, fora: bool) -> Molde:
	var chave := "%s %s" % [tipo, fora]
	if not _prontos.has(chave):
		var m := Molde.new()
		var vao := {"parede_porta": Rect2(1.42, 0, 1.16, 2.1), "parede_janela": Rect2(1.3, 1.0, 1.4, 1.15)}.get(tipo, Rect2(0, 0, 0, 0)) as Rect2
		for k in 8:
			var x0 := k * 0.5
			var x1 := x0 + 0.5
			var medida := Vector3(0.5, ALTA, 0.15 if k % 2 == 0 else 0.19)
			var cor := _um(TABUA, k + 40)
			var de := maxf(x0, vao.position.x)  # o pedaço dela que fica no vão
			var ate := minf(x1, vao.end.x)
			if ate <= de:
				m.caixa(Vector3(x0 + 0.25, ALTA / 2, 0), medida, cor)
				continue
			for lado: Vector2 in [Vector2(x0, de), Vector2(ate, x1)]:
				if lado.y > lado.x:
					m.caixa(Vector3((lado.x + lado.y) / 2, ALTA / 2, 0), Vector3(lado.y - lado.x, ALTA, medida.z), cor)
			if vao.position.y > 0:
				m.caixa(Vector3((de + ate) / 2, vao.position.y / 2, 0), Vector3(ate - de, vao.position.y, medida.z), cor)
			m.caixa(Vector3((de + ate) / 2, (vao.end.y + ALTA) / 2, 0), Vector3(ate - de, ALTA - vao.end.y, medida.z), cor)
		m.caixa(Vector3(2, 2.86, 0), Vector3(4, 0.28, 0.34), Color(VIGA[0]))
		if tipo == "parede_porta":
			for x: float in [0.72, 3.28]:
				m.caixa(Vector3(x, 0.12, 0), Vector3(1.44, 0.24, 0.32), Color(VIGA[2]))
				m.viga(Vector3(0.2 if x < 2 else 3.8, 1.3, -0.1), Vector3(1.15 if x < 2 else 2.85, 2.72, -0.1), 0.16, 0.2, Color(VIGA[2]))
		else:
			m.caixa(Vector3(2, 0.12, 0), Vector3(4, 0.24, 0.32), Color(VIGA[2]))
		if vao.size.x > 0:
			_moldura(m, vao)
		if tipo == "parede":
			for lado: float in [-0.1, 0.1]:
				m.viga(Vector3(0.2, 0.25, lado), Vector3(1.85, 2.72, lado), 0.14, 0.22, Color(VIGA[2]))
				m.viga(Vector3(3.8, 0.25, lado), Vector3(2.15, 2.72, lado), 0.14, 0.22, Color(VIGA[2]))
		elif tipo == "parede_janela":
			for lado: float in [-0.1, 0.1]:
				m.caixa(Vector3(2, 0.62, lado), Vector3(0.2, 0.76, 0.12), Color(VIGA[2]))
			m.caixa(Vector3(2, 0.96, -0.14), Vector3(1.7, 0.1, 0.4), Color(VIGA[1]))
			m.caixa(Vector3(2, 1.57, 0), Vector3(0.07, 1.15, 0.07), Color(VIGA[1]))
			m.caixa(Vector3(2, 1.6, 0), Vector3(1.4, 0.07, 0.07), Color(VIGA[1]))
			if fora:
				for x: float in [0.93, 3.07]:
					_veneziana(m, Vector3(x, 1.575, -0.17))
		_prontos[chave] = m
	return _prontos[chave]

static func _moldura(m: Molde, vao: Rect2) -> void:
	var cor := Color(VIGA[1])
	for x: float in [vao.position.x - 0.03, vao.end.x + 0.03]:
		m.caixa(Vector3(x, vao.get_center().y, 0), Vector3(0.16, vao.size.y, 0.36), cor)
	m.caixa(Vector3(vao.get_center().x, vao.end.y + 0.09, 0), Vector3(vao.size.x + 0.36, 0.2, 0.38), cor)

static func _veneziana(m: Molde, meio: Vector3) -> void:
	m.caixa(meio, Vector3(0.62, 1.15, 0.06), Color(FOLHA[0]))
	for y: float in [-0.4, 0.4]:
		m.caixa(meio + Vector3(0, y, -0.04), Vector3(0.62, 0.1, 0.05), Color(FOLHA[1]))

# A folha da porta, com a dobradiça na origem.
static func folha() -> Molde:
	if not _prontos.has("folha"):
		var m := Molde.new()
		for k in 4:
			m.caixa(Vector3(0.125 + k * 0.25, 1.03, 0), Vector3(0.25, 2.04, 0.09 if k % 2 == 0 else 0.07), _um(CHAO, k))
		for y: float in [0.45, 1.6]:
			m.caixa(Vector3(0.45, y, 0), Vector3(0.88, 0.12, 0.13), Color(FERRO))
		for z: float in [-0.09, 0.09]:
			m.caixa(Vector3(0.86, 1.02, z), Vector3(0.08, 0.18, 0.08), Color(FERRO))
		_prontos["folha"] = m
	return _prontos["folha"]

# O caixilho do vão da porta de bloco, no meio da parede.
static func molde_do_batente() -> Molde:
	return guardado("batente", func() -> Molde:
		var m := Molde.new()
		for x: float in [-0.475, 0.475]:
			m.caixa(Vector3(x, 1.0, 0), Vector3(0.05, 2.0, 0.24), Color(VIGA[1]))
		m.caixa(Vector3(0, 1.975, 0), Vector3(0.9, 0.05, 0.24), Color(VIGA[1]))
		return m)

static func batente() -> ArrayMesh:
	if not _prontos.has("malha do batente"):
		_prontos["malha do batente"] = molde_do_batente().malha()
	return _prontos["malha do batente"]

static func malha_da_folha() -> ArrayMesh:
	if not _prontos.has("malha da folha"):
		_prontos["malha da folha"] = folha().malha()
	return _prontos["malha da folha"]

# abertos: os lados sem vizinha, em LADOS. fundos: quantos blocos descer em cada uma das 5 células de cada lado aberto.
static func fundacao(abertos: Array, fundos: Dictionary) -> Molde:
	var m := Molde.new()
	_assoalho(m, abertos, 0.3, 1.0)
	for d: Vector3i in abertos:
		var giro := _pro_lado(d)
		for k in 5:
			var desce: int = fundos[d][k] + 1
			var larga := 1.0 if k in [1, 2, 3] else 0.5 + FORA
			var x := k - 2.0 if k in [1, 2, 3] else signf(k - 2) * (1.5 + larga / 2.0)
			for y in desce:
				for meia in 2:  # duas pedras por bloco de altura, desencontradas
					var sorte := hash(Vector3i(k * 7 + y * 31, meia, d.x * 3 + d.z))
					var cresce := (posmod(sorte, 5) - 2) * 0.012
					var topo := 0.96 - y - meia * 0.48
					m.caixa(giro * Vector3(x, topo - 0.24, 2.0 + FORA - 0.1 + cresce) + Vector3(2, 0, 2), Vector3(larga, 0.47, 0.24), _um(PEDRA, sorte), giro)
	return m

# Tábuas do chão de um módulo. Do lado sem vizinha, passam `sobra` da parede. escada: o giro dela, que abre o buraco; -1 = inteiro.
static func _assoalho(m: Molde, abertos: Array, sobra: float, topo: float, escada := -1) -> void:
	var de := Vector2.ZERO
	var ate := Vector2.ONE * M
	for d: Vector3i in abertos:
		var e := 0 if d.x != 0 else 1
		if d.x + d.z < 0:
			de[e] -= sobra
		else:
			ate[e] += sobra
	for k in 8:
		var x0 := maxf(de.x, k * 0.5) if k > 0 else de.x
		var x1 := (k + 1) * 0.5 if k < 7 else ate.x
		for trecho: Vector2 in _inteiros(x0, x1, de.y, ate.y, escada):
			m.caixa(Vector3((x0 + x1) / 2, topo - 0.05 - (0.012 if k % 2 == 1 else 0.0), (trecho.x + trecho.y) / 2), Vector3(x1 - x0, 0.1, trecho.y - trecho.x), _um(CHAO, k))

# O que sobra da tábua fora do buraco da escada.
static func _inteiros(x0: float, x1: float, z0: float, z1: float, escada: int) -> Array[Vector2]:
	var inteira: Array[Vector2] = [Vector2(z0, z1)]
	if escada < 0:
		return inteira
	var a := Peca.virar(Vector3i(1, 0, 1), escada)
	var b := Peca.virar(Vector3i(1, 0, 3), escada)
	var buraco := Rect2(mini(a.x, b.x) - 0.5, mini(a.z, b.z) - 0.5, absi(a.x - b.x) + 1, absi(a.z - b.z) + 1)
	if (x0 + x1) / 2 < buraco.position.x or (x0 + x1) / 2 > buraco.end.x:
		return inteira
	inteira = [Vector2(z0, buraco.position.y), Vector2(buraco.end.y, z1)]
	return inteira

# Degraus de tábua grossa, dois por bloco de altura, entre duas pernas.
static func _escada(m: Molde, dir: int) -> void:
	var giro := Transform3D(Basis(Vector3.UP, dir * PI / 2), Vector3.ZERO)
	var no_lugar := Transform3D(Basis(), Vector3(2, -3, 2)) * giro * Transform3D(Basis(), Vector3(-2, 0, -2))
	var e := Molde.new()
	for k in 6:
		e.caixa(Vector3(1, (k + 1) * 0.5 - 0.06, 0.75 + k * 0.5), Vector3(0.92, 0.12, 0.56), _um(CHAO, k + 9))
		e.caixa(Vector3(1, (k + 1) * 0.5 - 0.3, 0.53 + k * 0.5), Vector3(0.8, 0.38, 0.05), Color(TABUA[3]).darkened(0.25))
	for x: float in [0.55, 1.45]:
		e.viga(Vector3(x, 0.12, 0.5), Vector3(x, 3.1, 3.48), 0.1, 0.34, Color(VIGA[0]))
	m.somar(e, no_lugar)

# O piso de cima: tábua por cima, barrote por baixo com a ponta pra fora. com_parede: os lados em que tem parede embaixo.
static func piso(abertos: Array, com_parede: Array, escada := -1) -> Molde:
	var m := Molde.new()
	_assoalho(m, abertos, 0.34, 1.0, escada)
	for k in 4:
		var z0 := -0.5 if Vector3i.FORWARD in abertos else 0.0
		var z1 := M + 0.5 if Vector3i.BACK in abertos else M
		for trecho: Vector2 in _inteiros(k + 0.42, k + 0.58, z0, z1, escada):
			m.caixa(Vector3(k + 0.5, 0.76, (trecho.x + trecho.y) / 2), Vector3(0.2, 0.28, trecho.y - trecho.x), Color(VIGA[k % 3]))
	if escada >= 0:
		_escada(m, escada)
	for d: Vector3i in Construcao.LADOS:
		var giro := _pro_lado(d)
		if not (d in abertos or d in [Vector3i.LEFT, Vector3i.FORWARD]):
			continue  # a divisa é de um só
		var meio := giro * Vector3(0, 0, 2) + Vector3(2, 0, 2)
		if d in com_parede:  # frechal em cima da parede, e tábua clara até o assoalho
			m.caixa(meio + Vector3(0, 0.14, 0), Vector3(M + 0.44, 0.28, 0.36), Color(VIGA[0]), giro)
			m.caixa(meio + Vector3(0, 0.58, 0), Vector3(M + 0.3, 0.62, 0.3), _um(TABUA, 3), giro)
		else:
			m.caixa(meio + Vector3(0, 0.74, 0), Vector3(M + 0.44, 0.34, 0.3), Color(VIGA[0]), giro)
		if d in abertos:
			m.caixa(giro * Vector3(0, 0.9, 2.36) + Vector3(2, 0, 2), Vector3(M + 0.8, 0.2, 0.12), Color(VIGA[1]), giro)
	return m

# Leva o +z pro lado d.
static func _pro_lado(d: Vector3i) -> Basis:
	return Basis(Vector3.UP, atan2(d.x, d.z))

# O que se desenha aqui, e não na Bigorna.
static func desenha(id: StringName) -> bool:
	return id in [&"mesa_pedreiro", &"tijolo_pedra"] or Peca.e_peca(id) or Amostra.tem(id)

# Tampo de pedra em cima de cavalete, com uma pedra meio talhada, a marreta e a talhadeira.
static func _mesa() -> Molde:
	var m := Molde.new()
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.26, 0.26]:
			m.viga(Vector3(x * 1.12, 0, z * 1.15), Vector3(x, 0.62, z), 0.12, 0.12, Color(VIGA[0]))
		m.caixa(Vector3(x * 1.05, 0.24, 0), Vector3(0.09, 0.1, 0.56), Color(VIGA[2]))
	m.caixa(Vector3(0, 0.27, 0), Vector3(0.8, 0.05, 0.42), Color(TABUA[1]))
	m.caixa(Vector3(-0.16, 0.36, 0.02), Vector3(0.34, 0.13, 0.24), Color(PEDRA[4]))
	m.caixa(Vector3(0.2, 0.33, 0.04), Vector3(0.24, 0.08, 0.26), Color(CHAO[2]))
	m.caixa(Vector3(0, 0.64, 0), Vector3(0.92, 0.07, 0.72), Color(TABUA[3]))
	m.caixa(Vector3(0, 0.71, 0), Vector3(0.98, 0.09, 0.78), Color(PEDRA[2]))
	m.caixa(Vector3(-0.2, 0.84, -0.12), Vector3(0.4, 0.18, 0.3), Color(PEDRA[0]))
	m.caixa(Vector3(-0.28, 0.97, -0.12), Vector3(0.22, 0.1, 0.28), Color(PEDRA[1]))
	var deitada := Basis(Vector3.UP, 0.5)
	m.caixa(Vector3(0.24, 0.785, 0.14), Vector3(0.42, 0.05, 0.05), Color(CHAO[0]), deitada)
	m.caixa(Vector3(0.24, 0.82, 0.14) + deitada * Vector3(0.18, 0, 0), Vector3(0.13, 0.13, 0.22), Color("#59616a"), deitada)
	m.caixa(Vector3(-0.1, 0.775, 0.24), Vector3(0.26, 0.04, 0.05), Color(FERRO), Basis(Vector3.UP, -0.3))
	return m

# O tijolo de pedra na mão e no ícone: duas fiadas desencontradas.
static func _tijolo() -> Molde:
	var m := Molde.new()
	m.caixa(Vector3(0, 0.5, 0), Vector3(0.94, 0.98, 0.94), Color(PEDRA[4]).darkened(0.25))
	for k in 2:
		var y := 0.25 + k * 0.5
		for x: float in [-0.25, 0.25]:
			var tam := Vector3(0.48, 0.47, 1.0) if k == 0 else Vector3(1.0, 0.47, 0.48)
			m.caixa(Vector3(x, y, 0) if k == 0 else Vector3(0, y, x), tam, _um(PEDRA, k * 2 + int(x > 0) + 5))
	return m

# A peça sozinha, com a origem no meio do pé: na mão, no chão, no ícone e na sombra verde.
static func solta(id: StringName) -> ArrayMesh:
	var chave := "solta " + id
	if not _prontos.has(chave):
		if not Peca.e_peca(id):
			_prontos[chave] = (_mesa() if id == &"mesa_pedreiro" else (Amostra.molde(id) if Amostra.tem(id) else _tijolo())).malha()
			return _prontos[chave]
		var m := Molde.new()
		var meio := Transform3D(Basis(), Vector3(-2, 0, 0 if Peca.forma(id) == "parede" else -2))
		if id == &"telhado":
			m.somar(Telhado.desenho(Telhado.aguas({Vector2i.ZERO: 0}), Vector2i.ZERO), meio)
		elif id == &"fundacao":
			var raso := {}
			for d in Construcao.LADOS:
				raso[d] = [0, 0, 0, 0, 0]
			m.somar(fundacao(Construcao.LADOS, raso), meio)
		elif Peca.forma(id) == "modulo":
			m.somar(piso(Construcao.LADOS, [], 0 if id == &"piso_escada" else -1), meio)
		else:
			m.somar(parede(String(id), true), meio)
			for x: float in [-2, 2]:
				m.somar(pilar(), Transform3D(Basis(), Vector3(x, 0, 0)))
			if id == &"parede_porta":
				m.somar(folha(), Transform3D(Basis(), Vector3(-0.5, 0, 0)))
		_prontos[chave] = m.malha()
	return _prontos[chave]
