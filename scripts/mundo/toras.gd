extends RefCounted
class_name Toras
# A parede de tronco: duas toras deitadas por bloco, redondas pra fora. Na quina elas se cruzam, uma fiada de cada parede, como em cabana de caçador;
# no vão e na ponta aparece o corte.

const CASCA := ["#7a5133", "#6d472c", "#83593a"]
const CERNE := ["#c99a62", "#bd8f59"]
const ANEL := "#a9773f"  # o do meio do corte, e o coração
const SAI := 0.13      # m que a tora arredonda pra fora
const PONTA := 0.24    # e que ela passa da quina
const LUZ := [0.8, 1.0, 1.16]  # embaixo, no meio e em cima

# As toras da face k (de lado) do bloco p, no lugar da face lisa.
static func por(malha: Malha, blocos: PackedByteArray, i: int, p: Vector3i, k: int) -> void:
	var dir: int = Vigamento._lados[k][1]
	var atras: int = -MalhaChunk.VIZINHO[k]
	var tora := func(onde: int) -> bool: return Vigamento._em(blocos, onde) == Mundo.Bloco.TRONCO
	var onde := Transform3D(Basis(), Vector3(p))
	var solta: bool = not (tora.call(i + 1) or tora.call(i - 1) or tora.call(i + MalhaChunk.LADO) or tora.call(i - MalhaChunk.LADO))
	if tora.call(i + atras) and not tora.call(i + dir) and not tora.call(i - dir) or solta and k < 4:  # a parede vem de trás, ou ela está sozinha: aqui se vê o corte
		malha.somar(Molde.pronto(["corte da tora", k], _cortada.bind(k)), onde)
		return
	var sobra := 0
	if tora.call(i + atras) and Vigamento._em(blocos, i + MalhaChunk.CAMADA) != Formas.TELHA:  # quina, e sem o beiral em cima
		for lado: int in [1, -1]:
			sobra = sobra * 2 + int(tora.call(i - dir * lado) and not MalhaChunk._tapa(Vigamento._em(blocos, i + dir * lado)))
	var fecha := 0  # onde a tora acaba em vão ou em ponta, a barriga dela se fecha com o corte
	for lado: int in [1, -1]:
		fecha = fecha * 2 + int(not MalhaChunk._tapa(Vigamento._em(blocos, i + dir * lado)))
	var sorte := posmod(p.x * 3 + p.y + p.z * 5, 3)
	malha.somar(Molde.pronto(["tora", k, sobra, fecha, sorte], _fazer.bind(k, sobra, fecha, sorte)), onde)

static func _no(k: int, x: float, y: float, z: float) -> Vector3:
	return Vector3(0.5, 0, 0.5) + Vigamento._lados[k][0] * (x - 0.5) + Vector3.UP * y + MalhaChunk.FACES[k]["normal"] * (0.5 + z)

static func _fazer(k: int, sobra: int, fecha: int, sorte: int) -> Molde:
	var m := Molde.new()
	var volta := [Vector2(0.0, 0.0), Vector2(0.13, SAI), Vector2(0.37, SAI), Vector2(0.5, 0.0)]
	for t in 2:
		var y := t * 0.5
		var minha := t == int(k < 4)  # as de um rumo passam na fiada de baixo; as do outro, na de cima
		var de := -PONTA if sobra & 1 and minha else 0.0
		var ate := 1.0 + PONTA if sobra & 2 and minha else 1.0
		var cor := Color(CASCA[(t + sorte) % 3])
		for f in 3:
			var a: Vector2 = volta[f]
			var b: Vector2 = volta[f + 1]
			m.quadro(_no(k, de, y + b.x, b.y), _no(k, ate, y + b.x, b.y), _no(k, ate, y + a.x, a.y), _no(k, de, y + a.x, a.y), _tinta(cor, LUZ[f]))
		for lado: int in [0, 1]:
			if sobra & (1 << lado) and minha:
				_toco(m, k, y, de if lado == 0 else ate, 0.0 if lado == 0 else 1.0, volta, cor)
			elif fecha & (1 << lado):
				var c := volta.map(func(q: Vector2) -> Vector3: return _no(k, float(lado), y + q.x, q.y))
				for q: int in [1, 2]:
					_tri(m, c[0], c[q], c[q + 1], Vigamento._lados[k][0] * (1.0 if lado == 1 else -1.0), _tinta(Color(CERNE[0]), 0.95))
	return m

# O pedaço que passa da quina: o corte claro na ponta, e a casca por trás, por cima e por baixo.
static func _toco(m: Molde, k: int, y: float, x: float, quina: float, volta: Array, cor: Color) -> void:
	var fundo := -0.34
	var borda := [Vector2(0.06, fundo)] + volta + [Vector2(0.44, fundo)]
	var fora := signf(x - quina)
	var pontos := borda.map(func(q: Vector2) -> Vector3: return _no(k, x, y + q.x, q.y))
	for q in range(1, pontos.size() - 1):
		_tri(m, pontos[0], pontos[q], pontos[q + 1], Vigamento._lados[k][0] * fora, _tinta(Color(CERNE[0]), 1.0))
	_aneis(m, Vigamento._lados[k][0] * fora, func(q: Vector2, z: float) -> Vector3: return _no(k, x + fora * z, y + 0.25 + q.x * 0.44, -0.105 + q.y * 0.44), Color(CERNE[0]))
	var n: Vector3 = MalhaChunk.FACES[k]["normal"]
	for lado: Array in [[Vector2(0.06, fundo), Vector2(0.44, fundo), -n], [Vector2(0.44, fundo), Vector2(0.5, 0.0), Vector3.UP], [Vector2(0.06, fundo), Vector2(0.0, 0.0), Vector3.DOWN]]:
		var a := _no(k, quina, y + lado[0].x, lado[0].y)
		var b := _no(k, quina, y + lado[1].x, lado[1].y)
		var c := _no(k, x, y + lado[1].x, lado[1].y)
		var d := _no(k, x, y + lado[0].x, lado[0].y)
		_tri(m, a, b, c, lado[2], _tinta(cor, 0.9))
		_tri(m, a, c, d, lado[2], _tinta(cor, 0.9))

# O anel da idade e o coração, no meio de um corte. onde.call(ponto de -0.5 a 0.5, quanto pra fora) -> Vector3
static func _aneis(m: Molde, pra: Vector3, onde: Callable, cerne: Color) -> void:
	for anel: Array in [[0.64, 0.005, Color(ANEL), 1.0, 6], [0.44, 0.01, cerne, 1.04, 6], [0.14, 0.015, Color(ANEL), 0.8, 4]]:
		var volta := []
		var lados: int = anel[4]
		for n in lados:
			var q := Vector2.from_angle(TAU * (n + 0.5) / lados) * 0.54
			volta.append(onde.call(q.clampf(-0.5, 0.5) * anel[0], anel[1]))
		for n in range(1, lados - 1):
			_tri(m, volta[0], volta[n], volta[n + 1], pra, _tinta(anel[2], anel[3]))

# As duas pontas serradas, uma em cima da outra.
static func _cortada(k: int) -> Molde:
	var m := Molde.new()
	m.quadro(_no(k, 0, 1, 0), _no(k, 1, 1, 0), _no(k, 1, 0, 0), _no(k, 0, 0, 0), _tinta(Color(CASCA[1]), 0.8))
	for t in 2:
		var y := t * 0.5
		var pontos := []
		for q: Vector2 in [Vector2(0.1, 0.04), Vector2(0.02, 0.16), Vector2(0.02, 0.34), Vector2(0.1, 0.46), Vector2(0.9, 0.46), Vector2(0.98, 0.34), Vector2(0.98, 0.16), Vector2(0.9, 0.04)]:
			pontos.append(_no(k, q.x, y + q.y, 0.03))
		for q in range(1, pontos.size() - 1):
			_tri(m, pontos[0], pontos[q], pontos[q + 1], MalhaChunk.FACES[k]["normal"], _tinta(Color(CERNE[t]), 1.0))
		_aneis(m, MalhaChunk.FACES[k]["normal"], func(q: Vector2, z: float) -> Vector3: return _no(k, 0.5 + q.x * 0.84, y + 0.25 + q.y * 0.42, 0.03 + z), Color(CERNE[t]))
	return m

static func _tri(m: Molde, a: Vector3, b: Vector3, c: Vector3, pra: Vector3, cor: Color) -> void:
	if (c - a).cross(b - a).dot(pra) < 0.0:
		m.triangulo(a, c, b, cor)
	else:
		m.triangulo(a, b, c, cor)

static func _tinta(c: Color, claro: float) -> Color:
	return Color(minf(c.r * claro, 1.0), minf(c.g * claro, 1.0), minf(c.b * claro, 1.0), Vigamento.PELE / 255.0)
