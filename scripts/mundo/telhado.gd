extends RefCounted
class_name Telhado
# A forma do telhado sai do conjunto: cada retângulo de peças encostadas vira duas águas, e onde dois se cruzam vale o mais alto.
# É daí que saem sozinhos a cumeeira, a quina e o encontro das águas. Medidas em metros, a partir do pilar da primeira peça.

const M := 4.0          # de pilar a pilar
const BEIRAL := 0.5
const FIADA := 0.5
const PE := 0.2         # altura do telhado em cima da parede
const TELHA := ["#7d4b36", "#88543b", "#744331", "#8f5c42", "#7a4634"]
const FORRO := ["#8a6541", "#7f5c39"]

# Os maiores retângulos de módulos: [Rect2i, cumeeira ao longo do x?]. O quadrado vai pra onde a pessoa girou.
static func aguas(modulos: Dictionary) -> Array:
	var achados: Array[Rect2i] = []
	for c: Vector2i in modulos:
		var ate := 99
		var z := 0
		while modulos.has(c + Vector2i(0, z)):
			var x := 0
			while x < ate and modulos.has(c + Vector2i(x, z)):
				x += 1
			ate = x
			z += 1
			achados.append(Rect2i(c, Vector2i(ate, z)))
	var saida := []
	for r in achados:
		if not achados.any(func(o: Rect2i) -> bool: return o != r and o.encloses(r)):
			saida.append([r, r.size.x > r.size.y or r.size.x == r.size.y and int(modulos[r.position]) % 2 == 0])
	return saida

# Quanto o telhado subiu em p, contando do pé dele. Negativo no beiral; -INF onde não tem.
static func altura(todas: Array, p: Vector2, beiral := BEIRAL) -> float:
	var maior := -INF
	for a: Array in todas:
		maior = maxf(maior, _de(a, p, beiral))
	return maior

static func _de(a: Array, p: Vector2, beiral: float) -> float:
	var de := Vector2(a[0].position) * M
	var ate := Vector2(a[0].end) * M
	if p.x < de.x - beiral or p.y < de.y - beiral or p.x > ate.x + beiral or p.y > ate.y + beiral:
		return -INF
	var e := 1 if a[1] else 0  # o eixo que sobe
	return minf(p[e] - de[e], ate[e] - p[e])

# As células duras de um módulo, a partir da quina dele: a casca por cima e a empena fechada nas pontas.
static func celulas(todas: Array, modulo: Vector2i) -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for x in 5:
		for z in 5:
			var p := Vector2(modulo) * M + Vector2(x, z)
			var h := roundi(altura(todas, p, 0.0))
			for y in range(0 if _na_empena(todas, p, h) else h - 1, h):
				lista.append(Vector3i(x, y, z))
	return lista

static func _na_empena(todas: Array, p: Vector2, h: int) -> bool:
	return todas.any(func(a: Array) -> bool:
		var e := 0 if a[1] else 1
		return roundi(_de(a, p, 0.0)) == h and (is_equal_approx(p[e], a[0].position[e] * M) or is_equal_approx(p[e], a[0].end[e] * M)))

# O desenho do pedaço que fica em cima de um módulo, a partir do pilar da quina dele.
static func desenho(todas: Array, modulo: Vector2i) -> Molde:
	var m := Molde.new()
	for a: Array in todas:
		if a[0].has_point(modulo):
			_duas_aguas(m, todas, a, modulo)
	return m

static func _duas_aguas(m: Molde, todas: Array, a: Array, modulo: Vector2i) -> void:
	var longo := 0 if a[1] else 1
	var sobe := 1 - longo
	var r: Rect2i = a[0]
	var canto := Vector2(modulo) * M
	var meio := r.size[sobe] * M / 2.0
	var us: Array[float] = [0.0, 1.0, 2.0, 3.0, 4.0]
	var pontas: Array[float] = []
	if modulo[longo] == r.position[longo]:
		us.push_front(-BEIRAL)
		pontas.append(0.0)
	if modulo[longo] == r.end[longo] - 1:
		us.push_back(M + BEIRAL)
		pontas.append(M)
	for lado: int in [1, -1]:
		var pe: float = (r.position[sobe] if lado == 1 else r.end[sobe]) * M - canto[sobe]
		# u ao longo da cumeeira, d do pé pra cima
		var lugar := func(u: float, d: float, y: float) -> Vector3:
			return Vector3(u, PE + y, pe + lado * d) if longo == 0 else Vector3(pe + lado * d, PE + y, u)
		var frente: bool = (lado == 1) == (longo == 0)
		var daqui := func(d: float) -> bool: return pe + lado * d > 0 and pe + lado * d < M or d < 0 and absf(pe + lado * d - M / 2.0) < M / 2.0 + 0.6
		for f in range(-1, roundi(meio / FIADA)):
			var d := f * FIADA
			if not daqui.call(d + FIADA / 2.0):
				continue
			for k in us.size() - 1:
				var centro := Vector2.ZERO
				centro[longo] = canto[longo] + (us[k] + us[k + 1]) / 2.0
				centro[sobe] = canto[sobe] + pe + lado * (d + FIADA / 2.0)
				if altura(todas, centro) > d + FIADA / 2.0 + 0.6:
					continue  # aqui outra água passa bem por cima
				var sorte := hash(Vector3i(floori(centro.x * 2), f * lado, floori(centro.y * 2)))
				_fiada(m, lugar, frente, us[k], us[k + 1], d, Color(TELHA[posmod(sorte, TELHA.size())]))
				_face(m, lugar, not frente, [[us[k], d, d - 0.1], [us[k + 1], d, d - 0.1], [us[k + 1], d + FIADA, d + FIADA - 0.1], [us[k], d + FIADA, d + FIADA - 0.1]], Color(FORRO[posmod(f, 2)]))
		for u in pontas:
			_empena(m, lugar, u, meio, daqui, lado)
	if pe_da_cumeeira(r, sobe) == modulo[sobe]:
		var y := PE + meio + 0.1
		var z := r.position[sobe] * M + meio - canto[sobe]
		var de: float = us[0] - (0.25 if pontas.has(0.0) else 0.0)
		var ate: float = us[-1] + (0.25 if pontas.has(M) else 0.0)
		var viga := Color(Carpintaria.VIGA[0])
		m.viga(Vector3(de, y, z) if longo == 0 else Vector3(z, y, de), Vector3(ate, y, z) if longo == 0 else Vector3(z, y, ate), 0.24, 0.24, viga)

# Em qual módulo a cumeeira se desenha: em cima da divisa, no de trás.
static func pe_da_cumeeira(r: Rect2i, sobe: int) -> int:
	return r.position[sobe] + (r.size[sobe] - 1) / 2

# A ponta: tábuas em pé fechando o triângulo, e a testeira que cruza lá em cima.
static func _empena(m: Molde, lugar: Callable, u: float, meio: float, daqui: Callable, lado: int) -> void:
	var fora := -1.0 if u == 0.0 else 1.0
	var escura := Color(Carpintaria.VIGA[1])
	for k in roundi(meio / FIADA):
		var d := k * FIADA
		if not daqui.call(d + FIADA / 2.0):
			continue
		var cor := Color(Carpintaria.TABUA[posmod(k * 3 + lado, Carpintaria.TABUA.size())])
		for face: float in [-0.08, 0.08]:
			var p := [lugar.call(u + face, d, -PE), lugar.call(u + face, d + FIADA, -PE), lugar.call(u + face, d + FIADA, d + FIADA - 0.08), lugar.call(u + face, d, d - 0.08)]
			if ((p[2] - p[0]) as Vector3).cross(p[1] - p[0]).dot(lugar.call(u + face * 2, d, 0) - lugar.call(u, d, 0)) < 0:
				p.reverse()
			m.quadro(p[0], p[1], p[2], p[3], cor)
		var beira := u + fora * (BEIRAL - 0.02)
		m.viga(lugar.call(beira, d - 0.02, d - 0.05), lugar.call(beira, d + FIADA + 0.02, d + FIADA - 0.05), 0.12, 0.34, escura)
	var b := u + fora * (BEIRAL - 0.02)
	if daqui.call(-0.1):
		m.viga(lugar.call(b, -0.62, -0.67), lugar.call(b, 0.0, -0.05), 0.12, 0.34, escura)
	if daqui.call(meio - 0.1):  # passa da cumeeira e cruza com a do outro lado
		m.viga(lugar.call(b, meio, meio - 0.05), lugar.call(b, meio + 0.55, meio + 0.5), 0.12, 0.26, escura)
		m.viga(lugar.call(u + fora * 0.1, meio, -PE), lugar.call(u + fora * 0.1, meio, meio - 0.1), 0.24, 0.12, Color(Carpintaria.VIGA[2]))

static func _fiada(m: Molde, lugar: Callable, frente: bool, u0: float, u1: float, d: float, cor: Color) -> void:
	var ate := d + FIADA
	var por_baixo := d - 0.1 if d < 0 else d + 0.02
	_face(m, lugar, frente, [[u0, d, d + 0.14], [u1, d, d + 0.14], [u1, ate, ate + 0.04], [u0, ate, ate + 0.04]], cor)
	_face(m, lugar, frente, [[u0, d, por_baixo], [u1, d, por_baixo], [u1, d, d + 0.14], [u0, d, d + 0.14]], cor.darkened(0.3))

static func _face(m: Molde, lugar: Callable, frente: bool, q: Array, cor: Color) -> void:
	var p := q.map(func(c: Array) -> Vector3: return lugar.call(c[0], c[1], c[2]))
	if not frente:
		p.reverse()
	m.quadro(p[0], p[1], p[2], p[3], cor)
