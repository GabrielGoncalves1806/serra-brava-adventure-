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
		for chave: String in ["objeto", "bicho"]:
			var o: Variant = alvo.get(chave)
			if typeof(o) == TYPE_OBJECT and not is_instance_valid(o):
				return {}
		return alvo
var selecionado := 0
var estamina := 14.0
var status := Status.new()
var _mira := Mira.new()
var _tocha := Fogo.da_tocha()
var _cansado := false
var _espera_golpe := 0.0
var _espera_bloco := 0.0
var _golpe := 0.0
var _de := Vector3.ZERO  # onde o corpo estava antes do último passo da física
var _dir := Vector3.ZERO
var _correndo := false

func montar(mundo: Mundo) -> void:
	corpo = CorpoVoxel.new()
	corpo.mundo = mundo
	corpo.position = Vector3(64.5, mundo.altura(64, 64), 64.5)
	_de = corpo.position
	camera_rig = CameraRig.new()
	camera_rig.mundo = mundo
	_mira.mundo = mundo
	acoes.mundo = mundo
	boneco = Boneco.new()
	boneco.montar()
	boneco.position = corpo.position
	for no: Node in [corpo, camera_rig, boneco, contorno, status, _tocha]:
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
	_correndo = _folego(Input.is_action_pressed("correr") and entrada != Vector2.ZERO, dt)
	var velocidade := velocidade_correr if _correndo else velocidade_andar
	if status.fome <= 0:
		velocidade *= 0.7
	_dir = camera_rig.direcao(entrada)
	_de = corpo.position
	corpo.mover(_dir * velocidade, dt)
	if boneco != null:
		_mirar()
		_agir(dt)

# A física anda a 60 Hz e a tela não: desenha o ponto entre os dois últimos passos.
func _process(dt: float) -> void:
	var onde := _de.lerp(corpo.position, Engine.get_physics_interpolation_fraction())
	camera_rig.seguir(onde + OLHOS, dt)
	_mover_boneco(onde, dt)
	_tocha.visible = Dados.item(mao()).has("light")
	_tocha.position = onde + Basis(Vector3.UP, boneco.rotation.y) * Vector3(0.35, 0, 0.35)
	boneco.visible = camera_rig.modo != CameraRig.Modo.PRIMEIRA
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
	_mirar_bicho(raio["origem"], raio["dir"], ALCANCE + recuo * 1.5)
	contorno.mostrar(alvo)

# Bicho na frente do bloco ganha dele. Longe demais pra arma, não vira alvo, mas também não deixa cavar o que está atrás.
func _mirar_bicho(origem: Vector3, dir: Vector3, alcance: float) -> void:
	if Jogo.fauna == null:
		return
	if not alvo.is_empty():
		var parede: AABB = alvo["objeto"].caixa() if alvo["objeto"] != null else AABB(Vector3(alvo["bloco"]), Vector3.ONE)
		var ponto: Variant = parede.intersects_ray(origem, dir)
		alcance = origem.distance_to(ponto) if ponto != null else alcance
	var visto := Jogo.fauna.no_raio(origem, dir, alcance)
	if visto.is_empty():
		return
	var bicho: Animal = visto["bicho"]
	var falta := bicho.corpo.position - corpo.position
	var perto := Vector2(falta.x, falta.z).length() - bicho.corpo.largura / 2.0 <= Acoes.alcance_em_bicho(mao())
	alvo = {"bloco": Vector3i(bicho.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": bicho} if perto else {}

func _agir(dt: float) -> void:
	_espera_golpe = maxf(0, _espera_golpe - dt)
	_espera_bloco = maxf(0, _espera_bloco - dt)
	_golpe = maxf(0, _golpe - dt / 0.35)
	var problema := ""
	# de cima o mouse é livre: clique na barra não é golpe
	if camera_rig.modo == CameraRig.Modo.CIMA and get_viewport().gui_get_hovered_control() != null:
		return
	if _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("food"):
		_espera_golpe = 0.9
		problema = status.comer(mao())
		if problema == "":
			tirar_da_mao()
			Sons.tocar("comer")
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

func _mover_boneco(onde: Vector3, dt: float) -> void:
	# só a altura chega suave, pra subir bloco não dar tranco
	boneco.position = Vector3(onde.x, lerpf(boneco.position.y, onde.y, 1.0 - exp(-25.0 * dt)), onde.z)
	var olha := _dir
	if _golpe > 0 and not alvo.is_empty():
		olha = Vector3(alvo["bloco"]) + Vector3.ONE * 0.5 - corpo.position
	if olha.x != 0 or olha.z != 0:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(olha.x, olha.z), minf(1.0, dt * 12.0))
	boneco.animar(dt, _dir != Vector3.ZERO, _correndo, _golpe)

# Muda de lugar de uma vez, sem deslizar até lá.
func _pular_pra(p: Vector3) -> void:
	corpo.position = p
	corpo.velocidade_y = 0.0
	_de = p
	boneco.position = p

func id_save() -> StringName:
	return &"jogador"

func salvar() -> Dictionary:
	var p := corpo.position
	return {"pos": [p.x, p.y, p.z], "olhar": [camera_rig._yaw, camera_rig._pitch], "camera": camera_rig.modo,
		"inventario": inventario.salvar(), "selecionado": selecionado, "estamina": estamina}

func carregar(d: Dictionary) -> void:
	if d.is_empty():
		return
	_pular_pra(Vector3(d["pos"][0], d["pos"][1], d["pos"][2]))
	camera_rig.usar(int(d["camera"]))
	camera_rig._yaw = d["olhar"][0]
	camera_rig._pitch = d["olhar"][1]
	estamina = d["estamina"]
	selecionado = int(d["selecionado"])
	inventario.carregar(d["inventario"])

func ferir(dano: float) -> void:
	status.vida = maxf(0.0, status.vida - dano)
	Eventos.ferido.emit(dano)

# Metade de cada pilha fica onde ele caiu; ferramenta nunca. Devolve se caiu alguma coisa.
func _derrubar_metade() -> bool:
	var caiu := false
	for s: Variant in inventario.slots:
		if s == null or Dados.item(s["id"]).has("tool") or s["n"] < 2:
			continue
		var n := int(s["n"]) / 2
		s["n"] -= n
		var onde := corpo.position + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1))
		if corpo.mundo.solido(Vector3i(onde.floor())):
			onde = corpo.position + Vector3(0, 0.5, 0)
		Jogo.drops.soltar(s["id"], n, onde, Interacao.ATRASO_LARGADO)
		caiu = true
	Eventos.inventario_mudou.emit()
	return caiu

func renascer() -> void:
	var caiu := _derrubar_metade()
	_pular_pra(Vector3(64.5, corpo.mundo.altura(64, 64), 64.5))
	status.vida = 100.0
	status.fome = 50.0
	Eventos.aviso.emit("Você desmaiou. Metade das coisas ficou onde você caiu" if caiu else "Você desmaiou e acordou no centro da ilha")
