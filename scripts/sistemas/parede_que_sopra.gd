extends Node3D
class_name ParedeQueSopra
# Uma rachadura na parede da trilha: sai poeira dela, e um assobio que se ouve antes de se ver. Atrás tem uma sala. Quebrou a pedra, o ar passa de uma vez e nunca mais sopra.

const OUVE_A := 15.0       # m
const A_CADA := [3.4, 5.6] # s entre um sopro e outro
const RISCO := Color("#1b1d22")
const MIOLO := Color("#3a3f49")

var aberta := false
var _tampa: Array = []
var _face: Vector3i
var _pra: Vector3i
var _mundo: Mundo
var _risco := MeshInstance3D.new()
var _poeira := CPUParticles3D.new()
var _sopra_em := 1.0

# sopro = {face: a célula de baixo da parede, do lado da trilha; pra: pra onde ela olha; tampa: a rocha entre a trilha e a sala}
func montar(mundo: Mundo, sopro: Dictionary) -> void:
	_mundo = mundo
	_face = sopro["face"]
	_pra = sopro["pra"]
	_tampa = sopro["tampa"]
	position = Vector3(_face) + Vector3(0.5, 0, 0.5) + Vector3(_pra) * 0.512
	rotation.y = atan2(float(_pra.x), float(_pra.z))
	_risco.mesh = _rachadura()
	_risco.visibility_range_end = 48.0
	_risco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_risco)
	_montar_poeira()
	_ver_se_abriu()
	Eventos.bloco_mudou.connect(func(p: Vector3i) -> void:
		if _tampa.has(p):
			_ver_se_abriu(true))
	mundo.recarregado.connect(_ver_se_abriu)

func _ver_se_abriu(agora := false) -> void:
	var era := aberta
	aberta = _tampa.any(func(p: Vector3i) -> bool: return not _mundo.solido(p))
	visible = not aberta
	if aberta and agora and not era:
		Sons.tocar("sopro", position + Vector3.UP)
		Eventos.fez.emit("abriu:sopro", 1)

func _process(dt: float) -> void:
	var j := Jogo.jogador
	if aberta or j == null or j.corpo == null or Jogo.pausado:
		return
	_sopra_em -= dt
	if _sopra_em > 0.0:
		return
	_sopra_em = randf_range(A_CADA[0], A_CADA[1])
	if j.corpo.position.distance_to(position) < OUVE_A * 1.6:
		_poeira.restart()
		Sons.tocar("sopro", position + Vector3.UP)

static func tinta_do_po() -> StandardMaterial3D:
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.vertex_color_use_as_albedo = true
	tinta.vertex_color_is_srgb = true
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return tinta

# Um punhado de pó claro, empurrado pra fora e caindo devagar.
func _montar_poeira() -> void:
	var grao := BoxMesh.new()
	grao.size = Vector3.ONE * 0.05
	grao.material = tinta_do_po()
	_poeira.mesh = grao
	_poeira.emitting = false
	_poeira.one_shot = true
	_poeira.amount = 26
	_poeira.lifetime = 1.7
	_poeira.explosiveness = 0.35
	_poeira.position = Vector3(0, 0.95, 0.02)
	_poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_poeira.emission_box_extents = Vector3(0.10, 0.62, 0.02)
	_poeira.direction = Vector3(0, 0.12, 1)
	_poeira.spread = 14.0
	_poeira.initial_velocity_min = 1.1
	_poeira.initial_velocity_max = 2.6
	_poeira.damping_min = 1.2
	_poeira.damping_max = 2.0
	_poeira.gravity = Vector3(0, -0.5, 0)
	_poeira.scale_amount_min = 0.5
	_poeira.scale_amount_max = 1.5
	var some := Gradient.new()
	some.set_color(0, Color(0.80, 0.78, 0.72, 0.85))
	some.set_color(1, Color(0.80, 0.78, 0.72, 0.0))
	_poeira.color_ramp = some
	add_child(_poeira)

# De 0 a 2 m de altura, no plano z = 0, olhando pra +z: um raio escuro que se abre no meio, com braços, e a beira mais clara.
static func _rachadura() -> ArrayMesh:
	return Molde.pronto(["parede que sopra"], func() -> Molde:
		var m := Molde.new()
		var tronco := [Vector3(-0.06, 0.10, 0.0), Vector3(0.08, 0.42, 0), Vector3(-0.05, 0.74, 0), Vector3(0.07, 1.02, 0), Vector3(-0.09, 1.34, 0), Vector3(0.05, 1.62, 0), Vector3(0.0, 1.88, 0)]
		var abre := [0.0, 0.05, 0.075, 0.095, 0.07, 0.045, 0.0]
		_faixa(m, tronco, abre, 1.55, MIOLO, 0.0)
		_faixa(m, tronco, abre, 1.0, RISCO, 0.004)
		for braco: Array in [[1, Vector3(0.30, 0.50, 0), Vector3(0.43, 0.38, 0)], [2, Vector3(-0.25, 0.86, 0), Vector3(-0.44, 0.80, 0)], [3, Vector3(0.27, 1.16, 0), Vector3(0.40, 1.34, 0)], [4, Vector3(-0.29, 1.44, 0), Vector3(-0.38, 1.66, 0)]]:
			_faixa(m, [tronco[braco[0]], braco[1], braco[2]], [0.035, 0.022, 0.0], 1.0, RISCO, 0.004)
		return m).malha()

static func _faixa(m: Molde, pontos: Array, abre: Array, vezes: float, cor: Color, frente: float) -> void:
	for k in pontos.size() - 1:
		var a: Vector3 = pontos[k]
		var b: Vector3 = pontos[k + 1]
		var lado := Vector3(-(b - a).y, (b - a).x, 0).normalized()
		var de := lado * float(abre[k]) * vezes
		var ate := lado * float(abre[k + 1]) * vezes
		var z := Vector3(0, 0, frente)
		m.quadro(a - de + z, a + de + z, b + ate + z, b - ate + z, cor)
