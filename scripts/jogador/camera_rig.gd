extends Node3D
class_name CameraRig

enum Modo { PRIMEIRA, TERCEIRA }

var modo := Modo.PRIMEIRA
var sensibilidade := 0.005
var _yaw := 0.0
var _pitch := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_yaw -= event.relative.x * sensibilidade
		_pitch -= event.relative.y * sensibilidade
		_pitch = clamp(_pitch, -1.5, 1.5)

func direcao(entrada: Vector2) -> Vector3:
	# entrada: x = direita/esquerda (-1 a 1), y = frente/trás (-1 a 1)
	# Retorna vetor no espaço mundo relativo à câmera
	var forward := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	return (forward * -entrada.y + right * entrada.x).normalized()

func girar(delta: Vector2) -> void:
	_yaw -= delta.x
	_pitch -= delta.y
	_pitch = clamp(_pitch, -1.5, 1.5)

func aproximar(passos: int) -> void:
	pass

func alternar() -> void:
	modo = Modo.TERCEIRA if modo == Modo.PRIMEIRA else Modo.PRIMEIRA
