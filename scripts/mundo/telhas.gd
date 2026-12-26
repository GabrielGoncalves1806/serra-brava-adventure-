extends RefCounted
class_name Telhas
# O telhado de bloco inclina sozinho: cada telha olha as do lado, um degrau acima e um abaixo, e vira água, quina, encontro ou cumeeira.
# Tudo sai do que está em volta dela, então não há nada pra guardar. A parede embaixo sobe até encostar no telhado.

const PELE := 16         # a camada da telha no desenho do chão
const COR := "#8a4c3a"
const FORRO := "#b88a56"
const GROSSO := 0.2      # m, em pé
const ACIMA := 0.1       # o telhado passa por cima da viga da parede
const BEIRAL := 0.4      # m pra fora, onde a água desce
const PONTA := 0.35      # e na ponta da empena
const LADOS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
enum { ABERTO, IGUAL, PAREDE, SOBE, DESCE }  # o que há de cada lado
enum { NADA, DESCENDO, EMPENA, ENTRA }       # o que o telhado faz ali: para, vira beiral, passa da empena, ou entra por baixo do outro

# v = os 27 em volta (Formas.volta), com ela no meio.
static func _la(v: PackedByteArray, d: Vector3i) -> int:
	return v[13 + d.x + d.z * 3 + d.y * 9]

static func _telha(v: PackedByteArray, d: Vector3i) -> bool:
	return _la(v, d) == Formas.TELHA

static func lados(v: PackedByteArray) -> Array:
	return LADOS.map(func(d: Vector3i) -> int:
		if _telha(v, d + Vector3i.UP):
			return SOBE
		if _telha(v, d):
			return IGUAL
		if MalhaChunk._tapa(_la(v, d)):
			return PAREDE
		return DESCE if _telha(v, d + Vector3i.DOWN) else ABERTO)

# Pra que lados ela sobe e pra que lados desce, com os números de LADOS, e os cantos que descem sozinhos, no encontro de duas cumeeiras.
static func jeito(v: PackedByteArray, l: Array) -> Dictionary:
	var altos: Array[int] = []
	var baixos: Array[int] = []
	for s in 4:
		if l[s] == SOBE:
			altos.append(s)
		elif l[s] == DESCE:
			baixos.append(s)
	if altos.is_empty() and baixos.is_empty():  # telhas todas na mesma altura: a beira desce, o miolo fica
		for s in 4:
			if l[s] == ABERTO:
				baixos.append(s)
		if baixos.size() == 3:  # a ponta de uma fila não desce: é empena
			baixos = baixos.filter(func(s: int) -> bool: return baixos.has(s ^ 1))
	var cantos := []
	if altos.is_empty():
		for a: int in [0, 1]:
			for b: int in [2, 3]:
				var d: Vector3i = LADOS[a] + LADOS[b]
				if l[a] == IGUAL and l[b] == IGUAL and not _telha(v, d) and not _telha(v, d + Vector3i.UP) and not MalhaChunk._tapa(_la(v, d)):
					cantos.append([a, b])
	return {"altos": altos, "baixos": baixos, "cantos": cantos}

static func _ate(s: int, u: float, w: float) -> float:  # m até o lado s
	return [1.0 - u, u, 1.0 - w, w][s]

# Quanto o telhado subiu no ponto (x, z) da célula. Vale também um pouco fora dela.
static func alto(j: Dictionary, u: float, w: float) -> float:
	var altos: Array = j["altos"]
	var baixos: Array = j["baixos"]
	var h := 1.0
	if not altos.is_empty():
		h = -INF
		for s: int in altos:
			h = maxf(h, 1.0 - _ate(s, u, w))
		if altos.any(func(s: int) -> bool: return s / 2 != altos[0] / 2):
			return h
		for s: int in baixos:
			if s / 2 != altos[0] / 2:
				h = minf(h, _ate(s, u, w))
		return h
	var cantos: Array = j["cantos"]
	if not baixos.is_empty() or not cantos.is_empty():
		h = INF
		for s: int in baixos:
			h = minf(h, _ate(s, u, w))
		for c: Array in cantos:
			h = minf(h, maxf(_ate(c[0], u, w), _ate(c[1], u, w)))
	return h

# Nesta face a parede sobe até o telhado? É a empena, e ali não corre viga.
static func empena(v: PackedByteArray, s: int) -> bool:
	var j := jeito(v, lados(v))
	return not (j["altos"] + j["baixos"]).has(s) and _pelo_eixo(j, s ^ 2)

# As duas águas se encontram na divisa com o lado s?
static func _no_cume(j: Dictionary, s: int) -> bool:
	var a := _na_beira(s, 0.0)
	var b := _na_beira(s, 1.0)
	return alto(j, a.x, a.y) > 0.99 and alto(j, b.x, b.y) > 0.99 and alto(j, 0.5, 0.5) < 0.99

# Um ponto da beira s, de 0 a 1.
static func _na_beira(s: int, t: float) -> Vector2:
	return [Vector2(1, t), Vector2(0, t), Vector2(t, 1), Vector2(t, 0)][s]

# Uma cumeeira sai do meio da telha pra este lado?
static func _braco(j: Dictionary, s: int) -> bool:
	var pontos := [0.0, 0.5, 1.0].map(func(t: float) -> float: return alto(j, _na_beira(s, t).x, _na_beira(s, t).y))
	return pontos[1] > 0.49 and pontos[1] < 0.51 and pontos[0] < 0.01 and pontos[2] < 0.01

static func _pelo_eixo(j: Dictionary, s: int) -> bool:
	return (j["altos"] + j["baixos"]).any(func(o: int) -> bool: return o / 2 == s / 2)

# Onde o corpo bate e a mira pega: de meio em meio metro, como a escada.
static func caixas(v: PackedByteArray) -> Array[AABB]:
	var j := jeito(v, lados(v))
	var lista: Array[AABB] = [AABB(Vector3.ZERO, Vector3(1, 0.5, 1))]
	for x: float in [0.0, 0.5]:
		for z: float in [0.0, 0.5]:
			if alto(j, x + 0.25, z + 0.25) >= 0.5:
				lista.append(AABB(Vector3(x, 0.5, z), Vector3.ONE * 0.5))
	return lista

# Clicou numa telha com outra na mão: a próxima vai um degrau acima, pra dentro do telhado, que é como a fileira de cima se apoia.
# Do lado da fileira, continua ela. `olha` = pra que lado a pessoa está virada, pra quando ainda não dá pra saber qual é o de dentro.
static func proxima(mundo: Mundo, mirada: Vector3i, face: Vector3i, olha: int) -> Vector3i:
	if mundo.bloco(mirada) != Formas.TELHA:
		return mirada + face
	var v := Formas.volta_no_mundo(mundo, mirada)
	var l := lados(v)
	var j := jeito(v, l)
	var sobe: Array = j["altos"].duplicate()
	for s: int in j["baixos"]:
		if not j["baixos"].has(s ^ 1):
			sobe.append(s ^ 1)
	if sobe.is_empty():  # cumeeira, telha sozinha ou uma fileira só: pra onde se olha, se não for ao longo dela
		sobe = [olha] if l[olha] != IGUAL and l[olha ^ 1] != IGUAL else []
	var pra: int = olha if sobe.has(olha) else (sobe[0] if not sobe.is_empty() else -1)
	if pra < 0 or face != Vector3i.UP and face != -(LADOS[pra] as Vector3i):
		return mirada + face
	var cima: Vector3i = mirada + LADOS[pra] + Vector3i.UP
	return cima if mundo.bloco(cima) == Mundo.Bloco.AR else mirada + face

static func molde(v: PackedByteArray) -> Molde:
	var l := lados(v)
	var j := jeito(v, l)
	var baixos: Array = j["baixos"]
	var fim := []      # o que acontece em cada lado
	var enche := []    # em que lados se vê a parede que sobe
	var embaixo := _la(v, Vector3i.DOWN)
	var apoiada := MalhaChunk._tapa(embaixo)
	for s in 4:
		var d: Vector3i = LADOS[s]
		var f := NADA
		if l[s] == ABERTO and not MalhaChunk._tapa(_la(v, d + Vector3i.DOWN)):
			f = DESCENDO if baixos.has(s) or j["altos"].has(s ^ 1) else EMPENA
		elif l[s] == IGUAL:  # do lado de lá o telhado é mais largo, e sobe pra longe: a ponta entra por baixo dele
			for q: int in baixos:
				if q / 2 != s / 2 and _telha(v, d + LADOS[q]) and not (_telha(v, d - LADOS[q] + Vector3i.UP) and l[q ^ 1] == SOBE):
					f = ENTRA
		fim.append(f)
		enche.append(apoiada and not MalhaChunk._tapa(_la(v, d)) and not (_telha(v, d) and MalhaChunk._tapa(_la(v, d + Vector3i.DOWN))))
	var cume := [0, 2].filter(func(s: int) -> bool: return l[s] == IGUAL and j["altos"].is_empty() and _no_cume(j, s) and (l[s ^ 1] == DESCE or not j["cantos"].is_empty()))
	return Molde.pronto(["telha", j["altos"], baixos, j["cantos"], fim, enche, embaixo if apoiada else 0, cume], func() -> Molde: return _fazer(j, fim, enche, embaixo, cume))

static func _fazer(j: Dictionary, fim: Array, enche: Array, embaixo: int, cume: Array) -> Molde:
	var m := Molde.new()
	var sobra := [0.0, BEIRAL, PONTA, 1.0]
	var xs := [-sobra[fim[1]], 1.0 + sobra[fim[0]]]
	var zs := [-sobra[fim[3]], 1.0 + sobra[fim[2]]]
	var no_x: bool = _pelo_eixo(j, 0)
	var no_z: bool = _pelo_eixo(j, 2)
	if no_x and no_z or not j["cantos"].is_empty():
		xs = _cortes(xs)
		zs = _cortes(zs)
	elif no_x and not _reta(j, 0):
		xs.insert(1, 0.5)
	elif no_z and not _reta(j, 2):
		zs.insert(1, 0.5)
	var telha := Color(Color(COR), PELE / 255.0)
	var forro := Color(Color(FORRO), Mundo.Bloco.TABUA / 255.0)
	for a in xs.size() - 1:
		for b in zs.size() - 1:
			var c := [Vector2(xs[a], zs[b]), Vector2(xs[a + 1], zs[b]), Vector2(xs[a + 1], zs[b + 1]), Vector2(xs[a], zs[b + 1])]
			var p := c.map(func(q: Vector2) -> Vector3: return Vector3(q.x, alto(j, q.x, q.y) + ACIMA, q.y))
			var meio := alto(j, (xs[a] + xs[a + 1]) / 2.0, (zs[b] + zs[b + 1]) / 2.0) + ACIMA
			if absf((p[0].y + p[2].y) / 2.0 - meio) > 0.001:  # a dobra passa pela outra diagonal
				p.push_back(p.pop_front())
			var desce := Vector3.DOWN * GROSSO
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				_inclinado(m, p[t[0]], p[t[1]], p[t[2]], telha)
				_inclinado(m, p[t[2]] + desce, p[t[1]] + desce, p[t[0]] + desce, forro)
	for s in 4:
		var pontos := _perfil(j, s, xs, zs)
		if enche[s]:
			_parede(m, j, s, embaixo)
		if fim[s] in [DESCENDO, ENTRA]:
			for k in pontos.size() - 1:
				_beira(m, pontos[k], pontos[k + 1], Color(Color(Carpintaria.VIGA[1]), Vigamento.PELE / 255.0))
		elif fim[s] == EMPENA:
			for k in pontos.size() - 1:
				m.viga(pontos[k] + Vector3(LADOS[s]) * 0.02 - Vector3.UP * 0.12, pontos[k + 1] + Vector3(LADOS[s]) * 0.02 - Vector3.UP * 0.12, 0.12, 0.32, Color(Color(Carpintaria.VIGA[1]), Vigamento.PELE / 255.0))
	var viga := Color(Color(Carpintaria.VIGA[0]), Vigamento.PELE / 255.0)
	for s: int in cume:
		var e: Array = zs if s == 0 else xs
		_cumeeira(m, s, 1.0, 1.0, [0, e[0], e[-1]], fim, viga, [true, true])
	for par: Array in [[0, 1], [2, 3]]:  # as do meio, só até onde a cumeeira vai
		var vai := par.map(func(s: int) -> bool: return j["altos"].is_empty() and _braco(j, s))
		if vai[0] or vai[1]:
			var e: Array = xs if par[0] == 0 else zs
			_cumeeira(m, 2 - par[0], 0.5, 0.5, [0, e[0] if vai[1] else 0.5, e[-1] if vai[0] else 0.5], fim, viga, vai)
	return m

static func _reta(j: Dictionary, s: int) -> bool:
	return not (j["altos"].has(s) and j["altos"].has(s + 1) or j["baixos"].has(s) and j["baixos"].has(s + 1))

static func _cortes(e: Array) -> Array:
	var lista := [0.0, 0.5, 1.0]
	if e[0] < 0.0:
		lista.push_front(e[0])
	if e[1] > 1.0:
		lista.push_back(e[1])
	return lista

# A 45 graus o shader não saberia por que lado olhar o desenho: puxa pro lado, e as fiadas correm deitadas.
static func _inclinado(m: Molde, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	if (c - a).cross(b - a).length_squared() < 0.000001:
		return
	m.triangulo(a, b, c, cor)
	for i in range(m.normais.size() - 3, m.normais.size()):
		m.normais[i] = (m.normais[i] * Vector3(1.08, 1, 1.08)).normalized()

# Os pontos de cima do telhado ao longo do lado s, da esquerda pra direita de quem olha de fora.
static func _perfil(j: Dictionary, s: int, xs: Array, zs: Array) -> Array:
	var ao_longo := zs if s < 2 else xs
	var fixo: float = [xs[-1], xs[0], zs[-1], zs[0]][s]
	var pontos := ao_longo.map(func(t: float) -> Vector3:
		return Vector3(fixo, alto(j, fixo, t) + ACIMA, t) if s < 2 else Vector3(t, alto(j, t, fixo) + ACIMA, fixo))
	if s in [0, 3]:
		pontos.reverse()
	return pontos

static func _beira(m: Molde, a: Vector3, b: Vector3, cor: Color) -> void:
	var desce := Vector3.DOWN * (GROSSO + 0.02)
	m.quadro(a, b, b + desce, a + desce, cor)

# O que a parede de baixo sobe até o forro, no lado s.
static func _parede(m: Molde, j: Dictionary, s: int, id: int) -> void:
	var cor := MalhaChunk._cor_bloco(id, Vector3.RIGHT)
	cor.a8 = Formas.pele(id, true)
	var pontos := _perfil(j, s, [0.0, 0.5, 1.0], [0.0, 0.5, 1.0])
	for k in 2:
		var a: Vector3 = pontos[k] + Vector3.DOWN * (GROSSO - 0.03)
		var b: Vector3 = pontos[k + 1] + Vector3.DOWN * (GROSSO - 0.03)
		if a.y > 0.0 or b.y > 0.0:
			m.quadro(a, b, Vector3(b.x, minf(b.y, 0.0), b.z), Vector3(a.x, minf(a.y, 0.0), a.z), cor)

# A viga do alto, a `onde` do lado s, na altura h, de vao[1] a vao[2]. Na empena ela passa um pouco.
static func _cumeeira(m: Molde, s: int, onde: float, h: float, vao: Array, fim: Array, cor: Color, vai: Array) -> void:
	var pontas := [2, 3] if s == 0 else [0, 1]
	var de: float = vao[1] - (0.1 if fim[pontas[1]] == EMPENA and vai[1] else 0.0)
	var ate: float = vao[2] + (0.1 if fim[pontas[0]] == EMPENA and vai[0] else 0.0)
	var y := h + ACIMA
	m.viga(Vector3(onde, y, de) if s == 0 else Vector3(de, y, onde), Vector3(onde, y, ate) if s == 0 else Vector3(ate, y, onde), 0.26, 0.18, cor)
