extends Node3D
class_name Jogador

@export var velocidade_andar := 4.2
@export var velocidade_correr := 7.0
@export var estamina_max := 14.0
@export var estamina_recupera := 12.0

var corpo: CorpoVoxel
var camera_rig: CameraRig
var mira: Mira
var estamina: float = 14.0

func _ready() -> void:
	estamina = estamina_max
	corpo = get_node("Corpo") as CorpoVoxel
	camera_rig = get_node("CameraRig") as CameraRig
	mira = load("res://scripts/jogador/mira.gd").new()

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
	
	# Quebrar bloco (tecla R)
	if Input.is_action_pressed("quebrar"):
		quebrar_bloco()
	
	# Colocar bloco (botão mouse 2)
	if Input.is_action_pressed("colocar"):
		colocar_bloco()
	
	# Interagir com objetos (tecla E)
	if Input.is_action_pressed("usar"):
		interagir_objeto()
	
	# Save/load game (teclas F5 e F6)
	if Input.is_action_pressed("ui_save"):
		corpo.mundo.salvar()
		print("Jogo salvo!")
	if Input.is_action_pressed("ui_load"):
		corpo.mundo.carregar({})
		print("Jogo carregado!")

func quebrar_bloco() -> void:
	# Usa a mira para obter direção e raycast na grade
	var origem: Vector3 = corpo.position + Vector3(0, 1.5, 0) # altura dos olhos
	var direcao: Vector3 = camera_rig.direcao(Vector2.ZERO) # direção para frente
	
	var resultado: Dictionary = mira.raio(origem, direcao, 5.0)
	
	if resultado.has("bloco"):
		var bloco_pos: Vector3i = resultado["bloco"]
		# Remove o bloco (seta id = 0 = ar)
		corpo.mundo.definir_bloco(bloco_pos, 0)
		# Reduz estamina ao quebrar
		if estamina > 0:
			estamina = max(0, estamina - 1.0)

func colocar_bloco() -> void:
	# Usa a mira para obter direção e raycast na grade
	var origem: Vector3 = corpo.position + Vector3(0, 1.5, 0) # altura dos olhos
	var direcao: Vector3 = camera_rig.direcao(Vector2.ZERO) # direção para frente
	
	var resultado: Dictionary = mira.raio(origem, direcao, 5.0)
	
	if resultado.has("bloco"):
		var bloco_pos: Vector3i = resultado["bloco"]
		# Coloca um novo bloco (id = 1 = TERRA/bloco comum)
		corpo.mundo.definir_bloco(bloco_pos, 1)
		# Gasta um pouco de estamina
		if estamina > 0:
			estamina = max(0, estamina - 0.5)
		# Solta item com chance pequena ao quebrar
		if estamina > 0 and randf() < 0.1:
			# Em um projeto completo, aqui would ser criado um Item na posição
			print("Item solto!")

func interagir_objeto() -> void:
	# Usa a mira para obter direção e raycast na grade
	var origem: Vector3 = corpo.position + Vector3(0, 1.5, 0) # altura dos olhos
	var direcao: Vector3 = camera_rig.direcao(Vector2.ZERO) # direção para frente
	
	var resultado: Dictionary = mira.raio(origem, direcao, 5.0)
	
	if resultado.has("bloco"):
		var bloco_pos: Vector3i = resultado["bloco"]
		var id_bloco: int = corpo.mundo.bloco(bloco_pos)
		# Verifica se o bloco é um objeto interativo
		match id_bloco:
			corpo.mundo.Bloco.FORNO:
				print("Acessando forno...")
				# Aqui seria aberto o UI do forno
			corpo.mundo.Bloco.MESA_CRAFT:
				print("Abrindo mesa de craft...")
				# Aqui seria aberto o grid de crafting
			corpo.mundo.Bloco.BAÚ:
				print("Abrindo baú...")
				# Aqui seria aberto o inventory do baú