extends Node3D
class_name Jogador

const OLHOS := Vector3(0, 1.62, 0)
const FOLEGO_PRA_CORRER := 2.0  # cansou de vez: espera recuperar isto

@export var velocidade_andar := 4.2
@export var velocidade_correr := 7.0
@export var estamina_max := 14.0
@export var estamina_recupera := 12.0

var corpo: CorpoVoxel
var camera_rig: CameraRig
var boneco: Boneco
var estamina := 14.0
var _cansado := false

func montar(mundo: Mundo) -> void:
	corpo = CorpoVoxel.new()
	corpo.mundo = mundo
	corpo.position = Vector3(64.5, mundo.altura(64, 64), 64.5)
	camera_rig = CameraRig.new()
	camera_rig.mundo = mundo
	boneco = Boneco.new()
	boneco.montar()
	for no: Node in [corpo, camera_rig, boneco]:
		add_child(no)
	camera_rig.seguir(corpo.position + OLHOS, 1.0)

func _physics_process(dt: float) -> void:
	if dt <= 0:
		return
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	var correndo := _folego(Input.is_action_pressed("correr") and entrada != Vector2.ZERO, dt)
	var dir := camera_rig.direcao(entrada)
	corpo.mover(dir * (velocidade_correr if correndo else velocidade_andar), dt)
	if boneco != null:
		_mover_boneco(dir, correndo, dt)

func _process(dt: float) -> void:
	camera_rig.seguir(corpo.position + OLHOS, dt)
	boneco.visible = camera_rig.modo == CameraRig.Modo.TERCEIRA

func _folego(quer_correr: bool, dt: float) -> bool:
	if estamina <= 0:
		_cansado = true
	elif estamina >= FOLEGO_PRA_CORRER:
		_cansado = false
	if quer_correr and not _cansado:
		estamina = maxf(0, estamina - dt)
		return true
	estamina = minf(estamina_max, estamina + estamina_recupera * dt)
	return false

func _mover_boneco(dir: Vector3, correndo: bool, dt: float) -> void:
	boneco.position = boneco.position.lerp(corpo.position, 1.0 - exp(-25.0 * dt))
	if dir != Vector3.ZERO:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(dir.x, dir.z), minf(1.0, dt * 12.0))
	boneco.animar(dt, dir != Vector3.ZERO, correndo, 0.0)
