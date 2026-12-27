extends Node3D
class_name Fogo
# Luz que treme e fumaça. A fogueira tem também chama e faísca.

const ALCANCE := {&"tocha": 11.0, &"lampiao": 15.0, &"lanterna_do_rei": 18.0, &"fogo_de_dragao": 13.0}  # m, na mão
const NA_LAMINA := 9.0
const FORCA_NA_LAMINA := 1.7
const NA_CINTURA := 10.0  # m: mais baixo, e com o corpo na frente
const DO_REI := 15.0      # m, na cintura
const MAO := Vector3(0, 1.75, 0)
const FRIA := Color("#e2dcf6")  # a do lampião que se carrega: roxa demais, o carvão vira ametista
const CINTURA := Vector3(0, 1.0, 0)
const FORCA := 2.3
const FORCA_NA_CINTURA := 1.35  # nasce colada no corpo: mais fraca de perto, e cai mais devagar
const CAI_NA_CINTURA := 0.65

# Quem faz sombra entre a tocha e o lampião presos: ninguém (no celular fraco, três deles derrubam os quadros pela metade), só o mais perto de quem joga, ou todos, mais claras.
enum Sombras { SEM, PERTO, TODAS }
const TINTA := {Sombras.SEM: [0.0, 0.0], Sombras.PERTO: [0.6, 2.4], Sombras.TODAS: [0.45, 5.0]}  # força (1 = preta) e borrão da borda
const TROCA_S := 0.7  # a sombra passa de uma pra outra aos poucos
const FOLGA := 1.5    # m: só troca de dona se a outra estiver mais perto que isto, senão no meio do caminho ela fica indo e vindo
const OLHA_CADA := 10  # quadros

static var sombra := Sombras.TODAS  # quem muda é mudar_sombra
static var _dona: Fogo  # em PERTO, a que faz
static var _olhou := 0
static var _chama: ShaderMaterial  # uma só pra toda chama

var _luz := OmniLight3D.new()
var _forca := 1.0
var _treme := 1.0  # 0 = luz parada, de cristal
var _aceso := true
var _preso := false
var _faz := 0.0  # 0 a 1: quanto da sombra dela aparece agora

static func da_fogueira() -> Fogo:
	var f := Fogo.new()
	f._acender(Vector3(0, 0.8, 0), 1.0, 7.0)
	var chama := MeshInstance3D.new()
	chama.mesh = Modelos.malha("chama")
	chama.material_override = tinta_da_chama()
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.position.y = 0.05
	chama.scale = Vector3(0.74, 0.88, 0.74)  # mais estreita que a roda de pedra, pra lenha aparecer
	f.add_child(chama)
	f._faisca(Vector3(0, 0.35, 0))
	f._fumaca(Vector3(0, 0.85, 0))
	f.add_child(Sons.laco("fogo", 0.0, 18.0))
	return f

static func tinta_da_chama() -> ShaderMaterial:
	if _chama == null:
		_chama = ShaderMaterial.new()
		_chama.shader = load("res://scripts/sistemas/fogo.gdshader")
	acalmar_chama()
	return _chama

# Com o fogo reduzido a chama continua viva, só balança menos.
static func acalmar_chama() -> void:
	if _chama != null:
		_chama.set_shader_parameter("mexe", 0.4 if Particulas.reduzidos() else 1.0)

# Nasce apagada. A luz nunca faz sombra: no celular fraco, uma fila delas pesaria demais.
static func da_fornalha(eletrica: bool) -> Fogo:
	var f := Fogo.new()
	f._acender(Vector3(0, 0.45, 0.75), 1.5, 4.0)
	f._sumir_de_longe()
	if eletrica:
		f._luz.light_color = Color("#ff8040")
		f._treme = 0.0
	else:
		f._fumaca(Vector3(0, 1.45, -0.06))
		f.add_child(Sons.laco("fogo", -6.0, 14.0))
	f.acender(false)
	return f

# Tocha e lampião colocados. A sombra some a uns 20 m de quem olha, e os de longe apagam: dá pra encher a caverna deles.
# `fora`: quanto a luz sai da parede, no espaço dela. Colada na pedra ela estoura num ponto só, e qualquer lasca joga uma sombra enorme.
static func de_parede(tipo: String, fora := Vector3.ZERO) -> Fogo:
	var f := Fogo.new()
	if tipo == "lampiao":
		f._acender(Vector3(0, 0.3, 0) + fora, 1.7, 14.0)
		f._luz.light_color = Color("#c3b2ff")
		f._treme = 0.0
	elif tipo == "pote_vagalume":  # fraquinha, e respira
		f._acender(Vector3(0, 0.35, 0), 1.2, 7.0)
		f._luz.light_color = Color("#d8ff7a")
		f._treme = 0.6
		f._sumir_de_longe()  # sem sombra: a armação do pote riscaria o chão todo
		return f
	else:
		f._acender(Vector3(0, 0.8, 0) + fora, 1.7, 9.5)
	f._preso = true
	f.add_to_group("preso")
	f.ajustar_sombra()
	f._sumir_de_longe()
	f._luz.shadow_caster_mask &= ~Mundo.SO_DO_SOL
	f._luz.distance_fade_shadow = 12.0
	return f

func _sumir_de_longe() -> void:
	_luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 30.0
	_luz.distance_fade_length = 10.0

# Quanto esta luz do grupo "clareia" (de fogo, cristal, cogumelo) alcança quem está em p, de 0 a 1. A da mão não conta: essa já tem a luz dela.
static func clareia(luz: OmniLight3D, p: Vector3) -> float:
	if not luz.is_visible_in_tree() or luz.light_cull_mask & MaoDePerto.CAMADA == 0:
		return 0.0
	return clampf(1.0 - luz.global_position.distance_to(p) / luz.omni_range, 0.0, 1.0)

# Vale na hora, pra todos os que já estão presos, também com o jogo parado no menu.
static func mudar_sombra(modo: Sombras) -> void:
	sombra = modo
	_escolher()
	(Engine.get_main_loop() as SceneTree).call_group("preso", "ajustar_sombra")

func ajustar_sombra() -> void:
	_faz = float(sombra == Sombras.TODAS or (sombra == Sombras.PERTO and _dona == self))
	_luz.shadow_blur = TINTA[sombra][1]
	_por_sombra()

func _por_sombra() -> void:
	_luz.shadow_enabled = _faz > 0.0
	_luz.shadow_opacity = TINTA[sombra][0] * _faz

# Em PERTO: uma some enquanto a outra aparece.
func _passar_sombra(dt: float) -> void:
	var agora := Engine.get_process_frames()
	if agora - _olhou >= OLHA_CADA:
		_olhou = agora
		_escolher()
	var quer := float(_dona == self)
	if _faz != quer:
		_faz = move_toward(_faz, quer, dt / TROCA_S)
		_por_sombra()

static func _escolher() -> void:
	var dela: Fogo = _dona if is_instance_valid(_dona) else null
	_dona = mais_perto(Jogo.jogador.corpo.position, (Engine.get_main_loop() as SceneTree).get_nodes_in_group("preso"), dela) if Jogo.jogador != null else dela

# Quem faz a sombra pra quem está em p. A dona de agora só perde pra uma FOLGA mais perto.
static func mais_perto(p: Vector3, presos: Array, dona: Fogo) -> Fogo:
	var melhor := dona
	var perto := p.distance_to(dona._luz.global_position) - FOLGA if dona != null else INF
	for f: Fogo in presos:
		var d := p.distance_to(f._luz.global_position)
		if d < perto:
			perto = d
			melhor = f
	return melhor

# O das dungeons: chama sem fumaça, e luz sem sombra. Quem acende e apaga a luz é a sala.
static func de_braseiro() -> Fogo:
	var f := Fogo.new()
	f._acender(Vector3(0, 0.7, 0), 1.9, 10.0)
	f._sumir_de_longe()
	var chama := MeshInstance3D.new()
	chama.mesh = Modelos.malha("chama")
	chama.material_override = tinta_da_chama()
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.scale = Vector3(0.62, 0.72, 0.62)
	f.add_child(chama)
	return f

# A lanterna de mina: a luz sai do vidro, que é do modelo. Também sem sombra, e a sala é que acende e apaga.
static func de_lanterna(da_grande: bool) -> Fogo:
	var f := Fogo.new()
	f._acender(Vector3.ZERO, 2.0 if not da_grande else 2.8, 11.0 if not da_grande else 14.0)
	f._treme = 0.35
	f._sumir_de_longe()
	return f

# Cogumelo da mata: luz fria e parada, um pouco acima do chapéu. Sem sombra.
static func de_cogumelo(da_grande: bool) -> Fogo:
	var f := Fogo.new()
	f._acender(Vector3(0, 1.7, 0), 1.7 if not da_grande else 2.3, 10.0 if not da_grande else 13.0)
	f._luz.light_color = Color("#8ff5dc")
	f._treme = 0.0
	f._sumir_de_longe()
	return f

func alumiar(sim: bool) -> void:
	_luz.visible = sim

static func na_cintura_vai(qual: StringName) -> float:
	return DO_REI if qual == &"lanterna_do_rei" else NA_CINTURA

# A luz na mão muda com o que se segura.
func na_mao(id: StringName) -> void:
	visible = Dados.item(id).has("light")
	var fria := id == &"lampiao"
	_luz.light_color = FRIA if fria else Color("#ffb060")
	_luz.omni_range = ALCANCE.get(id, 0.0)
	_luz.position = MAO
	_luz.omni_attenuation = 1.0
	_forca = FORCA
	_treme = 0.0 if fria else 1.0

# A arma em brasa clareia um pouco em volta.
func na_lamina() -> void:
	visible = true
	_luz.light_color = Brasa.COR
	_luz.omni_range = NA_LAMINA
	_forca = FORCA_NA_LAMINA

# Quase apagando: vale até o próximo na_mao.
func fraquejar(quanto: float) -> void:
	_forca *= quanto

# A do lampião pendurado, com as mãos ocupadas ou vazias. `balanco`: Cinto.balanco().
func na_cintura(balanco: Vector2, qual := &"lampiao") -> void:
	na_mao(qual)
	_luz.omni_range = na_cintura_vai(qual)
	_luz.omni_attenuation = CAI_NA_CINTURA
	_forca = FORCA_NA_CINTURA
	_luz.position = CINTURA + Vector3(balanco.y, 0, balanco.x) * 0.2

# Só a fumaça, que acende e apaga junto com o motor.
static func de_motor(onde: Vector3) -> Fogo:
	var f := Fogo.new()
	f._fumaca(onde)
	(f.get_child(0) as CPUParticles3D).preprocess = 0.0
	return f

# A da boca da geleira: a mesma coluna da fumaça de longe, branca.
static func de_vapor() -> Fogo:
	var f := Fogo.new()
	f.fumaca_de_longe()
	var p: CPUParticles3D = f.get_child(0)
	p.position = Vector3.ZERO
	p.color_ramp.colors = PackedColorArray([Color(0.93, 0.96, 1.0, 0.0), Color(0.93, 0.96, 1.0, 0.5), Color(0.96, 0.98, 1.0, 0.32), Color(1, 1, 1, 0)])
	return f

func soltar_fumaca(sim: bool) -> void:
	(get_child(0) as CPUParticles3D).emitting = sim

static func da_tocha() -> Fogo:
	var f := Fogo.new()
	f._acender(MAO, FORCA, ALCANCE[&"tocha"])
	var rebote := OmniLight3D.new()  # a luz que volta das paredes: sem ela, de costas o boneco é um vulto preto
	rebote.position = Vector3(-0.9, 2.1, -1.5)
	rebote.light_color = Color("#ffb060")
	rebote.light_energy = 0.45
	rebote.omni_range = 3.2
	f.add_child(rebote)
	return f

func _acender(onde: Vector3, forca: float, alcance: float) -> void:
	_forca = forca
	_luz.position = onde
	_luz.light_color = Color("#ffb060")
	_luz.omni_range = alcance
	_luz.add_to_group("clareia")
	add_child(_luz)

func acender(sim: bool) -> void:
	if _aceso != sim:
		_aceso = sim
		_mostrar()

# O laço de som começa a tocar quando entra na cena, mesmo com ela apagada.
func _ready() -> void:
	_mostrar()

func _mostrar() -> void:
	_luz.visible = _aceso
	for no in get_children():
		if no is CPUParticles3D:
			no.emitting = _aceso
		elif no is MeshInstance3D:
			no.visible = _aceso
		elif no is AudioStreamPlayer3D and no.is_inside_tree():
			if not _aceso:
				no.stop()
			elif not no.playing:
				no.play(randf() * no.stream.get_length())

func _process(dt: float) -> void:
	if _preso and sombra == Sombras.PERTO:
		_passar_sombra(dt)
	_luz.light_energy = _forca * (1.0 + _treme * (0.2 * sin(Jogo.tempo * 11.0) + 0.1 * sin(Jogo.tempo * 23.0)))

# A coluna que sobe uns 25 m e se vê de longe, por cima da neblina: poucas bolas, grandes.
func fumaca_de_longe() -> void:
	_sumir_de_longe()
	var p := _particulas(Vector3(0, 1.6, 0), 20, 10.0, Bolota.malha(), [[0.0, 0.48], [1.0, 1.9]])
	p.material_override = Bolota.material(4.0, 0.3)  # de perto, até uns 60 cm
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.spread = 4.0
	p.gravity = Vector3(0.10, 0.02, 0.05)
	p.initial_velocity_min = 1.7
	p.initial_velocity_max = 2.0
	p.color_ramp = Gradient.new()
	p.color_ramp.offsets = PackedFloat32Array([0.0, 0.1, 0.6, 1.0])
	p.color_ramp.colors = PackedColorArray([Color(0.42, 0.41, 0.42, 0.0), Color(0.42, 0.41, 0.42, 0.55), Color(0.62, 0.62, 0.65, 0.4), Color(0.75, 0.76, 0.8, 0.0)])

func _faisca(onde: Vector3) -> void:
	var p := _particulas(onde, 9, 1.2, BoxMesh.new(), [[0.0, 1.0], [1.0, 0.0]])
	p.mesh.size = Vector3.ONE * 0.022
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.spread = 25.0
	p.gravity = Vector3(0, 0.9, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(3.0, 1.3, 0.35)
	p.mesh.material = mat
	Particulas.cuidar(p)

# Muitas bolinhas bem transparentes, uma por cima da outra: juntas viram uma coluna.
func _fumaca(onde: Vector3) -> void:
	var p := _particulas(onde, 22, 3.0, Bolota.malha(), [[0.0, 0.045], [1.0, 0.19]])
	p.material_override = Bolota.material(1.4, 1.0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.angle_max = 360.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.05
	p.spread = 9.0
	p.gravity = Vector3(0.12, 0.10, 0.05)
	p.initial_velocity_min = 0.28
	p.initial_velocity_max = 0.42
	p.color_ramp = Gradient.new()
	p.color_ramp.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	p.color_ramp.colors = PackedColorArray([Color(0.45, 0.44, 0.44, 0.0), Color(0.45, 0.44, 0.44, 0.13), Color(0.6, 0.6, 0.62, 0.0)])
	Particulas.cuidar(p)

# tamanho: pontos [momento da vida, escala]
func _particulas(onde: Vector3, quantas: int, vida: float, malha: Mesh, tamanho: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = onde
	p.amount = quantas
	p.lifetime = vida
	p.preprocess = vida
	p.direction = Vector3.UP
	p.mesh = malha
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.max_value = 2.0
	for t: Array in tamanho:
		p.scale_amount_curve.add_point(Vector2(t[0], t[1]))
	add_child(p)
	return p
