extends Pessoa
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

var camera_rig: CameraRig
var inventario := Inventario.do_jogador()
var acoes := Acoes.new()
var interacao := Interacao.new(self)
var contorno := Contorno.new()
var fiacao := Fiacao.new(self)
var de_perto := MaoDePerto.new()
var esquerda := MaoDePerto.new()  # a segunda mão, com tocha ou lampião
var alvo: Dictionary = {}:  # o que está na mira, no formato de Mira.raio
	get:
		for chave: String in ["objeto", "bicho"]:
			var o: Variant = alvo.get(chave)
			if typeof(o) == TYPE_OBJECT and not is_instance_valid(o):
				return {}
		return alvo
var selecionado := 0
var estamina := 14.0
var _mira := Mira.new()
var _tocha := Fogo.da_tocha()
var _cansado := false
var _espera_golpe := 0.0
var _espera_bloco := 0.0
var golpe := Golpe.new()  # o de luta
var _golpe := 0.0         # o de quebrar e cortar: 1 no começo, 0 no fim
var _dir := Vector3.ZERO
var _correndo := false

func montar(mundo: Mundo) -> void:
	status.local = true
	super(mundo)
	camera_rig = CameraRig.new()
	camera_rig.mundo = mundo
	_mira.mundo = mundo
	acoes.mundo = mundo
	for no: Node in [camera_rig, contorno, _tocha, fiacao]:
		add_child(no)
	esquerda.scale.x = -1.0
	for no: Node in [de_perto, esquerda]:
		camera_rig.camera.add_child(no)
	for luz: Light3D in _tocha.get_children():
		luz.light_cull_mask &= ~MaoDePerto.CAMADA
	camera_rig.seguir(corpo.position + OLHOS, 1.0)
	Eventos.inventario_mudou.connect(_ao_mudar_mao)
	add_to_group("persistente")

func mao() -> StringName:
	var s: Variant = inventario.slots[selecionado]
	return &"" if s == null else s["id"]

func segunda() -> StringName:
	return inventario.no(Inventario.SEGUNDA)

func vestido() -> bool:
	return inventario.no(Inventario.CASACO) == &"casaco"

func tirar_da_mao() -> bool:
	var s: Variant = inventario.slots[selecionado]
	if s == null:
		return false
	s["n"] -= 1
	if s["n"] <= 0:
		inventario.slots[selecionado] = null
	de_perto.por()
	Eventos.inventario_mudou.emit()
	return true

func selecionar(i: int) -> void:
	selecionado = posmod(i, Inventario.BARRA)
	Eventos.inventario_mudou.emit()

func _ao_mudar_mao() -> void:
	acoes.mao = mao()
	boneco.equipar(mao(), segunda())
	boneco.agasalhar(vestido())
	de_perto.equipar(mao())
	esquerda.equipar(segunda())
	for m: MaoDePerto in [de_perto, esquerda]:
		m.agasalhar(vestido())

func _unhandled_input(event: InputEvent) -> void:
	if Jogo.pausado:
		return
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
	if Jogo.pausado:
		_correndo = false
		_dir = Vector3.ZERO
		golpe.parar()
		_folego(false, dt)
		_de = corpo.position
		corpo.mover(Vector3.ZERO, dt)
		return
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	_correndo = _folego(Input.is_action_pressed("correr") and entrada != Vector2.ZERO, dt)
	var velocidade := velocidade_correr if _correndo else velocidade_andar
	if status.fome <= 0:
		velocidade *= 0.7
	_dir = camera_rig.direcao(entrada)
	_de = corpo.position
	if Input.is_action_pressed("pular"):
		corpo.pular()
	corpo.mover(_dir * velocidade, dt)
	if boneco != null:
		_mirar()
		_agir(dt)

# A física anda a 60 Hz e a tela não: desenha o ponto entre os dois últimos passos.
func _process(dt: float) -> void:
	var onde := _de.lerp(corpo.position, Engine.get_physics_interpolation_fraction())
	camera_rig.seguir(onde + OLHOS, dt)
	_mover_boneco(onde, dt)
	# uma luz só: com tocha numa mão e lampião na outra, vale o lampião, que vai mais longe
	var na_direita := mao() == &"lampiao" or mao() == &"tocha" and segunda() != &"lampiao"
	_tocha.na_mao(mao() if na_direita else segunda())
	var primeira := camera_rig.modo == CameraRig.Modo.PRIMEIRA
	_tocha.rotation.y = camera_rig.rotation.y + PI if primeira else boneco.rotation.y
	_tocha.position = onde + Basis(Vector3.UP, _tocha.rotation.y) * Vector3(-0.35 if primeira == na_direita else 0.35, 0, 0.35)
	boneco.visible = not primeira
	de_perto.visible = primeira
	esquerda.visible = primeira and segunda() != &""
	de_perto.animar(dt, _dir != Vector3.ZERO, _correndo, _golpe, Vector2(camera_rig.rotation.y, camera_rig.rotation.x), camera_rig.camera.fov)
	if esquerda.visible:
		esquerda.animar(dt, _dir != Vector3.ZERO, _correndo, 0.0, Vector2(-camera_rig.rotation.y, camera_rig.rotation.x), camera_rig.camera.fov)
	Frio.passar(self, dt)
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
	# no modo touch, sem dedo na tela, só contorna o que o botão de pegar e abrir pega
	contorno.mostrar({} if Toque.direto() and not Toque.apontando and interacao.alvo() == null else alvo)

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

# Pra que lado a arma vai, no plano: pro bicho mirado ou pra onde ele olha.
func rumo_do_golpe() -> Vector3:
	var pra := Vector3.ZERO
	if is_instance_valid(golpe.mirado):
		pra = golpe.mirado.corpo.position - corpo.position
	elif camera_rig.modo == CameraRig.Modo.CIMA:
		pra = Vector3(alvo["bloco"]) + Vector3.ONE * 0.5 - corpo.position if not alvo.is_empty() else boneco.basis.z
	elif Toque.apontando:
		pra = camera_rig.raio_mira()["dir"]
	pra.y = 0.0
	return pra.normalized() if pra.length() > 0.05 else Basis(Vector3.UP, camera_rig._yaw) * Vector3.FORWARD

# O golpe de luta e, se não pegou bicho nenhum, o que estava na frente.
func _lutar(dt: float) -> void:
	if golpe.ativo() and golpe.item != mao():
		golpe.parar()
	if not golpe.andar(dt):
		return
	var pegos := golpe.pegos(self)
	for a in pegos:
		acoes.golpear({"bloco": Vector3i(a.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, self, golpe.forca())
	if not pegos.is_empty():
		_espera_golpe += golpe.travar()
	elif not golpe.em_bicho and not alvo.is_empty() and not alvo.has("bicho"):
		var problema := acoes.golpear(alvo, self)
		if problema != "":
			Eventos.aviso.emit(problema)

func _luta() -> bool:
	return alvo.has("bicho") or Acoes.so_luta(mao()) or alvo.is_empty() and Dados.item(mao()).get("tool", "") == "spear"

func _agir(dt: float) -> void:
	_espera_golpe = maxf(0, _espera_golpe - dt)
	_espera_bloco = maxf(0, _espera_bloco - dt)
	_golpe = maxf(0, _golpe - dt / 0.35)
	_lutar(dt)
	var problema := ""
	# de cima o mouse é livre: clique na barra não é golpe
	if camera_rig.modo == CameraRig.Modo.CIMA and not Toque.usando and get_viewport().gui_get_hovered_control() != null:
		return
	if _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("food"):
		_espera_golpe = 0.9
		problema = status.comer(mao())
		if problema == "":
			de_perto.comer()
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
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and _luta():
		golpe.comecar(mao(), alvo.get("bicho"))
		_espera_golpe = golpe.dura
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar"):
		_espera_golpe = ENTRE_GOLPES
		_golpe = 1.0
		problema = acoes.golpear(alvo, self)
	elif mao() == Fiacao.FIO and Input.is_action_just_pressed("colocar"):
		problema = fiacao.clicar()
	elif _espera_bloco <= 0 and Input.is_action_pressed("colocar"):
		_espera_bloco = ENTRE_BLOCOS
		var id := mao()
		var tinha := inventario.contar(id)
		problema = acoes.colocar(alvo, self)
		if inventario.contar(id) < tinha:
			de_perto.por()
	if Input.is_action_just_pressed("interagir"):
		interacao.interagir(self)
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
	corpo.mundo.sombrear(boneco, corpo.position)
	var olha := _dir
	if _golpe > 0 and not alvo.is_empty():
		olha = Vector3(alvo["bloco"]) + Vector3.ONE * 0.5 - corpo.position
	if olha.x != 0 or olha.z != 0:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(olha.x, olha.z), minf(1.0, dt * 12.0))
	boneco.animar(dt, _dir != Vector3.ZERO, _correndo, _golpe, not corpo.no_chao)

func id_save() -> StringName:
	return &"jogador"

func salvar() -> Dictionary:
	var p := corpo.position
	return {"pos": [p.x, p.y, p.z], "olhar": [camera_rig._yaw, camera_rig._pitch], "camera": camera_rig.modo,
		"inventario": inventario.salvar(), "corpo": inventario.salvar_corpo(), "selecionado": selecionado, "estamina": estamina}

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
	inventario.carregar_corpo(d.get("corpo"))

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
	golpe.parar()
	var caiu := _derrubar_metade()
	_pular_pra(corpo.mundo.comeco())
	status.vida = 100.0
	status.fome = 50.0
	status.calor = 100.0
	Eventos.aviso.emit("Você desmaiou. Metade das coisas ficou onde você caiu" if caiu else "Você desmaiou e acordou no centro da ilha")
