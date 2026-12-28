extends Node3D
class_name PontoFraco
# O olho do chefe: fechado, golpe nenhum tira vida; abre quando o ataque dele termina, e é só ali que ele apanha. Serve pra qualquer Animal com `ponto` na linha dele em ESPECIES:
# parte = em que peça do corpo fica; onde = m, contando do pé do bicho em pé; raio em m; dura = s aberto; depois_de = os golpes que abrem, [] = todos;
# furia = por quanto `dura` se multiplica na segunda fase; batida = e quando ele acaba o golpe batendo de frente em pedra (`bateu`); cor = a do brilho;
# forma = "lanterna" pra PontoDeLanterna, "escama" pra PontoDeEscama, "barriga" pra PontoDaBarriga; aviso = o que dizer a quem bate com ele fechado.

const PISCA_S := 0.16
const FALA_A_CADA := 7.0
const AVISO := "Agora não: espere o olho dele abrir, no fim do golpe"

static var _anel: QuadMesh

var aberto := false
var resta := 0.0
var _dono: Animal
var _era := Ataque.Fase.NADA
var _p := 0.0          # 0 = fechado, 1 = escancarado; só desenho
var _pisca := 0.0
var _falou_em := -INF
var _palpebras: Array[MeshInstance3D] = []
var _globo := MeshInstance3D.new()
var _clarao := MeshInstance3D.new()
var _luz := OmniLight3D.new()

func _init(dono: Animal) -> void:
	_dono = dono

static func de(dono: Animal) -> PontoFraco:
	match dono.dados()["ponto"].get("forma", ""):
		"lanterna": return PontoDeLanterna.new(dono)
		"escama": return PontoDeEscama.new(dono)
		"barriga": return PontoDaBarriga.new(dono)
	return PontoFraco.new(dono)

func dados() -> Dictionary:
	return _dono.dados()["ponto"]

# pai = a peça do corpo; pivo = onde ela nasce
func montar(pai: Node3D, pivo: Vector3) -> void:
	position = dados()["onde"] - pivo
	var r: float = dados()["raio"]
	var cor := Color(dados().get("cor", "#ffc23f"))
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color("#4a463f")
	pedra.roughness = 1.0
	var aro := _peca(_disco(r * 1.32, r * 0.5, 8), pedra)
	aro.rotation = Vector3(PI / 2.0, 0, 0)
	aro.position.z = -r * 0.12
	var brasa := StandardMaterial3D.new()
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brasa.albedo_color = cor * 1.6
	_globo = _peca(_disco(r, r * 0.55, 8), brasa)
	_globo.rotation = Vector3(PI / 2.0, 0, 0)
	var breu := StandardMaterial3D.new()
	breu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	breu.albedo_color = Color("#1a0d08")
	var fenda := BoxMesh.new()
	fenda.size = Vector3(r * 0.26, r * 1.35, r * 0.1)
	var pupila := _peca(fenda, breu)
	pupila.position.z = r * 0.3
	for lado: float in [1.0, -1.0]:
		var m := _peca(_palpebra(r, lado), Malha.material())
		m.position.z = r * 0.22
		_palpebras.append(m)
	if _anel == null:
		_anel = QuadMesh.new()
		_anel.size = Vector2.ONE * 2.0
	_clarao = _peca(_anel, tinta_do_clarao())
	_clarao.material_override.set_shader_parameter("cor", cor)
	_clarao.position.z = r * 0.6
	_clarao.custom_aabb = AABB(-Vector3.ONE * 3.0, Vector3.ONE * 6.0)
	_luz.light_color = cor
	_luz.omni_range = 7.0
	_luz.position.z = r * 2.0
	add_child(_luz)
	pai.add_child(self)
	_vestir()

static func tinta_do_clarao() -> ShaderMaterial:
	var tinta := ShaderMaterial.new()
	tinta.shader = load("res://scripts/sistemas/ponto_fraco.gdshader")
	return tinta

func _peca(malha: Mesh, tinta: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.material_override = tinta
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

# Meia pedra de oito lados, com o meio saltado: as duas fechadas são um olho de estátua. A beira do meio é mais escura.
static func _palpebra(r: float, lado: float) -> ArrayMesh:
	var m := Molde.new()
	var beira: Array[Vector3] = []
	for k in 5:
		var d := Vector2.from_angle(k * PI / 4.0) * r * 1.1
		beira.append(Vector3(d.x, d.y * lado, 0))
	var meio := Vector3(0, r * 0.34 * lado, r * 0.62)
	var cores := ["#7d7466", "#8b8172", "#8f8576", "#766d60"]
	for k in 4:
		var a := beira[k]
		var b := beira[k + 1]
		if lado > 0:
			m.triangulo(b, a, meio, Color(cores[k]))
		else:
			m.triangulo(a, b, meio, Color(cores[k]))
	var ponta := Vector3(0, 0, r * 0.5)  # a fenda entre as duas
	if lado > 0:
		m.triangulo(meio, beira[0], ponta, Color("#5d564b"))
		m.triangulo(beira[4], meio, ponta, Color("#5d564b"))
	else:
		m.triangulo(beira[0], meio, ponta, Color("#6a6256"))
		m.triangulo(meio, beira[4], ponta, Color("#6a6256"))
	return m.malha()

static func _disco(raio: float, fundo: float, lados: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = raio * 0.8
	c.bottom_radius = raio
	c.height = fundo
	c.radial_segments = lados
	c.rings = 0
	return c

# A cada passo da física, depois do Ataque.
func passo(dt: float) -> void:
	var fase := _dono.ataque.fase
	if fase == Ataque.Fase.DESCANSA and _era != Ataque.Fase.DESCANSA and _serve(_dono.ataque.golpe):
		_abrir()
	_era = fase
	if aberto:
		resta -= dt
		if resta <= 0 or fase != Ataque.Fase.DESCANSA:
			_fechar()

func _serve(golpe: Dictionary) -> bool:
	if golpe.has("emenda"):  # no meio do combo, não
		return false
	var quais: Array = dados().get("depois_de", [])
	return quais.is_empty() or golpe.get("jeito") in quais

func dura() -> float:
	return dados()["dura"] * (dados().get("furia", 1.0) if _dono.get("furia") == true else 1.0) * (dados().get("batida", 1.0) if _dono.get("bateu") == true else 1.0)

# Pra quem abre por outro motivo que não o fim de um golpe.
func abrir() -> void:
	_abrir()

# Fica parado, de guarda aberta, enquanto o olho estiver aberto.
func _abrir() -> void:
	aberto = true
	resta = dura()
	_dono.ataque.tonto = maxf(_dono.ataque.tonto, resta - _dono.ataque.golpe["descansa"])
	resta = maxf(resta, _dono.ataque.golpe["descansa"] + _dono.ataque.tonto)
	Sons.tocar("olho_abre", _dono.corpo.position + Vector3.UP * 1.5)

func _fechar() -> void:
	aberto = false
	Sons.tocar("olho_fecha", _dono.corpo.position + Vector3.UP * 1.5)

# Bateram com ele fechado: faísca, tinido, e a pálpebra treme.
func resvalar(de: Vector3) -> void:
	var pra := _dono._longe_de(de) * -1.0
	var onde := _dono.corpo.position + pra * _dono.corpo.largura * 0.5 + Vector3.UP * minf(_dono.corpo.altura * 0.45, 1.3)
	Lascas.faisca(_dono.get_parent(), onde, pra)
	Sons.tocar("resvala", onde)
	_pisca = PISCA_S
	if Jogo.tempo - _falou_em >= FALA_A_CADA or Jogo.tempo < _falou_em:
		_falou_em = Jogo.tempo
		Eventos.aviso.emit(dados().get("aviso", AVISO))

func _process(dt: float) -> void:
	if not is_instance_valid(_dono):  # o corpo está caindo: fica fechado
		_p = 0.0
		set_process(false)
		for no: Node3D in [_clarao, _luz, _globo]:
			no.visible = false
		return
	_pisca = maxf(0.0, _pisca - dt)
	_p = move_toward(_p, 1.0 if aberto and _dono.vida > 0 else 0.0, dt * (7.0 if aberto else 9.0))
	_vestir()

func _vestir() -> void:
	var r: float = dados()["raio"]
	var fresta := 0.1 if _pisca > 0 else 0.0
	for k in 2:
		var lado := 1.0 - 2.0 * k
		_palpebras[k].position.y = r * 0.86 * maxf(_p, fresta) * lado
		_palpebras[k].scale.y = 1.0 - 0.66 * _p
	_globo.visible = _p > 0.01 or _pisca > 0
	_clarao.visible = _p > 0.01
	if _p > 0.01:
		_clarao.material_override.set_shader_parameter("forca", _p)
	_luz.visible = _p > 0.01
	_luz.light_energy = 2.4 * _p
