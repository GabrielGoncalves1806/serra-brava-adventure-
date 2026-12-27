extends RefCounted
class_name Mata
# O desenho do que é da árvore oca: a raiz que forra as salas e emoldura os vãos, o cogumelo que ilumina, a teia e o casulo. Tudo em curva, afunilando, de faces retas.

const CASCA := [Color("#8a5f3c"), Color("#7a5233"), Color("#96693f"), Color("#6d482c")]
const MUSGO := Color("#6f8a3c")
const SEDA := Color("#ebe8f2")
const LUZ := Color("#5ff0d0")
const PE_DE_COGUMELO := Color("#e8dcc6")

static var _prontas: Dictionary = {}

static func _guardada(chave: String, fazer: Callable) -> ArrayMesh:
	if not _prontas.has(chave):
		_prontas[chave] = fazer.call()
	return _prontas[chave]

# Um número entre 0 e 1 que sai do lugar: sempre o mesmo.
static func acaso(p: Vector3, qual := 0) -> float:
	return fposmod(sin(p.x * 12.9898 + p.z * 78.233 + p.y * 37.719 + qual * 11.13) * 43758.5453, 1.0)

static func _cor(p: Vector3) -> Color:
	return MUSGO if acaso(p, 9) < 0.07 else CASCA[int(acaso(p, 8) * CASCA.size()) % CASCA.size()]

# A raiz que corre pelas paredes de uma sala, no pé e lá em cima, e as que descem de uma pra outra. celulas = Vector2i -> chão (y do mundo); vaos = as células das portas, onde a parede se abre. Contada de `canto`.
static func forro(celulas: Dictionary, vaos: Dictionary, alto: float, canto: Vector3) -> Molde:
	var m := Molde.new()
	for linha: PackedVector3Array in beiradas(celulas, vaos):
		if linha.size() < 3:
			continue
		# do pé ao teto, umas por cima das outras, cada uma ondulando do seu jeito: a terra só aparece nas frestas
		var andares := maxi(2, int(alto / 2.1))
		for andar in andares + 1:
			var pontos := PackedVector3Array()
			var raios := PackedFloat32Array()
			var cores := []
			for k in linha.size():
				var p := linha[k]
				var ponta := minf(k, linha.size() - 1 - k) / 2.0
				var q := Vector3(p.x, andar * 7.0, p.z)
				var sobe := 0.18 + 0.16 * acaso(q, 1) if andar == 0 else lerpf(0.0, alto, (andar - 0.12) / float(andares)) + (1.1 + alto * 0.12) * (acaso(q.snapped(Vector3(3, 1, 3)), 2) - 0.5)
				pontos.append(p + Vector3.UP * minf(sobe, alto - 0.15) + _pra_dentro(linha, k) * 0.1 - canto)
				raios.append((0.3 + 0.32 * acaso(q, 3)) * clampf(0.35 + ponta * 0.4, 0.0, 1.0) * (1.25 if andar in [0, andares] else 0.8))
				cores.append(_cor(q))
			Torno.tubo(m, pontos, raios, 5, cores, 0.35)
		# as que descem: saem do teto grossas, encostam na parede e viram pé de raiz no chão
		var k := 1
		while k < linha.size() - 1:
			var p := linha[k] - canto + _pra_dentro(linha, k) * 0.22
			var ao_lado := (linha[k + 1] - linha[k - 1]).normalized()
			var torto := (acaso(linha[k], 5) - 0.5) * (2.4 + maxf(0.0, alto - 5.0) * 0.7)
			var grossa := 0.34 + 0.34 * acaso(linha[k], 6)
			var desce := Torno.curva(PackedVector3Array([p - ao_lado * torto * 0.4 + Vector3.UP * (alto + 0.2), p + ao_lado * torto * 0.5 + Vector3.UP * alto * 0.6, p + ao_lado * torto * 0.2 + Vector3.UP * 0.8, p + ao_lado * (torto * 0.3 + 0.7 * signf(torto)) + _pra_dentro(linha, k) * 0.5 + Vector3.UP * 0.05]), 2)
			var raios := PackedFloat32Array()
			for q in desce.size():
				raios.append(lerpf(grossa, 0.07, pow(q / float(desce.size() - 1), 1.8)))
			Torno.tubo(m, desce, raios, 5, [_cor(linha[k]), _cor(linha[k] + Vector3.ONE), _cor(linha[k] + Vector3.ONE * 2.0)], 0.4)
			k += 2 + int(acaso(linha[k], 7) * 3.0) + (2 if alto > 8.0 else 0)  # parede alta com raiz demais em pé vira andaime
	return m

# Pra que lado fica a sala, no ponto k da linha da parede.
static func _pra_dentro(linha: PackedVector3Array, k: int) -> Vector3:
	var ao_lado := (linha[mini(k + 1, linha.size() - 1)] - linha[maxi(k - 1, 0)]) * Vector3(1, 0, 1)
	return Vector3(-ao_lado.z, 0, ao_lado.x).normalized()

# As linhas da parede de uma sala, cada uma de um vão ao outro, alisadas e meio passo pra dentro. Em metros do mundo, no chão.
static func beiradas(celulas: Dictionary, vaos: Dictionary) -> Array[PackedVector3Array]:
	var segue := {}  # canto de célula -> [o próximo, chão]: a sala fica à direita de quem anda
	for c: Vector2i in celulas:
		for l: Array in [[Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 1)], [Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 1)], [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, 0)]]:
			if not celulas.has(c + l[0]) and not vaos.has(c + l[0]):
				segue.get_or_add(c + l[1], []).append([c + l[2], celulas[c]])
	var linhas: Array[PackedVector3Array] = []
	var chegam := {}
	for a: Vector2i in segue:
		for b: Array in segue[a]:
			chegam[b[0]] = true
	var comecos := segue.keys().filter(func(a: Vector2i) -> bool: return not chegam.has(a))
	while not segue.is_empty():
		var a: Vector2i = comecos.pop_back() if not comecos.is_empty() else segue.keys()[0]
		var cantos := PackedVector3Array()
		while segue.has(a):
			var b: Array = segue[a].pop_back()
			if segue[a].is_empty():
				segue.erase(a)
			cantos.append(Vector3((a.x + b[0].x) / 2.0, b[1], (a.y + b[0].y) / 2.0))  # o meio de cada lado: já tira metade da escadinha
			a = b[0]
		for vez in 2:
			var lisa := PackedVector3Array([cantos[0]])
			for k in range(1, cantos.size() - 1):
				lisa.append((cantos[k - 1] + cantos[k] * 2.0 + cantos[k + 1]) / 4.0)
			lisa.append(cantos[cantos.size() - 1])
			cantos = lisa
		var rala := PackedVector3Array()
		for k in range(0, cantos.size(), 2):
			rala.append(cantos[k])
		if cantos.size() % 2 == 0:
			rala.append(cantos[cantos.size() - 1])
		linhas.append(rala)
	return linhas

# A moldura de um vão: duas raízes que sobem do chão e se trançam em cima. Largura e altura do vão, olhando pro z; y 0 = o chão.
static func arco(largo: int, alto: int) -> ArrayMesh:
	return _guardada("arco %d %d" % [largo, alto], func() -> ArrayMesh:
		var m := Molde.new()
		var x := largo / 2.0 + 0.12
		for lado: float in [-1.0, 1.0]:
			var sobe := PackedVector3Array([Vector3(lado * (x + 0.75), 0.02, 0.25 * lado), Vector3(lado * (x + 0.18), 0.35, 0.08), Vector3(lado * (x + 0.05), alto * 0.55, -0.05 * lado), Vector3(lado * (x - 0.25), alto - 0.25, 0.1 * lado), Vector3(-lado * x * 0.35, alto + 0.12, -0.16 * lado), Vector3(-lado * (x + 0.35), alto + 0.35, 0.1)])
			var curva := Torno.curva(sobe, 3)
			var raios := PackedFloat32Array()
			for k in curva.size():
				raios.append(lerpf(0.36 if largo < 4 else 0.5, 0.12, pow(k / float(curva.size() - 1), 1.3)))
			Torno.tubo(m, curva, raios, 5, [CASCA[0], CASCA[2], CASCA[1], CASCA[0], CASCA[3]], 0.3)
		return m.malha_que_some())

# Pé torto, chapéu redondo que brilha, e dois pequenos do lado.
static func cogumelo() -> ArrayMesh:
	return _guardada("cogumelo", func() -> ArrayMesh:
		var m := Molde.new()
		var aceso := Molde.new()
		for c: Array in [[Vector3.ZERO, 1.0, 0.1], [Vector3(0.34, 0, 0.16), 0.5, -0.22], [Vector3(-0.24, 0, 0.27), 0.38, 0.25]]:
			var t: float = c[1]
			var topo: Vector3 = c[0] + Vector3(c[2], 1.02, c[2] * 0.4) * t
			Torno.tubo(m, Torno.curva(PackedVector3Array([c[0], c[0] + Vector3(-c[2] * 0.7, 0.45, 0) * t, topo]), 2), PackedFloat32Array([0.17 * t, 0.12 * t, 0.1 * t, 0.095 * t, 0.12 * t]), 6, [PE_DE_COGUMELO])
			var chapeu := Transform3D(Basis(Vector3.BACK, -c[2] * 1.2), topo)
			Torno.roda(aceso, [[0.0, 0.42 * t], [0.24 * t, 0.36 * t], [0.44 * t, 0.17 * t], [0.5 * t, -0.03 * t]], 8, [Color("#d6fff4") * 0.62, LUZ * 0.62, Color("#39c9b0") * 0.6], chapeu, 0.04)
			Torno.roda(aceso, [[0.5 * t, -0.03 * t], [0.3 * t, 0.03 * t], [0.0, 0.06 * t]], 8, [Color("#2a8f86") * 0.6, Color("#c8fff0") * 0.6], chapeu)
			for q in 4:
				var a := q * 1.7 + t
				Torno.roda(aceso, [[0.0, 0.05], [0.05, 0.02], [0.055, -0.03]], 5, [Color("#f4fffb") * 0.7], chapeu * Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), -0.75), Vector3(cos(a) * 0.29, 0.33, sin(a) * 0.29) * t).scaled_local(Vector3.ONE * t))
		return Ferragem._com_brilho(m, aceso))

# Teia de roda, de pé, no vão de 3 x 3 (ou do tamanho dado): raios da borda até o meio, e voltas com barriga.
static func teia(largo: float, alto: float) -> ArrayMesh:
	return _guardada("teia %.1f %.1f" % [largo, alto], func() -> ArrayMesh:
		var m := Molde.new()
		var meio := Vector3(0.12, alto * 0.52, 0)
		var pontas: Array[Vector3] = []
		for k in 11:
			var a := k * TAU / 11.0 + 0.12 * sin(k * 2.3)
			var d := Vector3(cos(a), sin(a), 0)
			var ate := minf(largo / 2.0 / maxf(absf(d.x), 0.01), alto / 2.0 / maxf(absf(d.y), 0.01))
			pontas.append(Vector3(0, alto / 2.0, 0) + d * ate)
			Torno.fio(m, Torno.barriga(meio, pontas[k], 0.05, 3), 0.024, SEDA)
		for v in range(1, 6):
			var t := pow(v / 5.4, 0.85)
			for k in pontas.size():
				var a := meio.lerp(pontas[k], t)
				var b := meio.lerp(pontas[(k + 1) % pontas.size()], t)
				var puxa := (meio - (a + b) / 2.0).normalized() * a.distance_to(b) * 0.16
				Torno.fio(m, PackedVector3Array([a, (a + b) / 2.0 + puxa + Vector3(0, 0, 0.03 * (v % 2)), b]), 0.017, SEDA)
		return m.malha())

# Casulo deitado no z, enrolado em fio, com `comprido` m de ponta a ponta. O meio dele fica no zero.
static func casulo(comprido: float, gordo: float) -> ArrayMesh:
	return _guardada("casulo %.1f %.1f" % [comprido, gordo], func() -> ArrayMesh:
		var m := Molde.new()
		var perfil := []
		for k in 9:
			var t := k / 8.0
			perfil.append([gordo * pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.7) * (1.0 - 0.18 * t), (t - 0.5) * comprido])
		perfil[0][0] = 0.0
		perfil[8][0] = 0.0
		var deitado := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		Torno.roda(m, perfil, 9, [Color("#f1ede2"), Color("#e2ddd0"), Color("#efeadd"), Color("#d8d2c4"), Color("#ece7da")], deitado, 0.05)
		var volta := PackedVector3Array()  # o fio que dá voltas em cima
		for k in 40:
			var t := 0.06 + 0.88 * k / 39.0
			var r := gordo * pow(sin(PI * (t * 0.92 + 0.04)), 0.7) * (1.0 - 0.18 * t) * 1.02
			volta.append(Vector3(cos(k * 0.95) * r, sin(k * 0.95) * r, (t - 0.5) * comprido))
		Torno.fio(m, volta, 0.03 * maxf(gordo, 0.5), Color("#c9c2b2"))
		return m.malha())

# O do enigma: um só, gordo, cada número com a sua cor e a sua altura. Apagado, a cor é só uma lembrança.
static func cogumelo_da_ordem(numero: int, aceso: bool) -> ArrayMesh:
	return _guardada("ordem %d %s" % [numero, aceso], func() -> ArrayMesh:
		var m := Molde.new()
		var chapeu := Molde.new()
		var cor: Color = CogumeloDaOrdem.COR[numero % CogumeloDaOrdem.COR.size()]
		var fraca := cor.lerp(Color("#3a3f3c"), 0.72)
		var alto := 0.62 + 0.13 * ((numero * 2) % 5)
		var topo := Vector3(0.06, alto, 0.03)
		Torno.tubo(m, Torno.curva(PackedVector3Array([Vector3.ZERO, Vector3(-0.07, alto * 0.5, 0), topo]), 2), PackedFloat32Array([0.24, 0.18, 0.15, 0.14, 0.17]), 7, [PE_DE_COGUMELO])
		var onde := Transform3D(Basis(Vector3.BACK, -0.1), topo)
		var de_cima: Array = [cor.lightened(0.45) * 0.62, cor * 0.62, cor.darkened(0.12) * 0.62] if aceso else [fraca.lightened(0.12), fraca, fraca.darkened(0.15)]
		Torno.roda(chapeu, [[0.0, 0.4], [0.27, 0.34], [0.48, 0.14], [0.53, -0.06]], 8, de_cima, onde, 0.04)
		Torno.roda(chapeu, [[0.53, -0.06], [0.3, 0.0], [0.0, 0.02]], 8, [de_cima[2]], onde)
		for q in 5:
			var a := q * 1.35 + numero
			Torno.roda(chapeu, [[0.0, 0.05], [0.06, 0.02], [0.065, -0.03]], 5, [Color("#fffbe8") * (0.62 if aceso else 0.55)], onde * Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), -0.75), Vector3(cos(a) * 0.32, 0.3, sin(a) * 0.32)))
		if aceso:
			return Ferragem._com_brilho(m, chapeu)
		m.somar(chapeu)
		return m.malha())

# Um toco de raiz com o fio enrolado.
static func no_do_fio() -> ArrayMesh:
	return _guardada("no do fio", func() -> ArrayMesh:
		var m := Molde.new()
		Torno.tubo(m, Torno.curva(PackedVector3Array([Vector3(0.1, 0, 0.05), Vector3(-0.05, 0.4, 0), Vector3(0.05, 0.8, -0.04), Vector3(0.26, 1.12, 0.06)]), 2), PackedFloat32Array([0.32, 0.25, 0.21, 0.19, 0.17, 0.12, 0.05]), 6, [CASCA[0], CASCA[1], CASCA[2]])
		for lado: float in [-1.0, 1.0]:
			Torno.tubo(m, PackedVector3Array([Vector3(0, 0.22, 0), Vector3(0.3 * lado, 0.08, 0.16), Vector3(0.52 * lado, 0.01, 0.3 * lado)]), PackedFloat32Array([0.16, 0.1, 0.03]), 5, [CASCA[3], CASCA[1]])
		var volta := PackedVector3Array()
		for k in 22:
			volta.append(Vector3(cos(k * 0.9) * 0.27, 0.58 + k * 0.014, sin(k * 0.9) * 0.27))
		Torno.fio(m, volta, 0.045, SEDA)
		return m.malha())

# Três fios trançados que somem no escuro do teto, com um laço pra pôr o pé.
static func fio_que_sobe() -> ArrayMesh:
	return _guardada("fio que sobe", func() -> ArrayMesh:
		var m := Molde.new()
		for q in 3:
			var linha := PackedVector3Array()
			for k in 13:
				var a := k * 0.9 + q * TAU / 3.0
				linha.append(Vector3(cos(a) * 0.07, 0.45 + k * 0.5, sin(a) * 0.07))
			Torno.fio(m, linha, 0.035, SEDA)
		var laco := PackedVector3Array()
		for k in 10:
			laco.append(Vector3(sin(k * TAU / 9.0) * 0.2, 0.3 - cos(k * TAU / 9.0) * 0.2, 0))
		Torno.fio(m, laco, 0.045, SEDA)
		return m.malha())

# O toco em que se amarra um cabo da teia da rainha: raiz baixa e grossa, com um gancho na ponta.
static func toco() -> ArrayMesh:
	return _guardada("toco", func() -> ArrayMesh:
		var m := Molde.new()
		Torno.tubo(m, Torno.curva(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.05, 0.4, 0.02), Vector3(-0.03, 0.8, 0), Vector3(0.12, 1.12, 0.05), Vector3(0.36, 1.2, 0.1)]), 2), PackedFloat32Array([0.42, 0.34, 0.27, 0.24, 0.23, 0.2, 0.15, 0.1, 0.04]), 7, [CASCA[0], CASCA[1], CASCA[2], CASCA[0]], 0.12)
		for k in 5:
			var a := k * TAU / 5.0 + 0.3
			var pra := Vector3(cos(a), 0, sin(a))
			Torno.tubo(m, Torno.curva(PackedVector3Array([pra * 0.16 + Vector3(0, 0.36, 0), pra * 0.5 + Vector3(0, 0.12, 0), pra * 0.86 + Vector3(0, -0.04, 0)]), 2), PackedFloat32Array([0.17, 0.15, 0.11, 0.07, 0.02]), 5, [CASCA[k % 4], CASCA[1]])
		return m.malha())

# O cabo enrolado no toco, com o brilho do nó dele por dentro.
static func laco_do_cabo() -> ArrayMesh:
	return _guardada("laco do cabo", func() -> ArrayMesh:
		var m := Molde.new()
		var aceso := Molde.new()
		var volta := PackedVector3Array()
		for k in 34:
			volta.append(Vector3(cos(k * 0.85) * 0.31, 0.62 + k * 0.011, sin(k * 0.85) * 0.31))
		Torno.fio(m, volta, 0.055, SEDA)
		Torno.roda(aceso, [[0.27, 0.62], [0.305, 0.72], [0.305, 0.88], [0.27, 0.98]], 8, [TeiaDaRainha.NO * 0.7, TeiaDaRainha.NO * 0.85, TeiaDaRainha.NO * 0.7])
		return Ferragem._com_brilho(m, aceso))

# O que sobra do casulo que se abriu.
static func casca_de_ovo() -> ArrayMesh:
	return _guardada("casca de ovo", func() -> ArrayMesh:
		var m := Molde.new()
		Torno.roda(m, [[0.26, 0.0], [0.42, 0.18], [0.45, 0.34]], 9, [Color("#d8d2c4"), Color("#ece7da")], Transform3D(), 0.12)
		for k in 9:
			var a := (k + 0.5) * TAU / 9.0
			var pra := Vector3(cos(a), 0, sin(a))
			var de_lado := Vector3(-pra.z, 0, pra.x) * 0.13
			var ponta := pra * (0.5 + 0.08 * (k % 3)) + Vector3.UP * (0.46 + 0.14 * ((k * 2) % 3))
			for vira: float in [1.0, -1.0]:
				m.triangulo(pra * 0.44 + Vector3.UP * 0.33 - de_lado * vira, ponta, pra * 0.44 + Vector3.UP * 0.33 + de_lado * vira, Color("#e2ddd0") if vira > 0 else Color("#b9b2a2"))
		return m.malha())

# Teia espalhada no chão, com 1 m de raio: onde o cuspe caiu, e no pé de quem ficou preso.
static func teia_no_chao() -> ArrayMesh:
	return _guardada("teia no chao", func() -> ArrayMesh:
		var m := Molde.new()
		var pontas: Array[Vector3] = []
		for k in 9:
			var a := k * TAU / 9.0 + 0.2 * sin(k * 2.7)
			pontas.append(Vector3(cos(a), 0, sin(a)) * (0.85 + 0.25 * sin(k * 4.1)) + Vector3.UP * 0.02)
			Torno.fio(m, PackedVector3Array([Vector3(0, 0.1, 0), pontas[k] * 0.5 + Vector3.UP * 0.05, pontas[k]]), 0.035, SEDA)
		for v: float in [0.35, 0.62, 0.86]:
			for k in 9:
				var a := pontas[k] * v
				var b := pontas[(k + 1) % 9] * v
				Torno.fio(m, PackedVector3Array([a + Vector3.UP * 0.05, (a + b) * 0.46 + Vector3.UP * 0.05, b + Vector3.UP * 0.05]), 0.026, SEDA)
		return m.malha())

# Fio dando voltas num bicho, no tamanho de uma bola de 1 m de raio: quem usa estica pro tamanho dele.
static func enrolado() -> ArrayMesh:
	return _guardada("enrolado", func() -> ArrayMesh:
		var m := Molde.new()
		for q in 2:
			var volta := PackedVector3Array()
			for k in 46:
				var y := lerpf(-0.92, 0.9, k / 45.0)
				var r := sqrt(maxf(0.04, 1.0 - y * y)) * 1.04
				var a := k * 0.95 * (1.0 if q == 0 else -1.0) + q
				volta.append(Vector3(cos(a) * r, y + 0.12 * sin(a * 2.0 + q), sin(a) * r))
			Torno.fio(m, volta, 0.045, SEDA)
		return m.malha())

# A bola que ela cospe.
static func novelo() -> ArrayMesh:
	return _guardada("novelo", func() -> ArrayMesh:
		var m := Molde.new()
		Torno.roda(m, [[0.0, 0.26], [0.19, 0.17], [0.27, 0.0], [0.19, -0.17], [0.0, -0.26]], 8, [Color("#f1ede2"), Color("#e2ddd0")], Transform3D(), 0.1)
		for k in 6:
			var a := k * TAU / 6.0
			Torno.fio(m, PackedVector3Array([Vector3(cos(a) * 0.2, sin(a) * 0.2, 0), Vector3(cos(a) * 0.26, sin(a) * 0.26, -0.4), Vector3(cos(a) * 0.1, sin(a) * 0.1, -0.8)]), 0.03, SEDA)
		return m.malha())

static var _brasa: StandardMaterial3D

# Teia pegando fogo: tudo laranja, sem depender de luz.
static func brasa() -> StandardMaterial3D:
	if _brasa == null:
		_brasa = StandardMaterial3D.new()
		_brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_brasa.albedo_color = Color(2.4, 1.05, 0.25)
	return _brasa
