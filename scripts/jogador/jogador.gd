extends Node3D
class_name Jogador

@export var velocidade_andar := 4.2
@export var velocidade_correr := 7.0
@export var estamina_max := 14.0
@export var estamina_recupera := 12.0

var corpo: CorpoVoxel
var camera_rig: CameraRig
var estamina: float = 14.0

func _ready() -> void:
	estamina = estamina_max

func _physics_process(delta: float) -> void:
	if delta <= 0:
		return
	
	var entrada := Vector2.ZERO
	if Input.is_action_pressed("mover_frente"):
		entrada.y -= 1
	if Input.is_action_pressed("mover_tras"):
		entrada.y += 1
	if Input.is_action_pressed("mover_esquerda"):
		entrada.x -= 1
	if Input.is_action_pressed("mover_direita"):
		entrada.x += 1
	
	entrada = entrada.normalized() if entrada.length() > 0 else Vector2.ZERO
	
	var correndo := false
	if Input.is_action_pressed("correr") and entrada.length() > 0 and estamina > 0:
		correndo = true
		estamina = max(0, estamina - delta)
	elif estamina < estamina_max:
		estamina = min(estamina_max, estamina + estamina_recupera * delta)
	
	var vel := velocidade_correr if correndo else velocidade_andar
	var dir_mundo := camera_rig.direcao(entrada)
	var desejo := dir_mundo * vel
	
	corpo.mover(desejo, delta)
