class_name GeloDaColuna
# O desenho da coluna de gelo do ninho, da inteira à derretida, e as lascas dela. Quem manda no tempo é a ColunaDeGelo.

const PASSOS := 16         # desenhos, do inteira ao derretida

static var _feitos := {}   # [teto, passo] -> malha: cada uma custa mais de 1 ms, e todas as colunas usam as mesmas

static func desenho(teto: float, passo: int) -> ArrayMesh:
	var qual := [teto, passo]
	if not _feitos.has(qual):
		_feitos[qual] = prisma(teto, float(passo) / PASSOS)
	return _feitos[qual]

# Coluna de seis lados, mais larga em cima e embaixo, com lascas encostadas. p = quanto já derreteu: escorre, afina no meio, racha, e perto do fim se parte; em 1 sobram a poça e o gelo pendurado no teto.
static func prisma(teto: float, p := 0.0) -> ArrayMesh:
	var m := Molde.new()
	var cores := ["#9fdcf0", "#b9ebf8", "#86cbe4", "#c9f2fc", "#93d4ec", "#aee4f5"]
	# [altura, raio inteira, raio derretida]
	var aneis := [[0.0, 1.3, 1.62], [0.32, 1.12, 1.1], [0.9, 0.98, 0.52], [teto * 0.28, 0.88, 0.3], [teto * 0.42, 0.8, 0.16], [teto * 0.52, 0.8, 0.15], [teto * 0.66, 0.84, 0.3], [teto - 1.5, 0.96, 0.62], [teto - 0.6, 1.2, 1.05], [teto, 1.45, 1.42]]
	var parte := smoothstep(0.82, 1.0, p)          # aí ela se abre no meio: a de baixo desce, a de cima recolhe
	var raio := func(a: int, k: int) -> float: return lerpf(aneis[a][1], aneis[a][2], p) * (1.0 + sin(k * 2.1 + a * 1.7) * 0.16 * p)
	var alto := func(a: int) -> float: return lerpf(aneis[a][0], aneis[a][0] * 0.22 if a < 5 else teto - (teto - aneis[a][0]) * 0.3, parte)
	var ponto := func(a: int, k: int) -> Vector3:
		var d := Vector2.from_angle(k * TAU / 6.0 + a * 0.12) * (raio.call(a, k % 6) as float)
		return Vector3(d.x, alto.call(a), d.y)
	for a in aneis.size() - 1:
		if a == 4 and parte > 0.0:
			for lado: Array in [[4, 0.7], [5, -0.7]]:   # as duas pontas quebradas
				var bico := Vector3(0.05, alto.call(lado[0]) + lado[1] * (1.0 - parte), -0.04)
				for k in 6:
					if lado[1] > 0:
						m.triangulo(ponto.call(4, k + 1), ponto.call(4, k), bico, Color("#dff8ff"))
					else:
						m.triangulo(ponto.call(5, k), ponto.call(5, k + 1), bico, Color("#dff8ff"))
			continue
		for k in 6:
			var cor := Color(cores[(k + a * 2) % 6]).lerp(Color("#e4faff"), 0.45 * p)   # molhada, ela brilha
			m.triangulo(ponto.call(a, k + 1), ponto.call(a, k), ponto.call(a + 1, k), cor)
			m.triangulo(ponto.call(a, k + 1), ponto.call(a + 1, k), ponto.call(a + 1, k + 1), cor.darkened(0.05))
	for k in 5:
		var d := Vector2.from_angle(k * 1.35 + 0.4)
		lasca(m, Vector3(d.x, 0, d.y) * 1.15, (1.0 + 0.45 * (k % 3)) * (1.0 - 0.75 * p), 0.32, Vector3(d.x, 0, d.y) * 0.25)
		lasca(m, Vector3(d.y, teto, d.x) * Vector3(1.35, 1, 1.35), -1.1 - 0.5 * (k % 2) - 0.7 * p * (1.0 - parte), 0.34, Vector3(d.y, 0, d.x) * 0.1)
	if p > 0.0 and parte < 0.3:
		_rachar(m, aneis, p)
		_pingar(m, aneis, teto, p)
	return m.malha()

# O raio dela na altura y, com p derretido.
static func _raio(aneis: Array, y: float, p: float) -> float:
	var a := 0
	while a < aneis.size() - 2 and aneis[a + 1][0] < y:
		a += 1
	var u := clampf((y - aneis[a][0]) / (aneis[a + 1][0] - aneis[a][0]), 0.0, 1.0)
	return lerpf(lerpf(aneis[a][1], aneis[a][2], p), lerpf(aneis[a + 1][1], aneis[a + 1][2], p), u)

# As rachaduras sobem em zigue-zague pela face, cada vez mais compridas, com um galho.
static func _rachar(m: Molde, aneis: Array, p: float) -> void:
	for c in 5:
		var ate := smoothstep(0.1 + 0.08 * c, 0.7, p)
		var antes := Vector3.ZERO
		for n in 12:
			if n / 11.0 > ate:
				break
			var y := lerpf(0.4 + 0.35 * c, aneis[7][0], n / 11.0)
			var d := Vector2.from_angle(c * TAU / 5.0 + 0.5 + (0.17 if n % 2 else -0.13) + 0.05 * sin(n * 2.3 + c)) * (_raio(aneis, y, p) * 0.97)
			var aqui := Vector3(d.x, y, d.y)
			if n > 0:
				m.viga(antes, aqui, 0.045 * (1.0 - n / 16.0), 0.045, Color("#3f8fb4"))
				if n % 4 == 2:
					var galho := Vector2.from_angle(d.angle() + 0.34) * (_raio(aneis, y + 0.35, p) * 0.97)
					m.viga(aqui, Vector3(galho.x, y + 0.35, galho.y), 0.03, 0.03, Color("#3f8fb4"))
			antes = aqui

# A água escorre pela face, junta em gota no pé dela e espirra.
static func _pingar(m: Molde, aneis: Array, teto: float, p: float) -> void:
	for n in 26:
		var y := teto * (0.25 + 0.6 * fposmod(n * 0.377, 1.0)) - p * p * (4.0 + 5.0 * fposmod(n * 0.61, 1.0))
		if y < 0.15:
			continue
		var d := Vector2.from_angle(n * 2.4) * (_raio(aneis, y, p) + 0.04)
		var gorda := 0.05 + 0.03 * (n % 3)
		lasca(m, Vector3(d.x, y, d.y), 0.22 + 0.3 * p, gorda, Vector3(-d.x, 0, -d.y) * 0.08)
		lasca(m, Vector3(d.x, y, d.y), -gorda * 1.2, gorda, Vector3.ZERO)

# Uma ponta de gelo de quatro lados; alto negativo = pendurada.
static func lasca(m: Molde, pe: Vector3, alto: float, raio: float, tomba: Vector3) -> void:
	var ponta := pe + Vector3.UP * alto + tomba
	for k in 4:
		var a := pe + Vector3(cos(k * PI / 2.0), 0, sin(k * PI / 2.0)) * raio
		var b := pe + Vector3(cos((k + 1) * PI / 2.0), 0, sin((k + 1) * PI / 2.0)) * raio
		var cor := Color(["#c9f2fc", "#8fd2ea", "#74bcd8", "#aee4f5"][k])
		if alto > 0:
			m.triangulo(b, a, ponta, cor)
		else:
			m.triangulo(a, b, ponta, cor)
