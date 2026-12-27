extends Node3D
class_name CameraRig

enum Modo { PRIMEIRA, TERCEIRA, CIMA }

const ZOOM := {Modo.TERCEIRA: Vector2(3, 12), Modo.CIMA: Vector2(12, 44)}
const INCLINA := {Modo.PRIMEIRA: 0.0, Modo.TERCEIRA: -0.25, Modo.CIMA: -1.15}  # ao entrar no modo
const LIMITE := {Modo.PRIMEIRA: Vector2(-1.5, 1.5), Modo.TERCEIRA: Vector2(-1.3, 0.5)}
const LONGE := 400.0
const ACIMA_DA_CABECA := 0.5  # na 3ª, a mira passa por cima do boneco
const FOLGA_DA_LENTE := 0.15  # m do teto
const VOLTA := 5.0            # quão depressa a de 3ª volta pro lugar: uns 0,5 s

@export var fov_cima := 40.0
@export var sensibilidade := 0.003

var modo := Modo.PRIMEIRA
var distancia := 5.0        # da 3ª pessoa
var distancia_cima := 20.0
var mundo: Mundo
var camera := Camera3D.new()
var _yaw := 0.0
var _pitch := 0.0

func _init() -> void:
	add_child(camera)

func _ready() -> void:
	ajustar_lente()
	camera.near = 0.05
	camera.far = LONGE
	camera.make_current()
	soltar_ou_prender_mouse()

func _unhandled_input(event: InputEvent) -> void:
	if Jogo.pausado:
		return
	if event is InputEventMouseMotion:
		if modo != Modo.CIMA or Input.is_action_pressed("girar"):
			girar(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.shift_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			aproximar(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aproximar(-1)
	elif event.is_action_pressed("camera"):
		alternar()

func girar(delta: Vector2) -> void:
	delta *= sensibilidade * Opcoes.pegar("sensibilidade")
	if Opcoes.pegar("inverter_y"):
		delta.y = -delta.y
	_yaw = wrapf(_yaw - delta.x, -PI, PI)
	if modo != Modo.CIMA:  # de cima o ângulo é fixo
		_pitch = clampf(_pitch - delta.y, LIMITE[modo].x, LIMITE[modo].y)

func aproximar(passos: int) -> void:
	if modo == Modo.TERCEIRA:
		distancia = clampf(distancia - passos, ZOOM[modo].x, ZOOM[modo].y)
	elif modo == Modo.CIMA:
		distancia_cima = clampf(distancia_cima - passos * 3.0, ZOOM[modo].x, ZOOM[modo].y)

func alternar() -> void:
	usar((modo + 1) % Modo.size())

func usar(novo: int) -> void:
	modo = novo as Modo
	_pitch = INCLINA[modo]
	ajustar_lente()
	camera.v_offset = ACIMA_DA_CABECA if modo == Modo.TERCEIRA else 0.0
	soltar_ou_prender_mouse()

# De cima a lente é fixa: o zoom é que aproxima.
func ajustar_lente() -> void:
	camera.fov = fov_cima if modo == Modo.CIMA else float(Opcoes.pegar("campo_visao"))

# O cursor só fica solto na visão de cima e com o jogo pausado.
func soltar_ou_prender_mouse() -> void:
	var preso := modo != Modo.CIMA and not Jogo.pausado and not Toque.usando
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if preso else Input.MOUSE_MODE_VISIBLE

# (0,-1) = frente da câmera; (1,0) = direita.
func direcao(entrada: Vector2) -> Vector3:
	return (Basis(Vector3.UP, _yaw) * Vector3(entrada.x, 0, entrada.y)).normalized()

# Pra onde o jogador aponta: o cursor na visão de cima, o centro da tela nas outras; no modo touch, o dedo em todas.
func raio_mira() -> Dictionary:
	if modo == Modo.CIMA and DisplayServer.get_name() != "headless":
		var mouse := Toque.mira if Toque.usando else get_viewport().get_mouse_position()
		return {"origem": camera.project_ray_origin(mouse), "dir": camera.project_ray_normal(mouse)}
	if Toque.apontando:
		var do_dedo := camera.project_ray_normal(Toque.mira)
		var ate_ele := camera.position.z / do_dedo.dot(-camera.global_basis.z)
		return {"origem": camera.project_ray_origin(Toque.mira) + do_dedo * ate_ele, "dir": do_dedo}
	var dir := -camera.global_basis.z
	# na 3ª começa junto do jogador, senão a mira pega o que está atrás dele
	return {"origem": camera.get_camera_transform().origin + dir * camera.position.z, "dir": dir}

func seguir(olhos: Vector3, dt: float) -> void:
	# a altura chega suave, pra subir bloco não dar tranco
	var y := lerpf(position.y, olhos.y, 1.0 - exp(-18.0 * dt)) if absf(position.y - olhos.y) < 2.0 else olhos.y
	position = Vector3(olhos.x, y, olhos.z)
	rotation = Vector3(_pitch, _yaw, 0)
	var quer := _recuo() if modo != Modo.PRIMEIRA else 0.0
	# chega perto na hora, senão atravessa a parede; e se afasta com calma, senão vai e volta a cada viga e a cada porta
	if modo == Modo.TERCEIRA and quer > camera.position.z:
		var volta := lerpf(camera.position.z, quer, 1.0 - exp(-VOLTA * dt))
		quer = volta if quer - volta > 0.05 else quer
	camera.position.z = quer
	if modo == Modo.TERCEIRA:
		camera.v_offset = _acima(dt)
	Malha.material_que_some().set_shader_parameter("ate_ela", camera.position.z if modo == Modo.TERCEIRA else 0.0)

# Na 3ª a lente fica acima do ponto que ela segue. Com teto baixo ela desce, em vez de entrar na pedra: de lá de dentro se via o céu.
func _acima(dt: float) -> float:
	var giro := Basis.from_euler(rotation)
	var cabe := ACIMA_DA_CABECA
	while mundo != null and cabe > 0.0 and mundo.cheio(position + giro * Vector3(0, cabe + FOLGA_DA_LENTE, camera.position.z)):
		cabe = maxf(0.0, cabe - 0.1)
	return cabe if cabe < camera.v_offset else lerpf(camera.v_offset, cabe, 1.0 - exp(-VOLTA * dt))

func _longe() -> float:
	return distancia_cima if modo == Modo.CIMA else distancia

# Bloco entre a câmera e o jogador: a câmera chega mais perto.
func _recuo() -> float:
	var tras := Basis.from_euler(rotation).z
	var d := 0.5
	while mundo != null and d < _longe():
		var onde := position + tras * (d + 0.4)
		if _rocha(onde) if modo == Modo.CIMA else mundo.cheio(onde):  # de cima a casa se abre, em vez de empurrar a câmera
			return d
		d += 0.25
	return _longe()

func _rocha(onde: Vector3) -> bool:
	if onde.y >= mundo.corte:
		return onde.y > mundo.corte + Masmorras.CAMERA_ATE
	var c := Vector3i(onde.floor())
	return mundo.solido(c) and not Formas.de_obra(mundo.bloco(c))
