extends RefCounted
class_name Copa
# O desenho da árvore oca. O tronco é um feixe de veias torcidas: cada uma nasce na ponta de uma raiz, sobe rodando, desvia da porta e acaba num galho. Atrás delas, uma casca escura, que é a sombra dos sulcos.
# Dois ocos em cima da porta, a teia grande entre os galhos e os casulos pendurados dizem de longe que ali mora alguém. A porta olha pro z.

const VEIAS := 28
const GALHOS := 7
const TORCE := 0.62            # rad, do chão aos galhos
const CASCA := Color("#7a563b")
const FUNDA := Color("#2a1d14")
const MUSGO := Color("#5d7336")
const SOMBRA := 2.6            # rad: o lado em que o sol não bate, onde o musgo pega
const FOLHA := [Color("#2c4a31"), Color("#37593a"), Color("#456b41"), Color("#587f49")]
const LADOS := 28              # da casca escura: a porta toma três
const PORTA_ALTA := 4.7
const FORA := [[6.5, -0.8], [6.2, 1.4], [6.0, 4.7], [5.7, 8.0], [4.7, 11.0], [3.3, 13.4], [1.6, 15.2], [0.0, 15.8]]
const DENTRO := [[5.15, -0.8], [5.05, 1.4], [4.85, 4.7], [4.4, 8.0], [3.2, 11.0], [1.3, 13.0], [0.0, 13.6]]

static var _contas: Dictionary = {}  # longe -> [o desenho, o que acende nele]; [] = já virou malha
static var _trava := Mutex.new()

# longe = a versão de quem está a mais de uns 70 m: as mesmas formas, com menos faces.
static func arvore(longe := false) -> ArrayMesh:
	return Mata._guardada("árvore oca %s" % longe, func() -> ArrayMesh:
		_trava.lock()
		var feita: Array = _contas.get(longe, [])
		_contas[longe] = []  # já é malha: ninguém precisa da conta de novo
		_trava.unlock()
		if feita.is_empty():
			feita = _conta(longe)
		return Ferragem._com_brilho(feita[0], feita[1]))

# A conta dos dois troncos, que num celular leva um quarto de segundo. Só a conta: serve fora da linha principal.
static func adiantar() -> void:
	for longe: bool in [false, true]:
		_trava.lock()
		var tem := _contas.has(longe)
		_trava.unlock()
		if tem:
			continue
		_guardar(longe, _conta(longe))

static func _guardar(longe: bool, feita: Array) -> void:
	_trava.lock()
	if not _contas.has(longe):  # a linha principal pode ter passado na frente: a conta que chega atrasada não serve a ninguém
		_contas[longe] = feita
	_trava.unlock()

static func _conta(longe: bool) -> Array:
	var m := Molde.new()
	var aceso := Molde.new()
	_casca(m, FORA, false)
	_casca(m, DENTRO, true)
	_batente(m)
	for i in VEIAS:
		_veia(m, i, longe)
	for c: Array in [[-0.42, 5.0, 0.3, 9.6, 0.74], [0.45, 5.2, -0.26, 10.4, 0.7], [-0.3, 7.6, 0.34, 12.6, 0.62], [0.12, 6.3, -0.4, 13.0, 0.5]]:  # as que se trançam em cima da porta
		var linha := PackedVector3Array()
		var grossa := PackedFloat32Array()
		for k in 7:
			var t := k / 6.0
			var alto: float = lerpf(c[1], c[3], t)
			var a: float = lerpf(c[0], c[2], smoothstep(0.0, 1.0, t))
			linha.append(Vector3(sin(a), 0, cos(a)) * (6.75 - 0.22 * maxf(0.0, alto - 6.5)) + Vector3.UP * alto)
			grossa.append(c[4] * (0.35 + 0.65 * sin(PI * clampf(t * 0.9 + 0.05, 0.0, 1.0))))
		Torno.tubo(m, linha, grossa, 6, [CASCA.darkened(0.05), CASCA], 0.15)
	for b in GALHOS:
		_galhinhos(m, b, longe)
	for q: Array in [[Vector3(0, 19.4, 0), 4.6], [Vector3(2.6, 22.2, -1.4), 3.6], [Vector3(-2.2, 23.0, 0.8), 3.0], [Vector3(0.4, 25.6, -0.4), 2.1]]:
		_tufo(m, q[0], q[1], int(q[1] * 10.0), longe)
	for lado: float in [-1.0, 1.0]:
		_oco(m, aceso, 0.36 * lado, 8.5 - 0.35 * lado, 1.02 - 0.16 * lado)
	_no(m, 1.9, 5.6, 0.7)
	_no(m, -1.5, 9.6, 0.55)
	_no(m, 2.9, 3.4, 0.8)
	if not longe:
		for c: Array in [[Vector3(2.4, 0, 9.9), 0.9], [Vector3(-2.3, 0, 10.6), 0.65], [Vector3(-2.9, 0, 9.8), 1.1], [Vector3(2.2, 0.0, -4.5), 1.3], [Vector3(-3.4, 0.0, -3.5), 1.0]]:
			_cogumelo(m, aceso, c[0], c[1])
		_teia_na_porta(m)
	_teia(m, _galho(0)[2] * 0.5 + _galho(1)[2] * 0.5 + Vector3.DOWN * 1.2, 4.3, 0.45, longe)
	_teia(m, _galho(3)[2] * 0.5 + _galho(4)[2] * 0.5 + Vector3.DOWN * 0.6, 3.4, 3.3, longe)
	for c: Array in [[0, 0.72, 5.2, 0.62], [1, 0.9, 3.4, 0.45], [2, 0.62, 6.6, 0.7], [4, 0.85, 4.4, 0.55], [5, 0.7, 7.4, 0.5], [6, 0.95, 3.0, 0.4]]:
		_pendurado(m, _galho(c[0])[1].lerp(_galho(c[0])[2], c[1]), c[2], c[3])
	return [m, aceso]

static func _acaso(i: int, qual := 0) -> float:
	return Mata.acaso(Vector3(i * 1.7, qual * 3.1, i * 0.37), qual)

# [de onde sai do tronco, a curva, a ponta] do galho b.
static func _galho(b: int) -> Array[Vector3]:
	var a := TAU * b / GALHOS + 0.5 * _acaso(b, 21)
	var pra := Vector3(sin(a), 0, cos(a))
	var lado := Vector3(pra.z, 0, -pra.x) * (2.6 * _acaso(b, 22) - 1.3)
	var longe := 9.5 + 4.0 * _acaso(b, 23)
	return [pra * 2.5 + Vector3.UP * 14.0, pra * 5.6 + lado * 0.4 + Vector3.UP * (16.2 + 1.6 * _acaso(b, 24)), pra * longe + lado + Vector3.UP * (17.4 + 4.2 * _acaso(b, 25))]

static func _veia(m: Molde, i: int, longe: bool) -> void:
	var a := TAU * i / VEIAS + 0.09 * (_acaso(i) - 0.5)
	var raiz := 2.0 + 5.4 * _acaso(i, 1) if i % 2 == 0 else 1.2 + 1.2 * _acaso(i, 1)
	var anda := 0.34 * (_acaso(i, 2) - 0.5)
	var pontos := PackedVector3Array()
	var de_que_lado := 1.0 if wrapf(a + TORCE * 0.2, -PI, PI) >= 0 else -1.0  # da porta, se ela é das da frente
	# [raio, altura, desvio] do fim da raiz ao alto do tronco
	for q: Array in [[7.7 + raiz, -0.75, anda * 1.5], [7.5 + raiz * 0.6, -0.12, anda], [7.35 + raiz * 0.22, 0.5, anda * 0.4], [6.85, 1.7, 0.0], [6.5, 3.6, 0.0], [6.3, 5.8, 0.0], [6.0, 8.4, 0.0], [5.1, 11.0, 0.0], [3.7, 13.1, 0.0]]:
		pontos.append(_na_volta(a + q[2] + TORCE * maxf(q[1], 0.0) / 14.0, q[0], q[1], de_que_lado))
	var b := int(fposmod(a + TORCE - _galho(0)[0].signed_angle_to(Vector3.BACK, Vector3.DOWN), TAU) / TAU * GALHOS + 0.5) % GALHOS
	var g := _galho(b)
	var em_volta := Vector3(cos(i * 2.4), sin(i * 2.4), sin(i * 1.7)) * 0.5
	pontos.append(g[0].lerp(g[1], 0.45) + em_volta)
	pontos.append(g[1] + em_volta * 0.7)
	pontos.append(g[1].lerp(g[2], 0.55) + em_volta * 0.35 + Vector3.UP * 0.35)
	pontos.append(g[2])
	var linha := Torno.curva(pontos, 1 if longe else 2)
	var grossa := PackedFloat32Array([0.1, 0.42, 0.78, 0.98, 0.95, 0.88, 0.84, 0.82, 0.76, 0.62, 0.5, 0.34, 0.08])
	var raios := PackedFloat32Array()
	for k in linha.size():
		var t := k / float(linha.size() - 1) * (grossa.size() - 1)
		raios.append(lerpf(grossa[int(t)], grossa[mini(int(t) + 1, grossa.size() - 1)], t - int(t)) * (0.86 + 0.3 * _acaso(i * 31 + k, 3)))
	var tom := CASCA.lightened(0.07 * _acaso(i, 4)) if i % 3 != 0 else CASCA.darkened(0.1 + 0.06 * _acaso(i, 4))
	Torno.tubo(m, linha, raios, 4 if longe else 6, [tom], 0.12, func(p: Vector3, olha: Vector3, cor: Color) -> Color:
		var na_sombra := cos(atan2(p.x, p.z) - SOMBRA)
		if p.y < 1.5 and olha.y > 0.55 and Mata.acaso(p.snapped(Vector3.ONE * 0.8), 5) < 0.62 or p.y > 0.5 and p.y < 9.5 and na_sombra > 0.72 and Mata.acaso(p.snapped(Vector3.ONE * 1.1), 6) < 0.62 - p.y * 0.05:
			return MUSGO.lerp(cor, 0.25)
		return cor.darkened(clampf(0.16 - p.y * 0.03, 0.0, 0.16)).lerp(Color("#8a6a4c"), clampf(p.y / 40.0, 0.0, 0.3)))

# A veia não passa na frente da porta: abre caminho e se fecha em cima dela, e é isso que faz o arco.
static func _na_volta(a: float, raio: float, alto: float, de_que_lado: float) -> Vector3:
	a = wrapf(a, -PI, PI)
	var livre := asin(clampf((2.9 if alto < 3.0 else 2.2) / raio, 0.0, 1.0)) * (1.0 - smoothstep(4.4, 6.6, alto))
	if absf(a) < 1.2 and a * de_que_lado < livre:
		a = (livre + maxf(0.0, a * de_que_lado) * 0.12) * de_que_lado
	return Vector3(sin(a) * raio, alto, cos(a) * raio)

static func _galhinhos(m: Molde, b: int, longe: bool) -> void:
	var g := _galho(b)
	var pra := (g[2] - g[1]).normalized()
	var ao_lado := pra.cross(Vector3.UP).normalized()
	_tufo(m, g[2] + Vector3.UP * 0.5, 3.1 + 1.2 * _acaso(b, 31), b, longe)
	for q in 3:
		var de := g[1].lerp(g[2], 0.25 + 0.27 * q)
		var ate := de + ao_lado * (2.6 + 1.3 * _acaso(b * 3 + q, 32)) * (1.0 if q % 2 == 0 else -1.0) + pra * 1.6 + Vector3.UP * (1.2 + 1.8 * _acaso(b * 3 + q, 33))
		var linha := Torno.curva(PackedVector3Array([de, de.lerp(ate, 0.5) + Vector3.UP * 0.5, ate]), 2)
		Torno.tubo(m, linha, PackedFloat32Array([0.3, 0.25, 0.19, 0.13, 0.05]), 4, [CASCA.darkened(0.08)])
		_tufo(m, ate, 1.7 + 0.9 * _acaso(b * 3 + q, 34), b * 3 + q, longe)

# Um tufo de folha: camadas que diminuem pra cima, de beira rasgada, e línguas que caem e afinam em volta.
static func _tufo(m: Molde, onde: Vector3, raio: float, qual: int, longe: bool) -> void:
	for c in 2 if longe else 3:
		var r := raio * (1.0 - 0.27 * c)
		var onde_c := onde + Vector3(_acaso(qual, 41 + c) - 0.5, 0, _acaso(qual, 44 + c) - 0.5) * raio * 0.5 + Vector3.UP * raio * 0.4 * c
		var giro := Transform3D(Basis(Vector3.UP, qual * 0.9 + c * 0.5), onde_c)
		Torno.roda(m, [[0.0, -0.16 * r], [0.62 * r, -0.3 * r], [1.0 * r, -0.12 * r], [0.78 * r, 0.2 * r], [0.4 * r, 0.44 * r], [0.0, 0.58 * r]], 7 if longe else 9, [FOLHA[0], FOLHA[0], FOLHA[1 + c % 2], FOLHA[mini(1 + c, 3)], FOLHA[mini(2 + c, 3)]], giro, 0.17)
		if longe:
			continue
		for k in 7:
			var a := k * TAU / 7.0 + qual + c * 0.4
			var pra := Vector3(sin(a), 0, cos(a))
			var cai := r * (0.35 + 0.5 * _acaso(qual * 7 + k, 50 + c))
			var de := onde_c + pra * r * 0.78
			Torno.tubo(m, PackedVector3Array([de + Vector3.UP * 0.08 * r, de + pra * r * 0.3 + Vector3.DOWN * cai * 0.35, de + pra * r * 0.36 + Vector3.DOWN * cai]), PackedFloat32Array([0.24 * r, 0.15 * r, 0.0]), 3, [FOLHA[k % 2], FOLHA[1]])

static func _ponto(raio: float, alto: float, q: int, dentro: bool) -> Vector3:
	var a := TAU * (q - 0.5) / LADOS
	var r := raio * (1.0 + (0.035 if q % 2 == 0 else -0.02) * float(dentro))  # por dentro, a madeira tem canelura
	return Vector3(sin(a) * r, alto, cos(a) * r)

static func _na_porta(q: int, k: int, perfil: Array) -> bool:
	return posmod(q + 1, LADOS) <= 2 and perfil[k][1] <= PORTA_ALTA + 0.01

static func _casca(m: Molde, perfil: Array, dentro: bool) -> void:
	for k in range(1, perfil.size()):
		for q in LADOS:
			if _na_porta(q, k, perfil):
				continue
			var a0 := _ponto(perfil[k - 1][0], perfil[k - 1][1], q, dentro)
			var b0 := _ponto(perfil[k - 1][0], perfil[k - 1][1], q + 1, dentro)
			var a1 := _ponto(perfil[k][0], perfil[k][1], q, dentro)
			var b1 := _ponto(perfil[k][0], perfil[k][1], q + 1, dentro)
			var cor := FUNDA
			if dentro:  # de baixo pra cima escurece: em cima é breu
				cor = Color("#5b4028").lerp(Color("#120c08"), smoothstep(1.0, 9.0, (a0.y + a1.y) / 2.0)).darkened(0.16 if q % 2 == 0 else 0.0)
			if dentro:
				m.triangulo(a0, b0, a1, cor)
				m.triangulo(b0, b1, a1, cor)
			else:
				m.triangulo(a0, a1, b0, cor)
				m.triangulo(b0, a1, b1, cor)

# A grossura da madeira em volta da porta, exatamente nos cantos em que as duas cascas foram cortadas: não sobra fresta.
static func _batente(m: Molde) -> void:
	for k in range(1, 3):
		for lado: Array in [[-1, false], [2, true]]:
			var d0 := _ponto(DENTRO[k - 1][0], DENTRO[k - 1][1], lado[0], true)
			var d1 := _ponto(DENTRO[k][0], DENTRO[k][1], lado[0], true)
			var f0 := _ponto(FORA[k - 1][0] + 0.7, FORA[k - 1][1], lado[0], false)
			var f1 := _ponto(FORA[k][0] + 0.7, FORA[k][1], lado[0], false)
			if lado[1]:
				m.quadro(d0, f0, f1, d1, Color("#4a3422"))
			else:
				m.quadro(f0, d0, d1, f1, Color("#4a3422"))
	for q in range(-1, 2):
		m.quadro(_ponto(DENTRO[2][0], PORTA_ALTA, q, true), _ponto(DENTRO[2][0], PORTA_ALTA, q + 1, true), _ponto(FORA[2][0] + 0.7, PORTA_ALTA, q + 1, false), _ponto(FORA[2][0] + 0.7, PORTA_ALTA, q, false), Color("#33241a"))

# Um buraco na casca, com a beira inchada: lá dentro, bem no fundo, um brilho.
static func _oco(m: Molde, aceso: Molde, a: float, alto: float, raio: float) -> void:
	var pra := Vector3(sin(a), 0, cos(a))
	var onde := Transform3D(Basis.looking_at(-pra, Vector3.UP).rotated(pra, a * 0.8), pra * 6.3 + Vector3.UP * alto)
	var beira := PackedVector3Array()
	for k in 11:
		var g := TAU * k / 10.0
		beira.append(onde * Vector3(cos(g) * raio, sin(g) * raio * 0.72, 0.42 + 0.1 * sin(g * 3.0)))
	var raios := PackedFloat32Array()
	for k in 11:
		raios.append(raio * (0.3 + 0.07 * sin(k * 2.1)))
	Torno.tubo(m, beira, raios, 5, [CASCA.darkened(0.12), CASCA.darkened(0.02)], 0.0)
	var no_fundo := onde.translated_local(Vector3(0, 0, 0.34)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	Torno.roda(m, [[raio * 0.98, 0.0], [raio * 0.5, 0.02], [0.0, 0.03]], 9, [Color("#0d0906")], no_fundo.scaled_local(Vector3(1, 1, 0.75)))
	for k in 2:  # dois pares de olho: quem repara, vê
		Torno.roda(aceso, [[0.0, 0.1], [raio * 0.09, 0.07], [raio * 0.1, 0.0]], 6, [Color("#f2a65a") * 0.55], no_fundo.translated_local(Vector3((k - 0.5) * raio * 0.5, 0.05, raio * 0.06 * (k * 2 - 1))))

# Um nó de madeira: onde já teve galho.
static func _no(m: Molde, a: float, alto: float, raio: float) -> void:
	var pra := Vector3(sin(a), 0, cos(a))
	var onde := Transform3D(Basis.looking_at(-pra, Vector3.UP), pra * 6.7 + Vector3.UP * alto) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	Torno.roda(m, [[raio * 1.25, -0.2], [raio * 1.05, 0.35], [raio * 0.62, 0.5], [raio * 0.4, 0.32], [0.0, 0.26]], 8, [CASCA.darkened(0.06), CASCA.lightened(0.05), CASCA.darkened(0.2), FUNDA], onde, 0.08)

static func _cogumelo(m: Molde, aceso: Molde, onde: Vector3, t: float) -> void:
	Torno.tubo(m, PackedVector3Array([onde + Vector3.DOWN * 0.2, onde + Vector3(0.04, 0.4, 0) * t, onde + Vector3(0.1, 0.85, 0.02) * t]), PackedFloat32Array([0.15 * t, 0.1 * t, 0.1 * t]), 5, [Mata.PE_DE_COGUMELO])
	Torno.roda(aceso, [[0.0, 0.34], [0.22, 0.28], [0.4, 0.1], [0.44, -0.06], [0.0, 0.0]], 7, [Color("#d6fff4") * 0.6, Mata.LUZ * 0.6, Mata.LUZ * 0.5, Color("#2a8f86") * 0.5], Transform3D(Basis(Vector3.BACK, -0.15).scaled(Vector3.ONE * t), onde + Vector3(0.1, 0.85, 0.02) * t), 0.05)

# A teia velha que ainda tapa o alto da porta, rasgada.
static func _teia_na_porta(m: Molde) -> void:
	var canto := Vector3(-1.55, 4.55, 6.1)
	var pontas := [Vector3(1.5, 4.5, 6.1), Vector3(0.9, 3.7, 6.15), Vector3(0.1, 3.1, 6.2), Vector3(-0.8, 2.6, 6.2), Vector3(-1.6, 2.2, 6.2)]
	for p: Vector3 in pontas:
		Torno.fio(m, Torno.barriga(canto, p, 0.08, 4), 0.022, Mata.SEDA)
	for v in range(1, 5):
		for k in pontas.size() - 1:
			if (v * 3 + k) % 5 == 0:
				continue
			var a := canto.lerp(pontas[k], v / 4.4)
			var b := canto.lerp(pontas[k + 1], v / 4.4)
			Torno.fio(m, Torno.barriga(a, b, 0.05, 2), 0.016, Mata.SEDA)

# A grande, entre dois galhos: de pé, olhando pra `a`.
static func _teia(m: Molde, meio: Vector3, raio: float, a: float, longe: bool) -> void:
	var base := Basis(Vector3.UP, a)
	var raios := 9
	var grosso := 0.075 if longe else 0.045
	var pontas: Array[Vector3] = []
	for k in raios:
		var g := TAU * k / raios + 0.2 * _acaso(k, 61)
		pontas.append(meio + base * Vector3(cos(g), sin(g) * 0.9, 0) * raio * (0.85 + 0.35 * _acaso(k, 62)))
		Torno.fio(m, Torno.barriga(meio, pontas[k], 0.12, 1 if longe else 3), grosso, Mata.SEDA)
	for v in range(1, 4 if longe else 7):
		var t := v / (3.4 if longe else 6.4)
		for k in raios:
			if (k * 5 + v * 3) % 11 == 0:  # um rasgo aqui e ali
				continue
			var p := meio.lerp(pontas[k], t)
			var q := meio.lerp(pontas[(k + 1) % raios], t)
			Torno.fio(m, PackedVector3Array([p, (p + q) / 2.0 + (meio - (p + q) / 2.0) * 0.12, q]), grosso * 0.8, Mata.SEDA)

static func _pendurado(m: Molde, de: Vector3, fio: float, gordo: float) -> void:
	Torno.fio(m, PackedVector3Array([de, de + Vector3.DOWN * fio]), 0.05, Mata.SEDA)
	Torno.roda(m, [[0.0, 0.1], [gordo * 0.55, -gordo * 0.5], [gordo, -gordo * 1.7], [gordo * 0.8, -gordo * 2.8], [gordo * 0.3, -gordo * 3.7], [0.0, -gordo * 4.1]], 7, [Color("#e6e1d4"), Color("#f1ede2"), Color("#dcd6c8"), Color("#cfc8b8")], Transform3D(Basis(Vector3.BACK, 0.08), de + Vector3.DOWN * fio), 0.08)
