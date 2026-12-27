extends Node3D
class_name Bichinhos
# Borboleta de dia e vagalume de noite, em volta de quem joga: só vida, e dá pra pegar. Não são da Fauna: não ocupam lugar, não apanham e não vão pro save.
# Cada espécie é um desenho só. Quem mexe neles é o _process, com uma conta curta por bichinho.

enum { BORBOLETA, VAGALUME }
const ITEM: Array[StringName] = [&"borboleta", &"vagalume"]
const NOME := ["borboleta", "vagalume"]
const QUANTOS := [7, 34]
const NASCE := [[4.0, 17.0], [2.5, 12.0]]   # m de quem joga: o vagalume é pequeno, e de longe ninguém vê
const SOME_A := [24.0, 16.0]
const NA_VISTA := 0.6           # rad pros dois lados do olhar
const RASO := 3                 # blocos de água
const CHEGAM := [1, 3]          # de cada vez que se olha: quem anda à noite não sai de perto deles
const BIOMAS := [[Terreno.Bioma.CAMPO, Terreno.Bioma.MATA, Terreno.Bioma.OUTONO], [Terreno.Bioma.CAMPO, Terreno.Bioma.MATA, Terreno.Bioma.PANTANO, Terreno.Bioma.OUTONO]]
const HORA := [Vector2(0.03, 0.60), Vector2(0.62, 0.97)]   # do dia, de Relogio.fracao(): em que cada uma aparece
const ALTURA := [Vector2(0.5, 1.7), Vector2(0.4, 2.0)]     # m do chão
const VOA := [1.5, 0.55]        # m/s
const CORES := [Color("#ff9a3c"), Color("#5aa9ff"), Color("#ffe25c"), Color("#ff8fb0"), Color("#ffffff")]
const DO_VAGALUME := Color("#d8ff5a")
const FUNDO := 3.0              # m de terra em cima: lá dentro não tem
const ALCANCA := 1.9            # m da mão
const NA_FRENTE := 0.55         # cosseno: tem que estar olhando pra ela
const EM_BRIGA := 13.0          # m: com bicho bravo por perto a mão não vai atrás de borboleta
const ESPANTA := 2.6            # m: quem chega correndo espanta a borboleta
const CORRENDO := 5.0           # m/s
const CHEGA_S := 1.2            # crescendo ao aparecer, e encolhendo ao sumir

class Um:
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var pra := Vector3.ZERO
	var chao := 0.0
	var pensa := 0.0
	var pousada := 0.0     # s que ainda fica no chão
	var fase := 0.0
	var tam := 0.0         # 0 a 1
	var vai := false       # indo embora
	var cor := Color.WHITE
	var giro := 0.0

# O que a mão alcança agora: o que a Interacao recebe.
class NaMao extends Node3D:
	var qual := -1
	var um: Um
	var dono: Bichinhos
	func texto_acao() -> String:
		return "Pegar " + NOME[qual] if um != null else ""
	func interagir(quem: Jogador) -> void:
		dono.pegar(quem)

var sorte := RandomNumberGenerator.new()
var _mundo: Mundo
var _todos: Array = [[], []]    # um Array de Um por espécie
var _desenho: Array[MultiMeshInstance3D] = []
var _mao := NaMao.new()
var _olha_em := 0.0
var _t := 0.0
var _era := Vector3.INF        # onde a pessoa estava no quadro passado

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	_mao.dono = self
	_mao.add_to_group("interagivel")
	add_child(_mao)
	for qual in 2:
		var g := MultiMeshInstance3D.new()
		g.multimesh = MultiMesh.new()
		g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		g.multimesh.use_colors = true
		g.multimesh.use_custom_data = true
		g.multimesh.mesh = _asas() if qual == BORBOLETA else _ponto()
		g.multimesh.instance_count = QUANTOS[qual]
		g.multimesh.visible_instance_count = 0
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.custom_aabb = AABB(Vector3(-2000, -100, -2000), Vector3(4000, 400, 4000))  # anda com quem joga
		add_child(g)
		_desenho.append(g)

func quantos(qual: int) -> int:
	return _todos[qual].size()

func _process(dt: float) -> void:
	var j := Jogo.jogador
	if j == null or j.corpo == null:
		return
	_t += dt
	_olha_em -= dt
	if _olha_em <= 0.0:
		_olha_em = 0.5
		_chamar(j.corpo.position)
	var correndo := _era != Vector3.INF and Fauna._distancia(j.corpo.position, _era) > CORRENDO * dt
	_era = j.corpo.position
	for qual in 2:
		var lista: Array = _todos[qual]
		for i in range(lista.size() - 1, -1, -1):
			var u: Um = lista[i]
			u.tam = move_toward(u.tam, 0.0 if u.vai else 1.0, dt / CHEGA_S)
			if u.vai and u.tam <= 0.0:
				lista.remove_at(i)
				continue
			_voar(u, qual, j.corpo.position, correndo, dt)
		_desenhar(qual)

# De meio em meio segundo: quem ficou longe ou perdeu a hora vai embora, e chega um novo.
func _chamar(eu: Vector3) -> void:
	var dentro := _mundo.fundo(eu + Vector3.UP) > FUNDO
	var frente := Jogo.jogador.camera_rig.direcao(Vector2(0, -1))
	for qual in 2:
		var hora: Vector2 = HORA[qual]
		var e_hora := Relogio.fracao() >= hora.x and Relogio.fracao() < hora.y and not dentro
		for u: Um in _todos[qual]:
			u.vai = u.vai or not e_hora or Fauna._distancia(u.p, eu) > SOME_A[qual]
		for vez in CHEGAM[qual]:
			if not e_hora or _todos[qual].size() >= QUANTOS[qual]:
				break
			# de cada três vagalumes, um chega na frente de quem olha
			var pra: float = atan2(frente.z, frente.x) + sorte.randf_range(-NA_VISTA, NA_VISTA) if qual == VAGALUME and vez == 0 else INF
			var p: Variant = _canto(qual, eu, NASCE[qual][0], NASCE[qual][1], pra)
			if p != null:
				var u := Um.new()
				u.p = p
				u.pra = p
				u.chao = _chao(floori(p.x), floori(p.z))
				u.fase = sorte.randf() * TAU
				u.giro = sorte.randf() * TAU
				u.cor = CORES[sorte.randi() % CORES.size()] if qual == BORBOLETA else DO_VAGALUME
				_todos[qual].append(u)

# Onde se pisa, ou a flor da água.
func _chao(x: int, z: int) -> int:
	var y := _mundo.altura(x, z)
	for sobe in RASO + 1:
		if _mundo.agua(Vector3i(x, y, z)) == 0:
			break
		y += 1
	return y

# Um ponto no ar, em cima de grama, fora de casa e de pedra; o vagalume também voa em cima de água rasa. null se não achou desta vez.
# pra = o rumo dele, em rad; INF = qualquer um.
func _canto(qual: int, meio: Vector3, de: float, ate: float, pra := INF) -> Variant:
	for vez in 4:
		var a := sorte.randf() * TAU if pra == INF else pra
		var r := sorte.randf_range(de, ate)
		var x := meio.x + cos(a) * r
		var z := meio.z + sin(a) * r
		var c := Vector3i(floori(x), 0, floori(z))
		if not Mundo.dentro(c):
			continue
		c.y = _mundo.altura(c.x, c.z)
		var molhado := _mundo.agua(c) > 0
		if qual == VAGALUME and molhado:
			c.y = _chao(c.x, c.z)
			molhado = _mundo.agua(c) > 0   # fundo demais: é mar
		elif not _mundo.bloco(c + Vector3i.DOWN) in Relva.COM_MATO:
			continue
		if molhado or absf(c.y - meio.y) > 8.0 or not _mundo.bioma(Vector3(c)) in BIOMAS[qual]:
			continue
		var p := Vector3(x, c.y + sorte.randf_range(ALTURA[qual].x, ALTURA[qual].y), z)
		if not _mundo.barra(Vector3i(p.floor())):
			return p
	return null

func _voar(u: Um, qual: int, eu: Vector3, correndo: bool, dt: float) -> void:
	u.pensa -= dt
	if qual == BORBOLETA and correndo and u.p.distance_to(eu + Vector3.UP) < ESPANTA:
		u.pousada = 0.0
		u.pra = u.p + (Vector3(u.p.x - eu.x, 0, u.p.z - eu.z).normalized() * 4.0 + Vector3.UP * 1.2)
		u.pensa = 1.5
	if u.pousada > 0.0:
		u.pousada -= dt
		u.v = Vector3.ZERO
		return
	if u.pensa <= 0.0 or u.p.distance_to(u.pra) < 0.25:
		if qual == BORBOLETA and u.pra.y - u.chao < 0.2 and u.p.y - u.chao < 0.45:   # chegou na flor
			u.pousada = sorte.randf_range(2.5, 7.0)
			u.pra = u.p + Vector3.UP * 0.8
			return
		var novo: Variant = _canto(qual, u.p, 1.0, 4.5)
		if novo != null and Atencao.ve_daqui(_mundo, u.p, novo):
			u.pra = novo
			u.chao = _chao(floori(u.pra.x), floori(u.pra.z))
			if qual == BORBOLETA and sorte.randf() < 0.3:
				u.pra.y = u.chao + 0.12
		u.pensa = sorte.randf_range(1.5, 4.0)
	var quer: Vector3 = (u.pra - u.p).limit_length(1.0) * VOA[qual]
	u.v = u.v.lerp(quer, 1.0 - exp(-3.0 * dt))
	u.p += u.v * dt
	if u.v.length() > 0.2:
		u.giro = lerp_angle(u.giro, atan2(u.v.x, u.v.z), 1.0 - exp(-5.0 * dt))

# O sobe e desce do voo é só do desenho: a conta de quem alcança usa o mesmo ponto.
func onde(u: Um, qual: int) -> Vector3:
	if u.pousada > 0.0:
		return u.p
	return u.p + Vector3(sin(_t * 2.1 + u.fase) * 0.10, sin(_t * (5.2 if qual == BORBOLETA else 1.3) + u.fase * 3.0) * 0.12, cos(_t * 1.7 + u.fase) * 0.10)

static func asa(t: float, fase: float, pousada: bool) -> float:
	return 0.75 + 0.6 * sin(t * 2.2 + fase) if pousada else 0.30 + 0.95 * sin(t * 24.0 + fase * 5.0)

# Acende e apaga devagar, cada um no seu tempo, e nunca todos de uma vez.
static func luz(t: float, fase: float) -> float:
	return smoothstep(-0.55, 0.45, sin(t * (1.1 + 0.25 * sin(fase * 7.0)) + fase * 4.0))

func _desenhar(qual: int) -> void:
	var mm := _desenho[qual].multimesh
	var lista: Array = _todos[qual]
	mm.visible_instance_count = lista.size()
	for i in lista.size():
		var u: Um = lista[i]
		var p := onde(u, qual)
		var tam := u.tam * (0.9 + 0.2 * fposmod(u.fase, 1.0))
		if qual == BORBOLETA:
			var parada := u.pousada > 0.0
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(-0.35 if not parada else 0.0, u.giro, 0)).scaled(Vector3.ONE * maxf(0.001, tam)), p))
			mm.set_instance_custom_data(i, Color(asa(_t, u.fase, parada), 0, 0, 0))
		else:
			mm.set_instance_transform(i, Transform3D(Basis(), p))
			mm.set_instance_custom_data(i, Color(luz(_t, u.fase) * tam, 0, 0, 0))
		mm.set_instance_color(i, u.cor)

# O bichinho que a mão desta pessoa alcança, ou null.
func perto(quem: Jogador) -> NaMao:
	_mao.um = null
	if quem != Jogo.jogador or Jogo.fauna != null and Jogo.fauna.tem_atras(quem.corpo.position, EM_BRIGA):
		return null
	var olho := quem.corpo.position + Vector3.UP * 1.3
	var frente := quem.camera_rig.direcao(Vector2(0, -1))
	var melhor := ALCANCA
	for qual in 2:
		for u: Um in _todos[qual]:
			var falta := onde(u, qual) - olho
			var plano := Vector3(falta.x, 0, falta.z)
			if u.vai or falta.length() >= melhor or plano.length() > 0.3 and plano.normalized().dot(frente) < NA_FRENTE:
				continue
			melhor = falta.length()
			_mao.um = u
			_mao.qual = qual
	if _mao.um == null:
		return null
	_mao.position = onde(_mao.um, _mao.qual)
	return _mao

func pegar(quem: Jogador) -> void:
	var u := _mao.um
	if u == null or not _todos[_mao.qual].has(u):
		return
	var id := ITEM[_mao.qual]
	if quem.inventario.adicionar(id, 1) > 0:
		Eventos.aviso.emit("Mochila cheia")
		return
	_todos[_mao.qual].erase(u)
	_mao.um = null
	Sons.tocar("pegar")
	Eventos.aviso.emit("+1 " + Dados.nome(id))
	Eventos.fez.emit("pegou:" + id, 1)

# ---------- os desenhos
# A asa é branca, e cada uma traz a sua cor; a beirada e o corpo são escuros em todas.
static func _asas() -> ArrayMesh:
	var m := Malha.new()
	const T := 0.145
	for s: float in [1.0, -1.0]:
		for par: Array in [[[[.04, .10], [.42, .62], [.92, .66], [1.0, .34], [.62, .02], [.04, -.02]], [[.12, .12], [.44, .50], [.82, .54], [.86, .34], [.56, .10]]], [[[.04, .02], [.60, -.04], [.80, -.34], [.58, -.72], [.30, -.62], [.04, -.18]], [[.12, -.04], [.54, -.10], [.68, -.34], [.52, -.60], [.30, -.50]]]]:
			for k in 2:
				var ps: Array = par[k].map(func(q: Array) -> Vector3: return Vector3(s * q[0], 0.0, q[1]) * T)
				for alto: float in [0.0] if k == 0 else [0.004, -0.004]:
					for i in range(1, ps.size() - 1):
						m.triangulo(ps[0] + Vector3.UP * alto, ps[i] + Vector3.UP * alto, ps[i + 1] + Vector3.UP * alto, Color("#2a2130") if k == 0 else Color.WHITE)
	for q: Array in [[Vector3(-0.012, 0.01, 0), Vector3(0.012, 0.01, 0)], [Vector3(0, -0.006, 0), Vector3(0, 0.022, 0)]]:
		m.quadro([q[0] + Vector3(0, 0, -0.08), q[1] + Vector3(0, 0, -0.08), q[1] + Vector3(0, 0, 0.075), q[0] + Vector3(0, 0, 0.075)], Vector3.UP, [Color("#2a2130"), Color("#2a2130"), Color("#2a2130"), Color("#2a2130")])
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://scripts/mundo/bichinho.gdshader")
	return m.fechar(null, tinta)

static func _ponto() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.46
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://scripts/mundo/vagalume.gdshader")
	q.material = tinta
	return q
