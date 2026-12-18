extends Node3D

class_name CameraRig

enum Modo { PRIMEIRA, TERCEIRA }

var modo := Modo.PRIMEIRA
var sensibilidade := 0.005
var _yaw := 0.0
var _pitch := 0.0
var distancia_camara := 8.0

# --- FOV vertical 60° (exportado para a inspeção) ---
@export var fov := 60.0

var camera: Camera3D = null

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.current = true
	camera.fov = fov
	add_child(camera)
	_atualizar_camera()

func _process(delta: float) -> void:
	_atualizar_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_yaw -= event.relative.x * sensibilidade
		_pitch -= event.relative.y * sensibilidade
		_pitch = clamp(_pitch, -1.5, 1.5)

func girar(delta: Vector2) -> void:
	_yaw -= delta.x * sensibilidade
	_pitch -= delta.y * sensibilidade
	_pitch = clamp(_pitch, -1.5, 1.5)

func aproximar(passos: int) -> void:
	if modo == Modo.TERCEIRA:
		distancia_camara = max(6.0, distancia_camara - passos * 2.0)
		distancia_camara = min(24.0, distancia_camara)

func alternar() -> void:
	modo = Modo.TERCEIRA if modo == Modo.PRIMEIRA else Modo.PRIMEIRA
	if modo == Modo.PRIMEIRA:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func direcao(entrada: Vector2) -> Vector3:
	# entrada: x = direita/esquerda (-1 a 1), y = frente/trás (-1 a 1)
	# (0,-1) = frente no eixo -Z do mundo (dependendo da rotação da câmera)
	var forward := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	return (forward * -entrada.y + right * entrada.x).normalized()

func _atualizar_camera() -> void:
	if camera == null:
		return
	camera.position = position
	camera.rotation_degrees = Vector3(_pitch * 180.0 / PI, _yaw * 180.0 / PI, 0.0)
