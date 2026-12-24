extends Node3D
class_name Jogador

const OLHOS := Vector3(0, 1.62, 0)
const FOLEGO_PRA_CORRER := 2.0  # cansou de vez: espera recuperar isto
const ALCANCE := 6.0
const ENTRE_GOLPES := 0.42
const ENTRE_BLOCOS := 0.25

@export var velocidade_andar := 4.2
@export var velocidade_correr := 7.0
@export var estamina_max := 14.0
@export var estamina_recupera := 12.0

var corpo: CorpoVoxel
var camera_rig: CameraRig
var boneco: Boneco
var inventario := Inventario.new()
var acoes := Acoes.new()
var interacao := Interacao.new(self)
var contorno := Contorno.new()
var alvo: Dictionary = {}:  # o que está na mira, no formato de Mira.raio
	get:
		var o: Variant = alvo.get("objeto")
		return {} if typeof(o) == TYPE_OBJECT and not is_instance_valid(o) else alvo
var selecionado := 0
var estamina := 14.0
var status := Status.new()
var _mira := Mira.new()
var _cansado := false
var _espera_golpe := 0.0
var _espera_bloco := 0.0
var _golpe := 0.0

func montar(mundo: Mundo) -> void:
	corpo = CorpoVoxel.new()
	corpo.mundo = mundo
	corpo.position = Vector3(64.5, mundo.altura(64, 64), 64.5)
	camera_rig = CameraRig.new()
	camera_rig.mundo = mundo
	_mira.mundo = mundo
	acoes.mundo = mundo
	boneco = Boneco.new()
	boneco.montar()
	boneco.position = corpo.position
	for no: Node in [corpo, camera_rig, boneco, contorno, status]:
		add_child(no)
	camera_rig.seguir(corpo.position + OLHOS, 1.0)
	Eventos.inventario_mudou.connect(_ao_mudar_mao)
	add_to_group("persistente")

func mao() -> StringName:
	var s: Variant = inventario.slots[selecionado]
	return &"" if s == null else s["id"]

func tirar_da_mao() -> bool:
	var s: Variant = inventario.slots[selecionado]
	if s == null:
		return false
	s["n"] -= 1
	if s["n"] <= 0:
		inventario.slots[selecionado] = null
	Eventos.inventario_mudou.emit()
	return true

func selecionar(i: int) -> void:
	selecionado = posmod(i, Inventario.BARRA)
	Eventos.inventario_mudou.emit()

func ocupa(p: Vector3i) -> bool:
	var m := corpo.largura / 2.0
	var caixa := AABB(corpo.position - Vector3(m, 0, m), Vector3(corpo.largura, corpo.altura, corpo.largura))
	return caixa.intersects(AABB(Vector3(p), Vector3.ONE))

func _ao_mudar_mao() -> void:
	acoes.mao = mao()
	boneco.equipar(mao())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_6:
		selecionar(event.physical_keycode - KEY_1)
	elif event is InputEventMouseButton and event.pressed and not event.shift_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			selecionar(selecionado + 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			selecionar(selecionado - 1)

func _physics_process(dt: float) -> void:
	if dt <= 0:
		return
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	var correndo := _folego(Input.is_action_pressed("correr") and entrada != Vector2.ZERO, dt)
	var velocidade := velocidade_correr if correndo else velocidade_andar
	if status.fome <= 0:
		velocidade *= 0.7
	var dir := camera_rig.direcao(entrada)
	corpo.mover(dir * velocidade, dt)
	if boneco != null:
		_mirar()
		_agir(dt)
		_mover_boneco(dir, correndo, dt)

func _process(dt: float) -> void:
	camera_rig.seguir(corpo.position + OLHOS, dt)
	boneco.visible = camera_rig.modo == CameraRig.Modo.TERCEIRA
	if status.vida <= 0:
		renascer()

# O alcance conta a partir do jogador, não da câmera.
func _mirar() -> void:
	var raio := camera_rig.raio_mira()
	var recuo: float = camera_rig.camera.position.z
	alvo = _mira.raio(raio["origem"], raio["dir"], ALCANCE + recuo * 1.5)
	if not alvo.is_empty():
		var centro := Vector3(alvo["bloco"]) + Vector3.ONE * 0.5
		if centro.distance_to(corpo.position + Vector3.UP) > ALCANCE:
			alvo = {}
	contorno.mostrar(alvo)

func _agir(dt: float) -> void:
	_espera_golpe = maxf(0, _espera_golpe - dt)
	_espera_bloco = maxf(0, _espera_bloco - dt)
	_golpe = maxf(0, _golpe - dt / 0.35)
	var problema := ""
	# em 3ª pessoa o mouse é livre: clique na barra não é golpe
	if camera_rig.modo == CameraRig.Modo.TERCEIRA and get_viewport().gui_get_hovered_control() != null:
		return
	if _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("food"):
		_espera_golpe = 0.9
		problema = status.comer(mao())
		if problema == "":
			tirar_da_mao()
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and mao() == &"enxada" and alvo.get("normal") == Vector3i.UP:
		_espera_golpe = ENTRE_GOLPES
		_golpe = 1.0
		problema = interacao.arar()
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("seed") \
			and alvo.get("objeto") is Estrutura and alvo["objeto"].tipo == "canteiro":
		_espera_golpe = ENTRE_GOLPES
		problema = interacao.semear()
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar"):
		_espera_golpe = ENTRE_GOLPES
		_golpe = 1.0
		problema = acoes.golpear(alvo)
	elif _espera_bloco <= 0 and Input.is_action_pressed("colocar"):
		_espera_bloco = ENTRE_BLOCOS
		problema = acoes.colocar(alvo)
	if Input.is_action_just_pressed("interagir"):
		interacao.interagir()
	if Input.is_action_just_pressed("largar"):
		interacao.largar()
	if problema != "":
		Eventos.aviso.emit(problema)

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
	var olha := dir
	if _golpe > 0 and not alvo.is_empty():
		olha = Vector3(alvo["bloco"]) + Vector3.ONE * 0.5 - corpo.position
	if olha.x != 0 or olha.z != 0:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(olha.x, olha.z), minf(1.0, dt * 12.0))
	boneco.animar(dt, dir != Vector3.ZERO, correndo, _golpe)

func id_save() -> StringName:
	return &"jogador"

func salvar() -> Dictionary:
	var p := corpo.position
	return {"pos": [p.x, p.y, p.z], "olhar": [camera_rig._yaw, camera_rig._pitch], "camera": camera_rig.modo,
		"inventario": inventario.salvar(), "selecionado": selecionado, "estamina": estamina}

func carregar(d: Dictionary) -> void:
	if d.is_empty():
		return
	corpo.position = Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
	corpo.velocidade_y = 0.0
	boneco.position = corpo.position
	if camera_rig.modo != int(d["camera"]):
		camera_rig.alternar()
	camera_rig._yaw = d["olhar"][0]
	camera_rig._pitch = d["olhar"][1]
	estamina = d["estamina"]
	selecionado = int(d["selecionado"])
	inventario.carregar(d["inventario"])

func renascer() -> void:
	corpo.position = Vector3(64.5, corpo.mundo.altura(64, 64), 64.5)
	corpo.velocidade_y = 0.0
	status.vida = 100.0
	status.fome = 50.0
	Eventos.aviso.emit("Você desmaiou e acordou no centro da ilha")
