extends Node3D
class_name NoChao
# Como um item solto se mostra: do tamanho certo pro formato dele, deitado se é comprido, caindo aos tombos, quicando, e depois girando devagar rente ao chão. O metal reluz de vez em quando.

const LARGO := 0.29      # m, a maior medida de um cubo no chão
const COMPRIDO := 0.78   # e a de uma espada
const FOLGA := 0.07      # do chão até o ponto mais baixo dele
const BALANCO := 0.025
const EMPINA := 0.26     # rad: o comprido fica com a ponta um pouco pra cima
const VOLTA := 0.45      # quanto da queda ele devolve ao bater
const RELUZ_S := 0.42
const DE_LONGE := 14.0   # m: além disto o reflexo nem se vê

static var _formas: Dictionary = {}   # malha -> [pose, meia altura, pontos do metal]
static var _estrela: ArrayMesh

var peca := MeshInstance3D.new()
var _corpo := Node3D.new()
var _reflexo: MeshInstance3D          # só no que tem metal
var _meia := 0.0
var _pontos := PackedVector3Array()
var _alto := 0.0         # do quique, contado do lugar de repouso
var _sobe := 0.0
var _tomba := 0.0
var _falta := randf_range(0.6, 3.0)   # s até reluzir de novo; abaixo de zero, está reluzindo
var _fase := randf() * TAU

func _init(malha: ArrayMesh) -> void:
	var forma := _forma(malha)
	_meia = forma[1]
	_pontos = forma[2]
	peca.mesh = malha
	peca.transform = forma[0]
	add_child(_corpo)
	_corpo.add_child(peca)
	rotation.y = randf() * TAU
	if not _pontos.is_empty():
		_reflexo = MeshInstance3D.new()
		_reflexo.mesh = _da_estrela()
		_reflexo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_reflexo.visible = false
		_corpo.add_child(_reflexo)
	_assentar()

# Preso numa coisa (a flecha): no tamanho de verdade, parado, sem tombo.
func prender(lugar: Transform3D, dentro: Transform3D) -> void:
	transform = lugar
	_corpo.transform = Transform3D.IDENTITY
	peca.transform = dentro
	if _reflexo != null:
		_reflexo.visible = false

func bater(queda: float) -> void:
	if queda > 2.0:
		_sobe = queda * VOLTA

func passar(dt: float, caindo: bool) -> void:
	rotation.y += dt * 0.9
	_fase += dt * 2.2
	if _sobe != 0.0 or _alto > 0.0:
		_sobe -= 16.0 * dt
		_alto += _sobe * dt
		if _alto <= 0.0:
			_alto = 0.0
			_sobe = -_sobe * VOLTA if _sobe < -1.2 else 0.0
	if caindo or _alto > 0.02:
		_tomba += dt * 7.0
	else:
		_tomba = wrapf(_tomba, -PI, PI) * exp(-9.0 * dt)
	_assentar()
	if _reflexo != null:
		_reluzir(dt)

func _assentar() -> void:
	_corpo.rotation.x = _tomba
	position.y = _meia + FOLGA + BALANCO * (1.0 + sin(_fase)) + _alto

func _reluzir(dt: float) -> void:
	_falta -= dt
	if _falta > 0.0:
		return
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if not _reflexo.visible:
		if camera == null or camera.global_position.distance_to(global_position) > DE_LONGE or not _tem_luz():
			_falta = randf_range(0.5, 1.0)
			return
		_falta = 0.0
		_reflexo.visible = true
		_reflexo.position = peca.transform * _pontos[randi() % _pontos.size()]
	var quanto := -_falta / RELUZ_S
	_reflexo.scale = Vector3.ONE * maxf(0.01, sin(clampf(quanto, 0.0, 1.0) * PI))
	if quanto >= 1.0:
		_reflexo.visible = false
		_falta = randf_range(1.8, 4.2)

# Reflexo pede luz: a do sol, ou a que a pessoa carrega.
func _tem_luz() -> bool:
	if not Relogio.e_noite() and Jogo.mundo.camada(global_position) != Mundo.SEM_SOL:
		return true
	return is_instance_valid(Jogo.jogador) and Jogo.jogador.alumia()

static func _forma(malha: ArrayMesh) -> Array:
	if _formas.has(malha):
		return _formas[malha]
	var caixa := malha.get_aabb()
	var tam := caixa.size
	var medidas := [tam.x, tam.y, tam.z]
	medidas.sort()
	var cheio: float = clampf((medidas[1] / medidas[2] - 0.25) / 0.55, 0.0, 1.0)  # 0 = uma vara; 1 = um cubo
	var giro := Basis.IDENTITY
	if tam.y == medidas[2] and (cheio < 0.45 or medidas[0] < medidas[2] * 0.24):  # de pé, e comprido ou chato: deita na face mais larga
		giro = Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP) if tam.z < tam.x else Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
		giro = Basis(Vector3.BACK, EMPINA) * giro
	giro = giro.scaled(Vector3.ONE * lerpf(COMPRIDO, LARGO, cheio) / medidas[2])
	var pose := Transform3D(giro, -(giro * caixa.get_center()))
	_formas[malha] = [pose, (pose * caixa).size.y / 2.0, _do_metal(malha)]
	return _formas[malha]

# Uns pontos do que nela é polido: é ali que o reflexo aparece.
static func _do_metal(malha: ArrayMesh) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	for s in malha.get_surface_count():
		if malha.surface_get_material(s) == Malha.material():
			var arr := malha.surface_get_arrays(s)
			var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var todos := range(cores.size()).filter(func(i: int) -> bool: return Malha.brilha(cores[i]))
			for k in range(0, todos.size(), maxi(1, todos.size() / 16)):
				pontos.append(arr[Mesh.ARRAY_VERTEX][todos[k]])
	return pontos

# Quatro pontas, sempre de frente pra quem olha.
static func _da_estrela() -> ArrayMesh:
	if _estrela == null:
		var tinta := StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tinta.albedo_color = Color("#fffdf0")
		tinta.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		tinta.billboard_keep_scale = true
		tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
		var m := Malha.new()
		for k in 4:
			var ponta := Vector3.UP.rotated(Vector3.BACK, k * PI / 2.0)
			var lado := ponta.rotated(Vector3.BACK, PI / 2.0)
			var longe := 0.085 if k % 2 == 0 else 0.055
			m.triangulo((ponta + lado) * 0.011 + Vector3.BACK * 0.04, ponta * longe + Vector3.BACK * 0.04, (ponta - lado) * 0.011 + Vector3.BACK * 0.04, Color.WHITE)
			m.triangulo((ponta + lado) * 0.011 + Vector3.BACK * 0.04, (ponta - lado) * 0.011 + Vector3.BACK * 0.04, Vector3.BACK * 0.04, Color.WHITE)
		_estrela = m.fechar(null, tinta)
	return _estrela
