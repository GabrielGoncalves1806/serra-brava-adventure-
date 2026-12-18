extends RefCounted

const ANDAR := 4.2
const CORRER := 7.0

func _jogador_com_corpo() -> Object:
	var script: Script = load("res://scripts/jogador/jogador.gd")
	var j: Object = script.new()
	var corpo_script: Script = load("res://scripts/jogador/corpo_voxel.gd")
	var corpo: Object = corpo_script.new()
	var mundo_script: Script = load("res://scripts/mundo/mundo.gd")
	var mundo: Object = mundo_script.new()
	corpo.mundo = mundo
	j.corpo = corpo
	var cam_script: Script = load("res://scripts/jogador/camera_rig.gd")
	var cam: Object = cam_script.new()
	j.camera_rig = cam
	return j

func test_andar_distancia_2s() -> bool:
	var j: Object = _jogador_com_corpo()
	var corpo: Object = j.corpo
	corpo.position = Vector3(64, 1, 64)
	Input.action_press("mover_frente")
	for i in range(120):
		j.call("_physics_process", 1/60.0)
	Input.action_release("mover_frente")
	var dist: float = abs(corpo.position.z - 64)
	return dist >= 7.5 and dist <= 9.3

func test_correr_gasta_estamina() -> bool:
	var j: Object = _jogador_com_corpo()
	var estamina_ini: float = j.estamina
	Input.action_press("mover_frente")
	Input.action_press("correr")
	for i in range(60):
		j.call("_physics_process", 1/60.0)
	Input.action_release("mover_frente")
	Input.action_release("correr")
	return j.estamina < estamina_ini

func test_estamina_recupera() -> bool:
	var j: Object = _jogador_com_corpo()
	Input.action_press("mover_frente")
	Input.action_press("correr")
	for i in range(60):
		j.call("_physics_process", 1/60.0)
	Input.action_release("mover_frente")
	Input.action_release("correr")
	var estamina_gasta: float = j.estamina
	for i in range(120):
		j.call("_physics_process", 1/60.0)
	return j.estamina > estamina_gasta