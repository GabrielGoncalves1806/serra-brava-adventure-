extends RefCounted
class_name Cristais
# Os cristais do minério: uma fenda escura na pedra, e peças low poly que saem de dentro dela. Entram na malha do pedaço, sem nó nem material próprio.
# Os arranjos se fazem uma vez só, ao carregar. Montar um pedaço é copiar o da vez, girado pra face.

const ARRANJOS := 8
const ALTO := 0.2   # m pra fora da face, no máximo
const PASSA := 0.2   # e quanto um deles passa da quina, se do lado estiver aberto
const FUNDO := 0.03  # a raiz fica pelo menos isto dentro da pedra
const FENDA := Color("#241d1c")
const NA_RAIZ := 0.12  # quanto da cor sobra onde a peça entra na pedra
const LUZ := Vector3(-0.45, 0.6, 0.66)  # de onde as faces pegam mais claro, no plano da face do bloco

# cores: escura, média, clara, quina. pecas = [grossura, quanto deita em graus (de, até)], da maior pra menor.
# lados = faces em volta; chato = 1 é redondo; quina = quanto da ponta é chanfro; ponta = afina até fechar; corte = o topo sai torto; feixe = m entre eles, saindo juntos; zinabre = uma face de outra cor
const JEITOS := {
	Mundo.Bloco.CARVAO: {"cores": ["#0e1020", "#1f2440", "#39427a", "#a9bcff"], "lados": 5, "chato": 0.62, "quina": 0.2, "corte": 0.35,
		"pecas": [[0.21, 20, 52], [0.165, 25, 58], [0.12, 20, 55]]},
	Mundo.Bloco.COBRE: {"cores": ["#8a3a16", "#cc6428", "#ee9440", "#ffcf8a"], "zinabre": "#5e9c86", "lados": 4, "chato": 0.8, "quina": 0.14, "corte": 0.5,
		"pecas": [[0.165, 22, 52], [0.135, 25, 55], [0.105, 20, 50]]},
	Mundo.Bloco.ESTANHO: {"cores": ["#3f8fb0", "#8fe0fa", "#dcfbff", "#ffffff"], "lados": 4, "chato": 0.9, "ponta": 0.3, "corte": 0.0, "feixe": 0.17,
		"pecas": [[0.105, 15, 45], [0.09, 38, 62], [0.08, 38, 62], [0.072, 38, 62]]},
	Mundo.Bloco.FERRO: {"cores": ["#43201f", "#78392f", "#97503f", "#e2ab92"], "lados": 4, "chato": 1.0, "quina": 0.22, "corte": 0.15,
		"pecas": [[0.185, 10, 40], [0.15, 15, 46], [0.115, 15, 42]]},
}

const RISCO := 0.024  # m, a largura da rachadura neles

static var _arranjos := _fazer()  # bloco -> [{dentro, quina, fenda: Molde; e a rachadura de cada um, em racha_dentro e racha_quina}]
static var _giros := _girar()     # face * 4 + giro -> [Basis, quanto o índice da janela anda pro lado da quina]

static func tem(id: int) -> bool:
	return JEITOS.has(id)

# Os da face k do bloco p, que está no índice i da janela.
static func por(malha: Malha, blocos: PackedByteArray, i: int, p: Vector3i, k: int, id: int, qual := "") -> void:
	var sorte := hash(Vector4i(p.x, p.y, p.z, k))
	var a: Dictionary = _arranjos[id][posmod(p.x + p.y * 3 + p.z * 5 + k, ARRANJOS)]  # dois vizinhos nunca iguais
	var giro: Basis = _giros[k * 4 + sorte % 4][0]
	var passa := false
	for r in 4:
		var g: Array = _giros[k * 4 + (sorte + r) % 4]
		var lado: int = i + MalhaChunk.VIZINHO[k] + g[1]
		if lado >= 0 and lado < blocos.size() and not MalhaChunk._tapa(blocos[lado]):
			giro = g[0]
			passa = true
			break
	var onde := Transform3D(giro, Vector3(p) + Vector3.ONE * 0.5 + giro.z * 0.5)
	if qual == "":
		malha.somar(a["fenda"], onde)
	malha.somar(a[qual + "dentro"], onde)
	if passa:
		malha.somar(a[qual + "quina"], onde)

# RASCUNHO: os da face que a PeleLisa entortou.
static func na_ladeira(malha: Malha, p: Vector3i, k: int, id: int, meio: Vector3, normal: Vector3) -> void:
	var a: Dictionary = _arranjos[id][posmod(p.x + p.y * 3 + p.z * 5 + k, ARRANJOS)]
	var giro := Basis(Quaternion(MalhaChunk.FACES[k]["normal"], normal)) * (_giros[k * 4 + hash(Vector4i(p.x, p.y, p.z, k)) % 4][0] as Basis)
	malha.somar(a["dentro"], Transform3D(giro, meio))

# A rachadura de todos os que se veem num bloco, em coordenada do mundo: 12 pontos por lado de cada peça, dando a volta nela.
static func rachadura(mundo: Mundo, p: Vector3i) -> Malha:
	var volta := PackedByteArray()  # ele e os 26 em volta, na ordem da janela
	volta.resize(MalhaChunk.CAMADA * 3)
	for x in 3:
		for y in 3:
			for z in 3:
				volta[x + z * MalhaChunk.LADO + y * MalhaChunk.CAMADA] = mundo.bloco(p + Vector3i(x - 1, y - 1, z - 1))
	var meio := 1 + MalhaChunk.LADO + MalhaChunk.CAMADA
	var malha := Malha.new()
	for k in 6:
		if not MalhaChunk._tapa(volta[meio + MalhaChunk.VIZINHO[k]]):
			por(malha, volta, meio, p, k, volta[meio], "racha_")
	return malha

static func _girar() -> Array:
	var giros := []
	for k in 6:
		var n: Vector3 = MalhaChunk.FACES[k]["normal"]
		var u := Vector3(n.y, n.z, n.x).abs()
		for r in 4:
			var lado := Vector3i(u.round())
			giros.append([Basis(u, n.cross(u), n), lado.x + lado.z * MalhaChunk.LADO + lado.y * MalhaChunk.CAMADA])
			u = n.cross(u)
	return giros

static func _fazer() -> Dictionary:
	var feitos := {}
	var sorte := RandomNumberGenerator.new()
	for id: int in JEITOS:
		sorte.seed = 40 + id
		feitos[id] = []
		for v in ARRANJOS:
			var a := {"dentro": Molde.new(), "quina": Molde.new(), "racha_dentro": Molde.new(), "racha_quina": Molde.new(), "fenda": Molde.new()}
			var j: Dictionary = JEITOS[id]
			var postos: Array[Vector2] = []
			var pecas: Array = j["pecas"]
			var corre := Vector2.from_angle(sorte.randf_range(-0.5, 0.5) + PI * 0.25 * (1 + v % 4))
			_abrir(a["fenda"], corre, sorte, id)
			for n in pecas.size():
				_cravar([a["dentro"], a["racha_dentro"]], j, pecas[n], postos, corre, sorte, id, false)
			if v % 4 != 3:
				_cravar([a["quina"], a["racha_quina"]], j, pecas[v % 2], postos, corre, sorte, id, true)
			feitos[id].append(a)
	return feitos

# A fenda: um risco largo no meio e fechado nas duas pontas, rente à face.
static func _abrir(molde: Molde, corre: Vector2, sorte: RandomNumberGenerator, id: int) -> void:
	var de_lado := -corre.orthogonal()
	var volta: Array[Vector3] = []
	var baixo: Array[Vector3] = []
	for k in 5:
		var meio := corre * (k - 2) * 0.225 + de_lado * sorte.randf_range(-0.03, 0.03)
		var largo: float = [0.0, 0.085, 0.13, 0.095, 0.0][k] * sorte.randf_range(0.8, 1.2)
		for lista: Array in [[volta, 1.0], [baixo, -1.0]]:
			var q: Vector2 = meio + de_lado * largo * lista[1]
			lista[0].append(Vector3(clampf(q.x, -0.47, 0.47), clampf(q.y, -0.47, 0.47), 0.006))
	var cor := Color(FENDA, id / 255.0)
	for k in 4:
		if k > 0:
			molde.triangulo(baixo[k], volta[k], volta[k + 1], cor)
		if k < 3:
			molde.triangulo(baixo[k], volta[k + 1], baixo[k + 1], cor)

# Procura um jeito que caiba: raiz na pedra, ponta a até ALTO, sem passar da beirada, ou passando só de um lado.
static func _cravar(moldes: Array, j: Dictionary, peca: Array, postos: Array[Vector2], corre: Vector2, sorte: RandomNumberGenerator, id: int, passa: bool) -> void:
	var feixe: float = 0.0 if passa or postos.is_empty() else j.get("feixe", 0.0)  # saem todos do canto do primeiro, abrindo
	var meio := 0.36 if not j.has("feixe") else 0.1
	for vez in 400:
		var rumo := sorte.randf_range(-0.6, 0.6) if passa else sorte.randf() * TAU
		var onde := corre * sorte.randf_range(-meio, meio) + corre.orthogonal() * sorte.randf_range(-0.07, 0.07)  # na fenda
		if passa:
			onde = Vector2(sorte.randf_range(0.28, 0.44), sorte.randf_range(-0.3, 0.3))
		elif feixe > 0.0:
			onde = postos[0] + Vector2.from_angle(rumo) * feixe
		var perto := feixe * 0.8 if feixe > 0.0 else 0.24 - vez * 0.0004
		if postos.any(func(q: Vector2) -> bool: return q.distance_to(onde) < perto):
			continue
		var deita := deg_to_rad(sorte.randf_range(peca[1], peca[2]))
		var eixo := Vector3(sin(deita) * cos(rumo), sin(deita) * sin(rumo), cos(deita))
		var aneis := _aneis(j, onde, eixo, peca[0] * sorte.randf_range(0.88, 1.12), sorte)
		if _cabe(aneis, passa):
			postos.append(onde)
			_vestir(moldes[0], j, aneis, id, postos.size() == 2)
			_rachar(moldes[1], aneis, sorte)
			return

# Voltas de pontos da raiz até a ponta.
static func _aneis(j: Dictionary, onde: Vector2, eixo: Vector3, grosso: float, sorte: RandomNumberGenerator) -> Array:
	var deitado := Vector3(-eixo.y, eixo.x, 0).normalized()
	var em_pe := eixo.cross(deitado)
	var lados: int = j["lados"]
	var inclina := sqrt(1.0 - eixo.z * eixo.z)
	var raiz := -(FUNDO + grosso * inclina) / eixo.z
	var chato: float = j["chato"]
	var topo := (ALTO * sorte.randf_range(0.72, 1.0) - grosso * chato * inclina * 0.8) / eixo.z
	var giro := sorte.randf_range(-0.35, 0.35) + PI / lados
	var torto := []
	for n in lados:
		torto.append(sorte.randf_range(0.86, 1.1))
	var quina: float = j.get("quina", 0.0)
	var voltas := [[raiz, 0.92, 0.0]]
	if j.has("ponta"):
		voltas.append_array([[topo - (topo - raiz) * j["ponta"], 1.0, 0.0], [topo + grosso * 0.6, 0.0, 0.0]])
	else:
		voltas.append_array([[topo - quina * grosso * 1.6, 1.0, j["corte"]], [topo, 1.0 - quina * 1.5, j["corte"]]])
	var aneis := []
	for v: Array in voltas:
		var anel := PackedVector3Array()
		for n in lados:
			var ang := giro + TAU * n / lados
			var x: float = cos(ang) * grosso * torto[n] * v[1]
			var y: float = sin(ang) * grosso * torto[n] * chato * v[1]
			anel.append(Vector3(onde.x, onde.y, 0) + eixo * (v[0] + x * v[2]) + deitado * x + em_pe * y)
		aneis.append(anel)
	return aneis

static func _cabe(aneis: Array, passa: bool) -> bool:
	var longe := 0.0
	for n in aneis.size():
		for q: Vector3 in aneis[n]:
			if q.z > ALTO or absf(q.y) > 0.48 or q.x < -0.48 or n == 0 and (q.z > -0.01 or q.x > 0.48):
				return false
			longe = maxf(longe, q.x)
	return longe > 0.56 and longe < 0.5 + PASSA if passa else longe < 0.48

static func _vestir(molde: Molde, j: Dictionary, aneis: Array, id: int, com_zinabre: bool) -> void:
	var cores: Array = j["cores"].map(func(c: String) -> Color: return Color(Color(c), id / 255.0))
	var luz := LUZ.normalized()
	var lados: int = j["lados"]
	for n in aneis.size() - 1:
		for a in lados:
			var b := (a + 1) % lados
			var q := [aneis[n][a], aneis[n + 1][a], aneis[n + 1][b], aneis[n][b]]
			var tom := _tom((q[3] - q[0]).cross(q[2] - q[0]).normalized().dot(luz))
			var cor: Color = cores[tom]
			if n == 1:
				cor = cores[3] if tom > 0 else cores[2]
			elif com_zinabre and a == 1 and j.has("zinabre"):
				cor = Color(Color(j["zinabre"]), id / 255.0)
			molde.triangulo(q[0], q[2], q[3], cor)
			if q[1] != q[2]:  # a ponta fecha num ponto só
				molde.triangulo(q[0], q[1], q[2], cor)
			if n == 0:  # escurece pra dentro da pedra
				var funda := Color(cor.r * NA_RAIZ, cor.g * NA_RAIZ, cor.b * NA_RAIZ, cor.a)
				for i in range(molde.cores.size() - 6, molde.cores.size()):
					if molde.pontos[i] == q[0] or molde.pontos[i] == q[3]:
						molde.cores[i] = funda
	if not j.has("ponta"):
		var t: PackedVector3Array = aneis[-1]
		var tom := _tom((t[1] - t[0]).cross(t[2] - t[0]).normalized().dot(luz))
		for n in range(1, lados - 1):
			molde.triangulo(t[0], t[n + 1], t[n], cores[maxi(tom, 1)])

# Um risco torto que dá a volta no corpo da peça, na parte que está fora da pedra.
static func _rachar(molde: Molde, aneis: Array, sorte: RandomNumberGenerator) -> void:
	var volta := []
	for n in aneis[0].size():
		var pe: Vector3 = aneis[0][n]
		var alto: Vector3 = aneis[1][n]
		volta.append(pe.lerp(alto, lerpf(clampf(-pe.z / (alto.z - pe.z), 0.0, 1.0), 1.0, sorte.randf_range(0.3, 0.75))))
	for a in volta.size():
		var b := (a + 1) % volta.size()
		var sobe: Vector3 = (aneis[1][a] - aneis[0][a]).normalized()
		var fora: Vector3 = (volta[b] - volta[a]).cross(sobe).normalized() * 0.004
		var meio: Vector3 = volta[a].lerp(volta[b], sorte.randf_range(0.35, 0.65)) + sobe * sorte.randf_range(-0.05, 0.05)
		for t: Array in [[volta[a], meio], [meio, volta[b]]]:
			var l := sobe * RISCO / 2.0
			molde.quadro(t[0] - l + fora, t[0] + l + fora, t[1] + l + fora, t[1] - l + fora, Color.BLACK)

static func _tom(claro: float) -> int:
	return 0 if claro < -0.1 else (1 if claro < 0.5 else 2)
