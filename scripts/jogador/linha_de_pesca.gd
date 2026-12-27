extends Node3D
class_name LinhaDePesca
# O desenho da pesca: a boia, a linha da ponta da vara até ela, a sombra do peixe que chega, o anel e o respingo, e o que vem voando pra mão. Só existe com a linha fora.

const ESCALA := 0.25        # os modelos de peixe saem 4 vezes maiores
const PEDACOS := 12         # da linha
const GROSSA := 0.0016      # da linha, por metro de distância da lente: do mesmo tamanho na tela, perto e longe
const BOIA := Vector2(1.4, 3.4)  # quantas vezes o modelo, de perto e de longe: ela e a sombra têm que se ver a 14 m
const CRESCE := 0.24        # por metro até a lente
const AFUNDA := 0.3         # m, no tamanho do modelo
const ANEIS := 3
const ANEL_S := 1.1
const VEM_DE := 4.5         # m de onde a sombra sai
const ALTO := 0.1           # em cima da onda, que sobe até 8 cm
const FIO := Color("#f3ecd8")
const GOTA := Color("#d8f1fb")
const BOCA := {&"peixe_lanterna": Vector3(0.64, 0.30, 0)}  # nele o que vai mais à frente é a luz: ver boca()

var boia := MeshInstance3D.new()
var peixe := MeshInstance3D.new()    # o que vem voando
var sombra := MeshInstance3D.new()   # o que vem nadando
var alerta := Label3D.new()          # na hora de puxar
var traco := PackedVector3Array()    # por onde a linha passa, da vara à boia
var _fio := MultiMeshInstance3D.new()
var _aneis: Array[MeshInstance3D] = []
var _anel_ha: Array[float] = []
var _respingo := CPUParticles3D.new()
var _fase := Pesca.Fase.NADA
var _beliscadas := 0
var _afunda := 0.0          # 0 = boiando, 1 = lá embaixo
var _cutuca := 0.0          # 1 = acabou de levar uma beliscada
var _tensa := 0.0           # 1 = linha esticada
var _rumo := 0.0            # de que lado a sombra vem
var _relogio := 0.0
var _vezes := 1.0
var _boca := Vector3.ZERO   # do que vem voando, no espaço do modelo
var _de := Vector3.ZERO     # de onde a boia, ou o peixe, saiu voando
static var _sombra_pronta: ArrayMesh
static var _anel_pronto: ArrayMesh

func _init() -> void:
	top_level = true
	boia.mesh = Modelos.malha("boia")
	sombra.mesh = _malha_da_sombra()
	sombra.material_override = _tinta(Color(0.01, 0.03, 0.08, 0.6))
	for i in ANEIS:
		var a := MeshInstance3D.new()
		a.mesh = _malha_do_anel()
		a.material_override = _tinta(Color(1, 1, 1, 0.0))
		a.visible = false
		_aneis.append(a)
		_anel_ha.append(INF)
	var caixa := BoxMesh.new()
	caixa.material = _tinta(FIO)
	_fio.multimesh = MultiMesh.new()
	_fio.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_fio.multimesh.mesh = caixa
	_fio.multimesh.instance_count = PEDACOS
	_montar_respingo()
	alerta.text = "!"
	alerta.font_size = 160
	alerta.outline_size = 44
	alerta.modulate = Color("#ffd166")
	alerta.outline_modulate = Color("#3a2416")
	alerta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alerta.no_depth_test = true
	alerta.fixed_size = true
	alerta.pixel_size = 0.0007
	for no: Node3D in [boia, peixe, sombra, alerta, _fio, _respingo] + _aneis:
		add_child(no)
		no.visible = false
		if no is GeometryInstance3D and no not in [boia, peixe]:
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _tinta(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 1  # por cima da água
	return m

# Peixe visto de cima, de 1 m, nariz em +X.
static func _malha_da_sombra() -> ArrayMesh:
	if _sombra_pronta == null:
		var m := Malha.new()
		var meio := [[-0.32, 0.03], [-0.15, 0.1], [0.08, 0.15], [0.28, 0.13], [0.42, 0.07], [0.5, 0.0]]
		for k in meio.size() - 1:
			var a := Vector3(meio[k][0], 0, meio[k][1])
			var b := Vector3(meio[k + 1][0], 0, meio[k + 1][1])
			var e := Vector3(1, 1, -1)
			m.quadro([a, b, b * e, a * e], Vector3.UP, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		for lado: float in [1.0, -1.0]:
			m.triangulo(Vector3(-0.32, 0, 0), Vector3(-0.5, 0, 0.13 * lado), Vector3(-0.42, 0, 0), Color.WHITE)
		_sombra_pronta = m.fechar()
	return _sombra_pronta

static func _malha_do_anel() -> ArrayMesh:
	if _anel_pronto == null:
		var m := Malha.new()
		for k in 14:
			var a := Vector3(cos(TAU * k / 14.0), 0, sin(TAU * k / 14.0))
			var b := Vector3(cos(TAU * (k + 1) / 14.0), 0, sin(TAU * (k + 1) / 14.0))
			m.quadro([a * 0.86, b * 0.86, b, a], Vector3.UP, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		_anel_pronto = m.fechar()
	return _anel_pronto

func _montar_respingo() -> void:
	_respingo.emitting = false
	_respingo.one_shot = true
	_respingo.explosiveness = 0.95
	_respingo.amount = 22
	_respingo.lifetime = 0.75
	_respingo.direction = Vector3.UP
	_respingo.spread = 38.0
	_respingo.gravity = Vector3(0, -9.8, 0)
	_respingo.scale_amount_min = 0.5
	var gota := BoxMesh.new()
	gota.size = Vector3.ONE * 0.075
	gota.material = _tinta(GOTA)
	_respingo.mesh = gota
	Particulas.cuidar(_respingo)

func _espirrar(onde: Vector3, forca: float) -> void:
	_respingo.position = onde + Vector3.UP * 0.05
	_respingo.initial_velocity_min = 1.3 * forca
	_respingo.initial_velocity_max = 3.0 * forca
	_respingo.visible = true
	_respingo.restart()

func _abrir_anel(onde: Vector3) -> void:
	var i := _anel_ha.find(_anel_ha.max())
	_anel_ha[i] = 0.0
	_aneis[i].position = onde + Vector3.UP * ALTO
	_aneis[i].rotation.y = randf() * TAU

# Todo quadro com a linha fora, e mais um depois. ponta = a da vara, no mundo; mao = pra onde o peixe voa.
func mostrar(p: Pesca, ponta: Vector3, mao: Vector3, lente: Vector3, dt: float) -> void:
	_relogio += dt
	if p.fase != _fase:
		_mudou(p, ponta)
	visible = p.ativo()
	if not visible:
		return
	if p.beliscadas != _beliscadas:
		_beliscadas = p.beliscadas
		if p.fase == Pesca.Fase.BELISCA:
			_cutuca = 1.0
			_abrir_anel(p.ponto)
	_cutuca = maxf(0.0, _cutuca - dt / 0.4)
	_afunda = move_toward(_afunda, float(p.fisgou()), dt * (7.0 if p.fisgou() else 3.0))
	_tensa = move_toward(_tensa, 1.0 if p.fase in [Pesca.Fase.FISGOU, Pesca.Fase.VOLTA] else 0.35 * _cutuca, dt * 8.0)
	_vezes = clampf(p.ponto.distance_to(lente) * CRESCE, BOIA.x, BOIA.y)
	_por_a_boia(p, ponta)
	_por_a_sombra(p)
	_por_o_peixe(p, ponta, mao)
	for i in ANEIS:
		_anel_ha[i] += dt
		var u := _anel_ha[i] / ANEL_S
		_aneis[i].visible = u < 1.0
		if u < 1.0:
			_aneis[i].scale = Vector3.ONE * _vezes * lerpf(0.08, 0.5, 1.0 - (1.0 - u) * (1.0 - u))
			(_aneis[i].material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - u)
	alerta.visible = p.fisgou()
	alerta.position = p.ponto + Vector3.UP * (0.75 + 0.06 * sin(_relogio * 18.0))
	_por_o_fio(ponta, _gancho(p), lente)

func _mudou(p: Pesca, ponta: Vector3) -> void:
	match p.fase:
		Pesca.Fase.VOA:
			_de = ponta
			_afunda = 0.0
			_tensa = 0.0
			_beliscadas = 0
			for i in ANEIS:
				_anel_ha[i] = INF
		Pesca.Fase.BOIA:
			_rumo = randf() * TAU
			_abrir_anel(p.ponto)
			if _fase == Pesca.Fase.VOA:
				_espirrar(p.ponto, 0.7)
		Pesca.Fase.FISGOU:
			_abrir_anel(p.ponto)
			_espirrar(p.ponto, 1.0)
		Pesca.Fase.VOLTA:
			_de = p.ponto
			if p.presa != &"":
				peixe.mesh = Modelos.item(p.presa)
				_boca = boca(p.presa)
				_espirrar(p.ponto, 1.45)
				_abrir_anel(p.ponto)
	_fase = p.fase

# Voando de `de` a `ate`: u de 0 a 1.
static func _no_ar(de: Vector3, ate: Vector3, u: float, alto: float) -> Vector3:
	return de.lerp(ate, u) + Vector3.UP * alto * 4.0 * u * (1.0 - u)

func _por_a_boia(p: Pesca, ponta: Vector3) -> void:
	boia.visible = true
	match p.fase:
		Pesca.Fase.VOA:
			var u := minf(1.0, p.ha / Pesca.VOA_S)
			boia.position = _no_ar(_de, p.ponto, u, 1.6)
			boia.rotation = Vector3(u * 7.0, 0, u * 3.0)
		Pesca.Fase.VOLTA:
			var u := minf(1.0, p.ha / Pesca.VOLTA_S)
			boia.position = _no_ar(_de, ponta, u, 1.2)
			boia.visible = p.presa == &""
		_:
			var onda := 0.03 * sin(_relogio * 2.1) + 0.02 * sin(_relogio * 3.3 + 1.0)
			boia.position = p.ponto + Vector3.UP * (onda - (0.06 + 0.09 * sin(_cutuca * PI) + AFUNDA * _afunda) * _vezes)
			boia.rotation = Vector3(0.16 * sin(_relogio * 1.7) + 0.5 * sin(_cutuca * PI), 0, 0.13 * sin(_relogio * 2.3) - 0.35 * sin(_cutuca * PI))
	boia.scale = Vector3.ONE * _vezes * (minf(1.0, p.ha / Pesca.VOA_S + 0.35) if p.fase == Pesca.Fase.VOA else 1.0)  # depois do giro, que senão se desfaz

# Onde a linha prende no que vem nela, no espaço do modelo: no focinho do peixe, que olha pro +x, ou no alto do lixo. A origem deles fica embaixo da barriga.
static func boca(id: StringName) -> Vector3:
	if BOCA.has(id):
		return BOCA[id]
	var malha := Modelos.item(id)
	var caixa := malha.get_aabb()
	var pra := Vector3.RIGHT if Peixes.PEIXES.has(id) else Vector3.UP
	var pontas := Array(malha.get_faces()).filter(func(v: Vector3) -> bool: return pra == Vector3.UP or absf(v.z) < caixa.size.z * 0.12)  # o bigode do bagre abre pros lados
	var longe: float = pontas.map(func(v: Vector3) -> float: return v.dot(pra)).max()
	pontas = pontas.filter(func(v: Vector3) -> bool: return v.dot(pra) > longe - caixa.size.dot(pra) * 0.03)
	return pontas.reduce(func(soma: Vector3, v: Vector3) -> Vector3: return soma + v, Vector3.ZERO) / pontas.size()

# Onde a linha prende: na haste da boia ou na boca do peixe.
func _gancho(p: Pesca) -> Vector3:
	return peixe.transform * _boca if p.fase == Pesca.Fase.VOLTA and p.presa != &"" else boia.position + boia.basis * Vector3(0, 0.25, 0)

# Chega dando voltinha, para perto da boia e avança nela a cada beliscada.
func _por_a_sombra(p: Pesca) -> void:
	var vem := p.fase == Pesca.Fase.BOIA and p.presa != &""
	sombra.visible = (vem or p.fase == Pesca.Fase.BELISCA) and Peixes.PEIXES.has(p.presa)
	if not sombra.visible:
		return
	var tamanho: float = Peixes.PEIXES[p.presa]["tamanho"] * maxf(1.35, _vezes * 0.8)
	var u := clampf(1.0 - p.falta / Pesca.CHEGA_S, 0.0, 1.0) if vem else 1.0
	var longe := lerpf(VEM_DE, 0.35, smoothstep(0.0, 1.0, u)) + tamanho * 0.5 - 0.3 * sin(_cutuca * PI)
	var a := _rumo + (1.0 - u) * 1.1 + 0.12 * sin(_relogio * 2.0)
	var fora := Vector3(cos(a), 0, sin(a))
	sombra.position = p.ponto + fora * longe + Vector3.UP * (ALTO - 0.02)
	sombra.rotation = Vector3(0, atan2(fora.z, -fora.x) + 0.16 * sin(_relogio * 11.0), 0)
	sombra.scale = Vector3.ONE * tamanho
	(sombra.material_override as StandardMaterial3D).albedo_color.a = 0.62 * smoothstep(0.0, 0.35, u)

func _por_o_peixe(p: Pesca, _ponta: Vector3, mao: Vector3) -> void:
	peixe.visible = p.fase == Pesca.Fase.VOLTA and p.presa != &""
	if not peixe.visible:
		return
	var u := minf(1.0, p.ha / Pesca.VOLTA_S)
	var e_peixe := Peixes.PEIXES.has(p.presa)
	peixe.position = _no_ar(_de, mao, u, 1.7)
	var pra := (mao - _de) * Vector3(1, 0, 1)
	var sobe := lerpf(1.1, -0.5, u)
	peixe.basis = Basis(Vector3.UP, atan2(-pra.z, pra.x)) * Basis(Vector3.BACK, sobe) * Basis(Vector3.UP, 0.35 * sin(_relogio * 34.0)) if e_peixe else Basis(Vector3(0.5, 1, 0.2).normalized(), u * 9.0)
	var caixa := peixe.mesh.get_aabb()
	peixe.scale = Vector3.ONE * ((Peixes.PEIXES[p.presa]["tamanho"] if e_peixe else 0.4) / caixa.get_longest_axis_size() * lerpf(maxf(1.6, _vezes * 0.8), 0.6, u))

# Frouxa, faz barriga até quase a água; tensa, é reta.
func _por_o_fio(ponta: Vector3, gancho: Vector3, lente: Vector3) -> void:
	_fio.visible = true
	var solta := 0.8 if ponta.distance_to(lente) > 0.8 else 0.18  # na 1ª pessoa a ponta está colada no olho, e a barriga cresce na tela
	var barriga := clampf((ponta.y - gancho.y) / 4.0, 0.0, solta) * (1.0 - _tensa)  # mais que isto ela afundava antes de chegar na boia
	traco = [ponta]
	var antes := ponta
	for k in PEDACOS:
		var u := (k + 1.0) / PEDACOS
		var agora := ponta.lerp(gancho, u) + Vector3.DOWN * barriga * 4.0 * u * (1.0 - u)
		var falta := agora - antes
		var meio := (agora + antes) / 2.0
		var g := maxf(0.0012, meio.distance_to(lente) * GROSSA)
		var giro := Flecha.virada(falta.normalized()) if falta.length() > 0.0001 else Basis()
		_fio.multimesh.set_instance_transform(k, Transform3D(giro.scaled_local(Vector3(g, falta.length() * 1.02, g)), meio))
		traco.append(agora)
		antes = agora
	_fio.multimesh.custom_aabb = AABB(ponta, Vector3.ZERO).expand(gancho).grow(1.0)
