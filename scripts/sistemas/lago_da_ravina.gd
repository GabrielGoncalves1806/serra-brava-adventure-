extends Node3D
class_name LagoDaRavina
# O lago no fundo da ravina: o espelho da água, que a MalhaAgua não desenha tão fundo, e um cardume de peixes que brilham. Fogem de quem chega perto, e de vez em quando um pula.

const NIVEL := 0.86        # da célula de cima
const QUANTOS := 9
const VE_ATE := 34.0       # m: mais longe, nem se mexem
const FOGE_DE := 3.6
const CALMO := 0.9         # m/s
const FUGINDO := 3.6
const PULA_A_CADA := [7.0, 16.0]
const PULO_S := 0.75
const CORES := [Color("#35f0d8"), Color("#58a8ff"), Color("#9cf04a")]
const ACESO := 1.6         # passa um pouco do branco, pra pegar o brilho do ambiente. Mais que isto, no OpenGL do celular a cor some

static var _pele: StandardMaterial3D

var meio := Vector3.ZERO
var _celulas: Array = []
var _tem := {}             # Vector2i da coluna -> true
var _mundo: Mundo
var _espelho := MeshInstance3D.new()
var _cardume := MultiMeshInstance3D.new()
var _peixes: Array[Dictionary] = []   # {p: Vector2, rumo: float, nada: float, fundo: float, fase: float, pula: s que falta do pulo}
var _pula_em := 5.0
var _t := 0.0
var _sorte := RandomNumberGenerator.new()

# lago = {celulas: as de cima da água, meio}
func montar(mundo: Mundo, lago: Dictionary) -> void:
	_mundo = mundo
	_celulas = lago["celulas"]
	meio = lago["meio"]
	_sorte.seed = hash(_celulas[0])
	for p: Vector3i in _celulas:
		_tem[Vector2i(p.x, p.z)] = true
	_espelho.material_override = pele()
	_espelho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_espelho.visibility_range_end = VE_ATE * 2.0
	add_child(_espelho)
	_cardume.multimesh = MultiMesh.new()
	_cardume.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_cardume.multimesh.use_colors = true
	_cardume.multimesh.mesh = _peixe()
	_cardume.multimesh.instance_count = QUANTOS
	_cardume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cardume.visibility_range_end = VE_ATE
	_cardume.custom_aabb = AABB(meio - Vector3(12, 4, 12), Vector3(24, 8, 24))
	add_child(_cardume)
	for k in QUANTOS:
		var c: Vector3i = _celulas[_sorte.randi() % _celulas.size()]
		_peixes.append({"p": Vector2(c.x + 0.5, c.z + 0.5), "rumo": _sorte.randf() * TAU, "nada": CALMO, "fundo": _sorte.randf_range(0.35, 1.0), "fase": _sorte.randf() * TAU, "pula": 0.0, "grande": _sorte.randf_range(0.8, 1.35)})
		_cardume.multimesh.set_instance_color(k, CORES[k % CORES.size()])
	_encher()
	Eventos.bloco_mudou.connect(_ao_mudar)
	mundo.agua_mudou.connect(_ao_mudar)
	mundo.recarregado.connect(_encher)

func _ao_mudar(p: Vector3i) -> void:
	if p.y == _celulas[0].y and _tem.has(Vector2i(p.x, p.z)):
		_encher()

# Só onde ainda tem água: quem aterrou um canto não vê espelho em cima da terra.
func _encher() -> void:
	var m := Malha.new()
	var y: float = _celulas[0].y + NIVEL
	for p: Vector3i in _celulas:
		if _mundo.bloco(p) != Mundo.Bloco.AGUA:
			continue
		var cantos := [Vector3(p.x, y, p.z), Vector3(p.x + 1, y, p.z), Vector3(p.x + 1, y, p.z + 1), Vector3(p.x, y, p.z + 1)]
		m.quadro(cantos, Vector3.UP, cantos.map(_tom))
	_espelho.mesh = m.fechar()

# Escura no meio, clara na beira, sem emenda de um quadro pro outro.
func _tom(q: Vector3) -> Color:
	var fora := clampf(Vector2(q.x - meio.x, q.z - meio.z).length() / 7.0, 0.0, 1.0)
	return Color("#0c5570").lerp(Color("#36aaa4"), clampf(fora * fora + 0.10 * sin(q.x * 0.9 + q.z * 0.6), 0.0, 1.0))

static func pele() -> StandardMaterial3D:
	if _pele == null:
		_pele = StandardMaterial3D.new()
		_pele.vertex_color_use_as_albedo = true
		_pele.vertex_color_is_srgb = true
		_pele.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pele.albedo_color = Color(1, 1, 1, 0.62)
		_pele.roughness = 0.08
		_pele.metallic_specular = 0.7
		_pele.emission_enabled = true
		_pele.emission = Color(0.01, 0.09, 0.10)
		_pele.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _pele

func _process(dt: float) -> void:
	var j := Jogo.jogador
	if j == null or j.corpo == null or j.corpo.position.distance_to(meio) > VE_ATE or Jogo.pausado:
		return
	_t += dt
	_pula_em -= dt
	if _pula_em <= 0.0:
		_pula_em = _sorte.randf_range(PULA_A_CADA[0], PULA_A_CADA[1])
		_peixes[_sorte.randi() % QUANTOS]["pula"] = PULO_S
	for k in QUANTOS:
		_nadar(k, dt)

func _nadar(k: int, dt: float) -> void:
	var q := _peixes[k]
	var aqui: Vector2 = q["p"]
	var perigo := Vector2.ZERO
	for quem: Pessoa in Jogo.pessoas:
		if is_instance_valid(quem) and absf(quem.corpo.position.y - meio.y) < 3.0:
			var falta := aqui - Vector2(quem.corpo.position.x, quem.corpo.position.z)
			if falta.length() < FOGE_DE:
				perigo += falta.normalized()
	var quer: float = q["rumo"] + sin(_t * 0.7 + q["fase"]) * 0.9 * dt
	if perigo != Vector2.ZERO:
		quer = lerp_angle(quer, perigo.angle(), minf(1.0, dt * 9.0))
	q["nada"] = move_toward(q["nada"], FUGINDO if perigo != Vector2.ZERO else CALMO, dt * (14.0 if perigo != Vector2.ZERO else 1.6))
	var vai := aqui + Vector2.from_angle(quer) * float(q["nada"]) * dt
	var bico := aqui + Vector2.from_angle(quer) * (0.55 + float(q["nada"]) * 0.22)
	if not _na_agua(bico):  # a beira: vira pro meio
		quer = lerp_angle(quer, (Vector2(meio.x, meio.z) - aqui).angle() + sin(q["fase"]) * 0.7, minf(1.0, dt * 6.0))
	if _na_agua(vai):
		q["p"] = vai
	q["rumo"] = quer
	var y: float = _celulas[0].y + NIVEL - float(q["fundo"]) + sin(_t * 1.1 + q["fase"]) * 0.06
	var empina := 0.0
	if q["pula"] > 0.0:
		var antes: float = q["pula"]
		q["pula"] = maxf(0.0, antes - dt)
		var parte := 1.0 - float(q["pula"]) / PULO_S
		y = lerpf(y, _celulas[0].y + NIVEL - 0.1, minf(1.0, sin(parte * PI) * 3.0)) + sin(parte * PI) * 0.75
		empina = cos(parte * PI) * 1.0
		if antes == PULO_S or q["pula"] == 0.0:
			Sons.tocar("passo_agua", Vector3(q["p"].x, _celulas[0].y + 1.0, q["p"].y))
	var abana := sin(_t * (5.0 + float(q["nada"]) * 4.0) + q["fase"]) * 0.22
	var base := Basis(Vector3.UP, -quer + abana) * Basis(Vector3.BACK, empina)
	_cardume.multimesh.set_instance_transform(k, Transform3D(base.scaled_local(Vector3.ONE * float(q["grande"])), Vector3(q["p"].x, y, q["p"].y)))

func _na_agua(p: Vector2) -> bool:
	var c := Vector2i(p.floor())
	return _tem.has(c) and _mundo.bloco(Vector3i(c.x, _celulas[0].y, c.y)) == Mundo.Bloco.AGUA

# Nada pra +x. A cor vem de cada um; daqui saem só o claro e o escuro. Brilha por conta própria.
static func _peixe() -> ArrayMesh:
	var molde := Molde.pronto(["peixe que brilha"], func() -> Molde:
		var m := Molde.new()
		Torno.tubo(m, PackedVector3Array([Vector3(0.21, 0.0, 0), Vector3(0.11, 0.012, 0), Vector3(-0.02, 0.012, 0), Vector3(-0.15, 0.0, 0)]), [0.0, 0.052, 0.066, 0.016], 5, [Color(0.95, 0.95, 0.95), Color(0.75, 0.75, 0.75), Color(0.55, 0.55, 0.55)])
		for lado: float in [-1.0, 1.0]:  # rabo, barbatana de cima e as de lado
			m.triangulo(Vector3(-0.13, 0, 0), Vector3(-0.27, 0.10 * lado, 0.0), Vector3(-0.21, 0.0, 0), Color(0.9, 0.9, 0.9))
			m.triangulo(Vector3(-0.13, 0, 0), Vector3(-0.21, 0.0, 0), Vector3(-0.27, 0.10 * lado, 0.0), Color(0.9, 0.9, 0.9))
			m.triangulo(Vector3(0.05, -0.01, 0.05 * lado), Vector3(-0.04, -0.04, 0.12 * lado), Vector3(-0.02, -0.01, 0.05 * lado), Color(0.8, 0.8, 0.8))
			m.triangulo(Vector3(0.05, -0.01, 0.05 * lado), Vector3(-0.02, -0.01, 0.05 * lado), Vector3(-0.04, -0.04, 0.12 * lado), Color(0.8, 0.8, 0.8))
		m.triangulo(Vector3(0.05, 0.07, 0), Vector3(-0.07, 0.13, 0), Vector3(-0.06, 0.06, 0), Color(0.85, 0.85, 0.85))
		m.triangulo(Vector3(0.05, 0.07, 0), Vector3(-0.06, 0.06, 0), Vector3(-0.07, 0.13, 0), Color(0.85, 0.85, 0.85))
		return m)
	var malha := molde.malha()
	var tinta: StandardMaterial3D = Malha.material_aceso().duplicate()
	tinta.albedo_color = Color(ACESO, ACESO, ACESO)
	malha.surface_set_material(0, tinta)
	return malha
