extends RefCounted
class_name Amostra
# O bloco e o corte na mão, no chão, no ícone e na mochila. Ali não há o desenho do chão: as tábuas e os tijolos são de verdade.

const BARRO := ["#a5573f", "#96492f", "#b3654b", "#9d5038"]
const AREIA := ["#dfb983", "#ecca98", "#e4c08b", "#f2d7ab"]
const VERMELHA := ["#873c33", "#b5472f", "#cb6238", "#ecc594", "#e08a4f"]
const BRUTA := ["#9aa0a6", "#8d939a", "#a5aaaf"]

static func tem(id: StringName) -> bool:
	return id == &"porta" or Acoes.SOLTOS.has(id) and id not in [&"terra", &"barro", &"pedra", &"tijolo_pedra"]

static func molde(id: StringName) -> Molde:
	var m := Molde.new()
	var no_meio := Transform3D(Basis(), Vector3(-0.5, 0, -0.5))
	if id == &"porta":
		m.somar(Carpintaria.molde_do_batente())
		m.somar(Carpintaria.folha(), Transform3D(Basis.from_scale(Vector3(Porta.LARGA, 0.96, 1)), Vector3(-Porta.LARGA / 2.0, 0, 0)))
		return m
	var bloco: int = Acoes.SOLTOS[id]
	if bloco == Formas.TELHA:
		_telhinha(m)
	elif bloco == Mundo.Bloco.TABUA:
		_emoldurado(m, no_meio)
	elif bloco == Mundo.Bloco.TRONCO:
		_duas_toras(m, no_meio)
	elif bloco == Mundo.Bloco.AZULEJO:
		_azulejo(m)
	elif bloco in [Mundo.Bloco.AREIA, Mundo.Bloco.TERRA_VERMELHA]:
		_camadas(m, AREIA if bloco == Mundo.Bloco.AREIA else VERMELHA)
	elif bloco in [Formas.VIDRO, Formas.JANELA]:  # na mão ele é azulado: sem parede atrás, só o reflexo não diz que é vidro
		m.caixa(Vector3(0, 0.5, 0), Vector3(0.9, 0.9, 0.02), Color("#a9d3e6"))
		m.somar(Vidraca._fazer(bloco + 2 if bloco == Formas.JANELA else bloco, [0, 1], [true, true], [true, true], true, true, 0.0), no_meio)
		for y: float in [0.16, 0.84] if bloco == Formas.JANELA else []:
			for x: float in [-0.52, 0.52]:  # sem parede pra encostar, a folha se prende no caixilho
				m.caixa(Vector3(x, y, 0), Vector3(0.12, 0.05, 0.09), Color("#2b2f36"))
	elif bloco >= Formas.DE and bloco < Formas.CORTE:
		m.somar(Formas.molde(_sozinho(bloco)), no_meio)
	else:
		var inteiro: Array[AABB] = [AABB(Vector3.ZERO, Vector3.ONE)]
		var n := 0
		for q in Cortes.de_um(bloco) if bloco >= Formas.CORTE else inteiro:
			n += 1
			_fiadas(m, AABB(q.position - Vector3(0.5, 0, 0.5), q.size), Mundo.Bloco.TABUA if bloco == Mundo.Bloco.LISA else Formas.material(bloco), n)
	return m

static func _sozinho(bloco: int) -> PackedByteArray:
	var v := PackedByteArray()
	v.resize(27)
	v[13] = bloco
	return v

# A tábua que vira parede: clara, com a viga em volta.
static func _emoldurado(m: Molde, onde: Transform3D) -> void:
	m.caixa(Vector3(0, 0.5, 0), Vector3.ONE, MalhaChunk._cor_bloco(Mundo.Bloco.TABUA, Vector3.RIGHT))
	m.caixa(Vector3(0, 0.99, 0), Vector3(0.999, 0.03, 0.999), Color(Carpintaria.CHAO[2]))
	for k in range(2, 6):
		for e: int in [1, -1]:
			m.somar(Vigamento._deitada([Mundo.Bloco.TABUA, k, e, Vigamento.ACABA * 4, 0]), onde)
			m.somar(Vigamento._em_pe([Mundo.Bloco.TABUA, k, e * 2, 14, 0]), onde)

static func _duas_toras(m: Molde, onde: Transform3D) -> void:
	for k in range(2, 6):
		m.somar(Toras._cortada(k) if k < 4 else Toras._fazer(k, 0, 3, 0), onde)
	m.quadro(Vector3(-0.5, 1, -0.5), Vector3(0.5, 1, -0.5), Vector3(0.5, 1, 0.5), Vector3(-0.5, 1, 0.5), Color(Toras.CASCA[2]))

# O desenho do ladrilho em cada face: moldura clara, um quarto de roda em cada canto e o losango no meio.
static func _azulejo(m: Molde) -> void:
	m.caixa(Vector3(0, 0.5, 0), Vector3.ONE * 0.98, Color("#3fb0a2"))
	for giro: Basis in [Basis(), Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0)]:
		var peca := func(onde: Vector3, tamanho: Vector3, cor: String, torce := 0.0) -> void:
			m.caixa(Vector3(0, 0.5, 0) + giro * onde, tamanho, Color(cor), giro * Basis(Vector3.BACK, torce))
		for k: float in [-1.0, 1.0]:
			peca.call(Vector3(k * 0.47, 0, 0.485), Vector3(0.06, 1.0, 0.03), "#ecd9ac")
			peca.call(Vector3(0, k * 0.47, 0.485), Vector3(0.9, 0.06, 0.03), "#ecd9ac")
			for q: float in [-1.0, 1.0]:
				peca.call(Vector3(k * 0.35, q * 0.35, 0.487), Vector3(0.18, 0.18, 0.02), "#c4603a")
		peca.call(Vector3(0, 0, 0.487), Vector3(0.34, 0.34, 0.03), "#ecd9ac", PI / 4.0)
		peca.call(Vector3(0, 0, 0.495), Vector3(0.17, 0.17, 0.03), "#1f6f86", PI / 4.0)

# Um torrão em camadas deitadas, cada uma um tico mais pra dentro ou pra fora.
static func _camadas(m: Molde, cores: Array) -> void:
	var y := 0.0
	for k in cores.size():
		var alto: float = [0.26, 0.24, 0.17, 0.09, 0.24][k] if cores.size() == 5 else 0.25
		var folga: float = [0.0, 0.03, 0.01, 0.045, 0.015][k]
		m.caixa(Vector3(0, y + alto / 2.0, 0), Vector3(1.0 - folga, alto, 1.0 - folga), Color(cores[k]))
		y += alto

# Uma caixa cheia de tábuas deitadas, ou de fiadas de pedra desencontradas.
static func _fiadas(m: Molde, q: AABB, de: int, sorte: int) -> void:
	if de == Mundo.Bloco.PEDRA:
		m.caixa(q.get_center(), q.size, Color(BRUTA[sorte % 3]))
		return
	var alto := 0.25
	var cores: Array = {Mundo.Bloco.TABUA: Carpintaria.CHAO, Mundo.Bloco.TIJOLO: Carpintaria.PEDRA}.get(de, BARRO)
	var longo := 0 if q.size.x >= q.size.z else 2
	for f in roundi(q.size.y / alto):
		var y := q.position.y + (f + 0.5) * alto
		var folga := 0.012 if f % 2 == 1 else 0.0
		var partes := 1 if de == Mundo.Bloco.TABUA else 2
		for p in partes:
			var tam := q.size - Vector3(folga, 0, folga) * 2.0
			tam.y = alto - 0.015
			var c := q.get_center()
			c.y = y
			if partes == 2:
				var corte := 0.38 if f % 2 == 0 else 0.62
				var todo := tam[longo]
				tam[longo] = todo * (corte if p == 0 else 1.0 - corte) - 0.02
				c[longo] += (-todo / 2.0 + tam[longo] / 2.0) if p == 0 else (todo / 2.0 - tam[longo] / 2.0)
			m.caixa(c, tam, Color(cores[(f + p * 2 + sorte) % cores.size()]))

# Um pedaço de telhado: quatro fiadas sobre duas ripas.
static func _telhinha(m: Molde) -> void:
	for x: float in [-0.3, 0.3]:
		m.viga(Vector3(x, 0.05, 0.48), Vector3(x, 0.86, -0.44), 0.1, 0.12, Color(Carpintaria.VIGA[0]))
	var giro := Basis(Vector3.RIGHT, atan2(0.81, 0.92))
	for f in 4:
		for n in 3:
			var folga := 0.17 if f % 2 == 1 else 0.0
			var de := maxf(-0.5, -0.5 + n * 0.34 - folga)
			var ate := minf(0.5, -0.5 + (n + 1) * 0.34 - folga) if n < 2 else 0.5
			m.caixa(Vector3((de + ate) / 2.0, 0.17 + f * 0.21, 0.42 - f * 0.235), Vector3(ate - de - 0.015, 0.07, 0.36), Color(Telhado.TELHA[(f * 2 + n) % 5]), giro * Basis(Vector3.RIGHT, -0.12))
