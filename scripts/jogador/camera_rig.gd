extends Node3D
class_name CameraRig

enum Modo { PRIMEIRA, TERCEIRA }

const DIST_MIN := 6.0
const DIST_MAX := 24.0

@export var fov := 60.0
@export var sensibilidade := 0.003

var modo := Modo.PRIMEIRA
var distancia := 10.0
var mundo: Mundo
var camera := Camera3D.new()
var _yaw := 0.0
var _pitch := 0.0

func _init() -> void:
	add_child(camera)

func _ready() -> void:
	camera.fov = fov
	camera.near = 0.05
	camera.far = 400.0
	camera.make_current()
	soltar_ou_prender_mouse()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if modo == Modo.PRIMEIRA or Input.is_action_pressed("girar"):
			girar(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.shift_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			aproximar(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aproximar(-1)
	elif event.is_action_pressed("camera"):
		alternar()

func girar(delta: Vector2) -> void:
	_yaw = wrapf(_yaw - delta.x * sensibilidade, -PI, PI)
	var limite := Vector2(-1.5, 1.5) if modo == Modo.PRIMEIRA else Vector2(-1.4, -0.1)
	_pitch = clampf(_pitch - delta.y * sensibilidade, limite.x, limite.y)

func aproximar(passos: int) -> void:
	if modo == Modo.TERCEIRA:
		distancia = clampf(distancia - passos * 2.0, DIST_MIN, DIST_MAX)

func alternar() -> void:
	modo = Modo.TERCEIRA if modo == Modo.PRIMEIRA else Modo.PRIMEIRA
	_pitch = -0.6 if modo == Modo.TERCEIRA else 0.0
	soltar_ou_prender_mouse()

# Mouse preso só em 1ª pessoa e com o jogo rodando.
func soltar_ou_prender_mouse() -> void:
	var preso := modo == Modo.PRIMEIRA and not Jogo.pausado
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if preso else Input.MOUSE_MODE_VISIBLE

# (0,-1) = frente da câmera; (1,0) = direita.
func direcao(entrada: Vector2) -> Vector3:
	return (Basis(Vector3.UP, _yaw) * Vector3(entrada.x, 0, entrada.y)).normalized()

# Pra onde o jogador aponta: centro da tela em 1ª pessoa, mouse em 3ª.
func raio_mira() -> Dictionary:
	if modo == Modo.TERCEIRA and DisplayServer.get_name() != "headless":
		var mouse := get_viewport().get_mouse_position()
		return {"origem": camera.project_ray_origin(mouse), "dir": camera.project_ray_normal(mouse)}
	return {"origem": camera.global_position, "dir": -camera.global_basis.z}

func seguir(olhos: Vector3, dt: float) -> void:
	# a altura chega suave, pra subir bloco não dar tranco
	var y := lerpf(position.y, olhos.y, 1.0 - exp(-18.0 * dt)) if absf(position.y - olhos.y) < 2.0 else olhos.y
	position = Vector3(olhos.x, y, olhos.z)
	rotation = Vector3(_pitch, _yaw, 0)
	camera.position.z = _recuo() if modo == Modo.TERCEIRA else 0.0

# Bloco entre a câmera e o jogador: a câmera chega mais perto.
func _recuo() -> float:
	var tras := Basis.from_euler(rotation).z
	var d := 0.5
	while mundo != null and d < distancia:
		if mundo.solido(Vector3i((position + tras * (d + 0.4)).floor())):
			return d
		d += 0.25
	return distancia
