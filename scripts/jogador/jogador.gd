extends Pessoa
class_name Jogador

const OLHOS := Vector3(0, 1.62, 0)
const FOLEGO := 14.0             # o cheio, sem prato nenhum
const FOLEGO_PRA_CORRER := 2.0  # cansou de vez: espera recuperar isto
const ALCANCE := 6.0
const ENTRE_GOLPES := 0.42
const ENTRE_BLOCOS := 0.25
const ABAIXA := 0.8          # m que a câmera da 1ª pessoa desce rolando
const INCLINA := Vector2(0.2, 0.32)  # rad, pra frente e pro lado
const APROXIMA := 0.1        # da lente, com o arco todo puxado
const SENTADO := 0.52        # m que o olho desce no barco
const COLADA := 1.5          # m da lente ao corpo, na 3ª: mais perto que isto o boneco some da câmera
const DESCOLADA := 2.0       # e só volta daqui pra fora, senão pisca

@export var velocidade_andar := 4.2
@export var velocidade_correr := 7.0
@export var estamina_recupera := 12.0

var camera_rig: CameraRig
var inventario := Inventario.do_jogador()
var acoes := Acoes.new()
var interacao := Interacao.new(self)
var contorno := Contorno.new()
var rachadura := Rachadura.new()  # no bloco que ele está quebrando
var fiacao := Fiacao.new(self)
var sombra := Sombra.new()
var fila := Fila.new(self)        # segurar põe um bloco atrás do outro
var de_perto := MaoDePerto.new()
var esquerda := MaoDePerto.new()  # a segunda mão, com tocha ou lampião
var alvo: Dictionary = {}:  # o que está na mira, no formato de Mira.raio
	get:
		for chave: String in ["objeto", "bicho"]:
			var o: Variant = alvo.get(chave)
			if typeof(o) == TYPE_OBJECT and not is_instance_valid(o):
				return {}
		return alvo
var raio := {"origem": Vector3.ZERO, "dir": Vector3.FORWARD, "ate": 9.0}  # pra onde ele aponta, e até onde não bate em nada
var selecionado := 0
var estamina := FOLEGO
var estamina_max: float:
	get:
		return FOLEGO * status.da("folego")
var _mira := Mira.new()
var _tocha := Fogo.da_tocha()
var _rastro := Rastro.new()  # o da 3ª pessoa
var _cansado := false
var _espera_golpe := 0.0
var _espera_bloco := 0.0
var _pos_uma := false  # segurar o botão põe uma peça da casa só, ou uma muda
var golpe := Golpe.new(self)  # o de luta
var rolamento := Rolamento.new(self)
var puxao := Puxao.new(self)    # o Fio da rainha
var teia := TeiaNoPe.new(self)   # presa no pé, depois do cuspe da Aranha-rainha
var escudo := Escudo.new(self)
var lampiao := Lampiao.new(self)  # o da cintura
var brasa := Brasa.new(self)  # o calor da presa do dragão
var chama := ChamaViva.new(self)  # o fogo que se leva de um braseiro da geleira
var arco := Arco.new(self)
var pesca := Pesca.new(self)  # a vara, enquanto a linha está fora
var bumerangue := Bumerangue.new(self)
var acessorios := Acessorios.new(self)
var _deixou := false  # ficou alguma coisa no corpo, no último desmaio
var _novidade := ""  # o que dizer assim que a partida abrir
var _perto := 0.0
var _colada := false
var barco: Barco             # o que ele está remando, ou null
var quebras := 0             # muda a cada golpe desses
var _golpe := 0.0         # o de quebrar e cortar: 1 no começo, 0 no fim
var _dir := Vector3.ZERO
var _correndo := false

func montar(mundo: Mundo) -> void:
	status.local = true
	super(mundo)
	corpo.escala = true
	camera_rig = CameraRig.new()
	camera_rig.mundo = mundo
	_mira.mundo = mundo
	acoes.mundo = mundo
	boneco.luta = golpe
	boneco.rola = rolamento
	boneco.defende = escudo
	boneco.arco = arco
	boneco.pesca = pesca
	boneco.acessorios = acessorios
	boneco.males.de = status.males
	for no: Node in [_tocha, _rastro]:
		add_child(no)
	for luz: Light3D in _tocha.get_children():
		luz.light_cull_mask &= ~MaoDePerto.CAMADA
	_montar_tela()

# O que só existe pra quem joga nesta máquina: a câmera, a mira, as mãos da 1ª pessoa e o save.
func _montar_tela() -> void:
	de_perto.males.de = status.males
	de_perto.na_beira.de = status.males
	esquerda.defesa = boneco.defesa
	de_perto.luta = golpe
	de_perto.tiro = boneco.tiro
	de_perto.vara = boneco.vara
	esquerda.tiro = boneco.tiro
	esquerda.do_arco = de_perto
	for no: Node in [camera_rig, contorno, rachadura, sombra, fiacao]:
		add_child(no)
	esquerda.scale.x = -1.0
	for no: Node in [de_perto, esquerda]:
		camera_rig.camera.add_child(no)
	camera_rig.seguir(corpo.position + OLHOS, 1.0)
	Eventos.inventario_mudou.connect(_ao_mudar_mao)
	add_to_group("persistente")

func mao() -> StringName:
	var s: Variant = inventario.slots[selecionado]
	return &"" if s == null else s["id"]

func segunda() -> StringName:
	return ChamaViva.ITEM if chama.acesa() else inventario.no(Inventario.SEGUNDA)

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
	boneco.vestir(inventario.veste())
	de_perto.equipar(mao())
	esquerda.equipar(segunda())
	for m: MaoDePerto in [de_perto, esquerda]:
		m.agasalhar(vestido())
		m.vestir(inventario.no(Inventario.ARMADURA))
		m.calcar(inventario.na_mao())

func _unhandled_input(event: InputEvent) -> void:
	if Jogo.pausado:
		return
	for i in Inventario.BARRA:
		if event.is_action_pressed("barra_%d" % (i + 1)):
			selecionar(i)
	if event.is_action_pressed("lampiao") and not dormindo:
		lampiao.trocar()
	if event is InputEventMouseButton and event.pressed and not event.shift_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			selecionar(selecionado + 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			selecionar(selecionado - 1)

func _physics_process(dt: float) -> void:
	if dt <= 0:
		return
	if not Jogo.pausado:
		chama.passar(dt)
		brasa.passar(dt)
	if dormindo and not Jogo.pausado and Input.is_action_just_pressed("interagir"):
		Jogo.sono.levantar(self)
		if not dormindo:  # o mesmo aperto, com a cama ainda na mira, o deitava de novo
			return
	if dormindo and Jogo.sono.apagou():  # some o botão da cama
		alvo = {}
		contorno.mostrar(alvo)
	if dormindo:
		bumerangue.parar()
	if Jogo.pausado or dormindo:
		_correndo = false
		_dir = Vector3.ZERO
		golpe.parar()
		arco.parar()
		pesca.parar()
		puxao.parar()
		rolamento.parar()
		escudo.largar()
		acessorios.soltar()
		_folego(false, dt)
		_de = corpo.position
		corpo.mover(Vector3.ZERO, dt)
		return
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	_dir = camera_rig.direcao(entrada)
	if barco != null:
		_navegar(dt)
		return
	if status.males.tem(&"fogo") and corpo.na_agua():
		status.males.tirar(&"fogo")
		Sons.tocar("apaga_lanterna", corpo.position)
	if corpo.no_chao and Males.na_lama(corpo.mundo, corpo.position):
		pegar_mal(&"lama")
	rolamento.ouvir(_dir, dt)
	escudo.ouvir(dt)
	var nadando := Nado.nadando(self)
	_correndo = not nadando and _folego(Input.is_action_pressed("correr") and entrada != Vector2.ZERO and not rolamento.ativo() and not escudo.erguido and not arco.puxando(), dt)
	var velocidade := velocidade_correr * acessorios.corrida() if _correndo else velocidade_andar
	velocidade *= acessorios.peso()
	if _correndo:
		velocidade *= status.da("corre")
	if status.fome <= 0:
		velocidade *= 0.7
	if escudo.erguido:
		velocidade *= Escudo.LENTO
	elif arco.puxando():
		velocidade *= Arco.LENTO
	velocidade = Nado.passar(self, velocidade, dt) * minf(teia.passar(dt), status.males.anda())
	_de = corpo.position
	if puxao.passo(dt):
		acessorios.soltar()
	elif rolamento.ativo():
		acessorios.soltar()
		corpo.mover(rolamento.passo(dt), dt)
	else:
		acessorios.passo(_dir * velocidade, not teia.preso(), dt)
	if boneco != null:
		_mirar()
		_agir(dt)
		sombra.mostrar(self)
		rachadura.mostrar(corpo.mundo, acoes.rachando(), acoes.rachado())

# No barco: andar é remar, e a mão só serve pra descer.
func _navegar(dt: float) -> void:
	_correndo = _folego(false, dt)
	_de = corpo.position
	barco.remar(_dir, dt)
	corpo.position = barco.assento()
	corpo.velocidade_y = 0.0
	alvo = {}
	contorno.mostrar(alvo)
	sombra.visible = false
	if Input.is_action_just_pressed("interagir"):
		interacao.interagir(self)

func embarcar(em: Barco) -> void:
	golpe.parar()
	arco.parar()
	bumerangue.parar()
	pesca.parar()
	puxao.parar()
	rolamento.parar()
	escudo.largar()
	acessorios.soltar()
	_golpe = 0.0
	barco = em
	barco.piloto = self
	boneco.barco = em
	_pular_pra(em.assento())
	boneco.rotation.y = em.giro
	Sons.tocar("passo_agua", em.position)

func desembarcar(onde: Vector3) -> void:
	if barco != null:
		barco.piloto = null
	barco = null
	boneco.barco = null
	boneco.corpo.transform = Transform3D.IDENTITY
	_pular_pra(onde)

# Do outro lado de uma vez, sem nada do que estava fazendo. Quem chama é a Travessia, com a tela coberta. olhar = pra que lado ele fica virado.
# Na 3ª pessoa a câmera chega de frente pra ele: às costas fica o que ele atravessou, e taparia tudo.
func atravessar(onde: Vector3, olhar: float) -> void:
	golpe.parar()
	arco.parar()
	bumerangue.parar()
	pesca.parar()
	puxao.parar()
	rolamento.parar()
	escudo.largar()
	acessorios.soltar()
	_golpe = 0.0
	alvo = {}
	contorno.mostrar(alvo)
	if barco != null:
		desembarcar(onde)
	_pular_pra(onde)
	camera_rig._yaw = olhar if camera_rig.modo == CameraRig.Modo.PRIMEIRA else wrapf(olhar + PI, -PI, PI)
	boneco.rotation.y = olhar + PI

# A física anda a 60 Hz e a tela não: desenha o ponto entre os dois últimos passos.
func _process(dt: float) -> void:
	if _novidade != "" and not Jogo.pausado:  # abrindo a partida, a tela de carregar ainda tapa o aviso
		Eventos.aviso.emit(_novidade)
		_novidade = ""
	var onde := _de.lerp(corpo.position, Engine.get_physics_interpolation_fraction())
	_mover_boneco(onde, dt)
	var primeira := camera_rig.modo == CameraRig.Modo.PRIMEIRA
	var embaixo := boneco.cambalhota.embaixo() if primeira else 0.0
	var inclina: bool = Opcoes.pegar("inclina_camera")
	camera_rig.seguir(leito * PoseDeDormir.OLHOS if dormindo else onde + OLHOS + Vector3.DOWN * (embaixo * (ABAIXA if inclina else 0.3) + (SENTADO if barco != null else 0.0)), dt)
	lampiao.alumiar(_tocha, onde, camera_rig.rotation.y + PI if primeira else boneco.rotation.y)
	boneco.visible = not primeira
	var lente := camera_rig.camera.get_camera_transform().origin
	var corpo_dele := Geometry3D.get_closest_point_to_segment(lente, boneco.global_position, boneco.cabeca.global_position)
	_colada = not primeira and lente.distance_to(corpo_dele) < (DESCOLADA if _colada else COLADA)
	boneco.so_sombra(_colada)
	de_perto.visible = primeira and barco == null and not dormindo
	de_perto.na_cintura = lampiao.alumia
	de_perto.embaixo = embaixo
	esquerda.embaixo = embaixo
	esquerda.visible = primeira and (segunda() != &"" or boneco.tiro.peso > 0 or acessorios.agarrado()) and barco == null and not dormindo
	_aproximar()
	de_perto.animar(dt, _dir != Vector3.ZERO, _correndo, _golpe, Vector2(camera_rig.rotation.y, camera_rig.rotation.x), camera_rig.camera.fov)
	if esquerda.visible:
		esquerda.animar(dt, _dir != Vector3.ZERO, _correndo, 0.0, Vector2(-camera_rig.rotation.y, camera_rig.rotation.x), camera_rig.camera.fov)
	de_perto.escalar(dt, acessorios.agarrado(), acessorios.fase)
	de_perto.planar(dt, acessorios.planando())
	esquerda.escalar(dt, acessorios.agarrado(), acessorios.fase)
	pesca.desenhar(dt, primeira)
	bumerangue.desenhar(dt)
	brasa.pintar(boneco.ferramenta)
	de_perto.pintar(brasa)
	_rastro.cor = Brasa.COR if brasa.viva else Color.WHITE
	_rastro.passar(dt, boneco.ferramenta, golpe.riscando() and not primeira and not _colada)
	golpe.tranco = move_toward(golpe.tranco, 0.0, dt * 9.0)
	camera_rig.camera.rotation = Vector3(-0.012, 0, 0.014 if golpe.jeito == Golpe.Jeito.DIREITA else -0.014) * golpe.tranco
	if inclina and embaixo > 0:
		var pra := rolamento.dir.rotated(Vector3.UP, -camera_rig._yaw)  # x = direita, -z = frente
		camera_rig.camera.rotation += Vector3(pra.z * INCLINA.x, 0, -pra.x * INCLINA.y) * embaixo
	Frio.passar(self, dt)
	if status.vida <= 0:
		renascer()

# Puxando o arco a lente fecha um pouco. No modo touch não: o alvo sairia de baixo do dedo.
func _aproximar() -> void:
	var quanto := boneco.tiro.puxou * boneco.tiro.quanto() if not Toque.direto() else 0.0
	if quanto > 0.0 or _perto > 0.0:
		camera_rig.ajustar_lente()
		camera_rig.camera.fov *= 1.0 - APROXIMA * quanto
	_perto = quanto

# O alcance conta a partir do jogador, não da câmera.
func _mirar() -> void:
	raio = camera_rig.raio_mira()
	raio["ate"] = Encaixe.ALCANCE
	var recuo: float = camera_rig.camera.position.z
	alvo = _mira.raio(raio["origem"], raio["dir"], ALCANCE + recuo * 1.5)
	if Peca.e_peca(mao()):  # a peça é grande: alcança mais longe que o braço
		raio["ate"] = _ate(raio, _mira.raio(raio["origem"], raio["dir"], Encaixe.ALCANCE))
	if corpo.escada != null and alvo.get("objeto") == corpo.escada:  # quem sobe nela não a contorna nem a derruba
		alvo = {}
	if not alvo.is_empty():
		var centro := Vector3(alvo["bloco"]) + Vector3.ONE * 0.5
		if centro.distance_to(corpo.position + Vector3.UP) > ALCANCE:
			alvo = {}
	_mirar_bicho(raio["origem"], raio["dir"], ALCANCE + recuo * 1.5)
	# no modo touch, sem dedo na tela, só contorna o que o botão de pegar e abrir pega
	contorno.mostrar({} if Toque.direto() and not Toque.apontando and interacao.alvo() == null else alvo)

# Quanto o raio anda até a célula em que bateu.
func _ate(r: Dictionary, onde: Dictionary) -> float:
	if onde.is_empty():
		return Encaixe.ALCANCE + 1.0
	var ponto: Variant = AABB(Vector3(onde["bloco"]), Vector3.ONE).intersects_ray(r["origem"], r["dir"])
	return (r["origem"] as Vector3).distance_to(ponto) if ponto != null else 0.0

# Bicho na frente do bloco ganha dele. Longe demais pra arma, não vira alvo, mas também não deixa cavar o que está atrás.
func _mirar_bicho(origem: Vector3, dir: Vector3, alcance: float) -> void:
	if Jogo.fauna == null:
		return
	if not alvo.is_empty():
		var parede: AABB = alvo["objeto"].caixa() if alvo["objeto"] != null and not alvo["objeto"] is Peca else AABB(Vector3(alvo["bloco"]), Vector3.ONE)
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
	_espera_golpe += golpe.agir(dt)
	arco.passo(dt)
	pesca.passo(dt)
	bumerangue.passo(dt)
	if rolamento.ativo():
		return
	var problema := ""
	if escudo.erguido:  # defendendo não se bate, não se come e não se coloca
		if Input.is_action_just_pressed("interagir"):
			interacao.interagir(self)
		return
	if Arco.e_arco(mao()) or Puxao.e_gancho(mao()) or Pesca.e_vara(mao()) or Bumerangue.e_ele(mao()):  # com ele na mão, os dois botões são dele e do escudo
		pass
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("food"):
		_espera_golpe = 0.9
		problema = interacao.comer()
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and mao() == &"enxada" and alvo.get("normal") == Vector3i.UP:
		_espera_golpe = ENTRE_GOLPES
		_golpe = 1.0
		quebras += 1
		problema = interacao.arar()
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and interacao.da_pra_semear():
		_espera_golpe = ENTRE_GOLPES
		problema = interacao.semear()
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and golpe.e_luta():
		golpe.comecar(mao(), alvo.get("bicho"))
		_espera_golpe = golpe.dura
	elif _espera_golpe <= 0 and Input.is_action_pressed("quebrar"):
		_espera_golpe = ENTRE_GOLPES
		_golpe = 1.0
		quebras += 1
		problema = acoes.golpear(alvo, self)
	elif mao() == Fiacao.FIO and Input.is_action_just_pressed("colocar"):
		problema = fiacao.clicar()
	elif mao() == Moinho.PA and Input.is_action_just_pressed("colocar"):
		problema = interacao.prender(self)
		if problema == "":
			de_perto.por()
	elif fila.ativa and Input.is_action_pressed("colocar"):
		if _espera_bloco <= 0:
			var tinha := inventario.contar(mao())
			problema = fila.passo()
			if inventario.contar(mao()) < tinha:
				_espera_bloco = Fila.ENTRE
				de_perto.por()
	elif _espera_bloco <= 0 and Input.is_action_pressed("colocar") and not (_pos_uma and _uma_por_aperto(mao())):
		_espera_bloco = ENTRE_BLOCOS
		var id := mao()
		var tinha := inventario.contar(id)
		problema = acoes.colocar(alvo, self)
		if inventario.contar(id) < tinha:
			de_perto.por()
			_pos_uma = _uma_por_aperto(id)
			if Acoes.SOLTOS.has(id):
				fila.comecar(id, acoes.posto, acoes.jeito_posto, acoes.mirado_posto)
	if not Input.is_action_pressed("colocar"):
		_pos_uma = false
		fila.parar()
	if Input.is_action_just_pressed("interagir"):
		interacao.interagir(self)
	if Input.is_action_just_pressed("largar"):
		interacao.largar()
	if problema != "":
		Eventos.aviso.emit(problema)

static func _uma_por_aperto(id: StringName) -> bool:
	return Peca.e_peca(id) or Pomar.MUDAS.has(id) or id == Barcos.ITEM

func _folego(quer_correr: bool, dt: float) -> bool:
	if estamina <= 0:
		_cansado = true
	elif estamina >= FOLEGO_PRA_CORRER:
		_cansado = false
	if quer_correr and not _cansado:
		estamina = maxf(0, estamina - dt * acessorios.cansa_correndo())
		return true
	if not rolamento.ofegante() and not escudo.ofegante() and not acessorios.pendurado():
		estamina = minf(estamina_max, estamina + estamina_recupera * dt)
	return false

# Acabou o fôlego, e ainda não voltou o bastante.
func cansado() -> bool:
	return _cansado or estamina <= 0.0

func _mover_boneco(onde: Vector3, dt: float) -> void:
	# só a altura chega suave, pra subir bloco não dar tranco
	boneco.position = Vector3(onde.x, lerpf(boneco.position.y, onde.y, 1.0 - exp(-25.0 * dt)), onde.z)
	corpo.mundo.sombrear(boneco, corpo.position)
	var olha := _dir
	if _golpe > 0 and not alvo.is_empty():
		olha = Vector3(alvo["bloco"]) + Vector3.ONE * 0.5 - corpo.position
	if golpe.ativo():
		olha = golpe.rumo()
	if arco.mirando():
		olha = arco.rumo()
	if bumerangue.olhando():
		olha = bumerangue.rumo()
	if pesca.ativo():
		olha = pesca.ponto - corpo.position
	if escudo.erguido:
		olha = escudo.frente()
	if rolamento.ativo():
		olha = Vector3.ZERO if rolamento.de_costas else rolamento.dir
	if corpo.escada != null and not golpe.ativo() and not arco.mirando():
		olha = Vector3(corpo.escada.parede())
		boneco.na_escada = Vector2(boneco.position.y, EscadaDeCorda.NA_PAREDE)
	else:
		boneco.na_escada = Vector2.INF
	boneco.deitado = dormindo
	if dormindo:
		boneco.transform = leito
	elif barco != null:
		boneco.position = onde
		boneco.rotation.y = barco.giro
	elif olha.x != 0 or olha.z != 0:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(olha.x, olha.z), minf(1.0, dt * (24.0 if golpe.ativo() or arco.mirando() or rolamento.ativo() or escudo.erguido else 12.0)))
	puxao.desenhar()
	boneco.animar(dt, _dir != Vector3.ZERO and barco == null, _correndo, _golpe, not corpo.no_chao and barco == null)

func alumia() -> bool:
	return Dados.item(mao()).has("light") or Dados.item(segunda()).has("light") or lampiao.tem() and lampiao.aceso or brasa.viva

func barulho() -> float:
	return 12.0 if _golpe > 0 or golpe.ativo() else 0.0

# No barco ninguém o arranca.
func arrastar(quanto: Vector3) -> bool:
	return barco == null and super(quanto)

func intocavel() -> bool:
	return rolamento.ileso() or dormindo and Jogo.sono.apagou() or Jogo.travessia != null and Jogo.travessia.ativa()

# Primeiro o escudo, e do que passou nele, a armadura. Com o escudo erguido, o que raspa nele não pisca a tela nem geme: quem fala é ele.
func receber(golpe_dele: Dictionary, de: Vector3) -> Escudo.Defesa:
	var deu := escudo.receber(golpe_dele, de)
	var doi := escudo.passou * (1.0 - inventario.defesa())
	if deu == Escudo.Defesa.SEGUROU:
		status.vida = maxf(0.0, status.vida - doi)
	elif doi > 0:
		ferir(doi)
		arco.abalar()
		pesca.parar()
		_marcar(golpe_dele)
	return deu

func segura_mal(qual: StringName) -> float:
	return Armadura.segura(inventario, qual)

func id_save() -> StringName:
	return &"jogador"

func salvar() -> Dictionary:
	var p := corpo.position
	var d := {"pos": [p.x, p.y, p.z], "olhar": [camera_rig._yaw, camera_rig._pitch], "camera": camera_rig.modo,
		"inventario": inventario.salvar(), "corpo": inventario.salvar_corpo(), "selecionado": selecionado, "estamina": estamina}
	if inventario.salvar_barra() != [null, null]:
		d["barra"] = inventario.salvar_barra()
	if inventario.salvar_lugares() != d["corpo"]:  # `corpo` é o que a versão de antes entende
		d["lugares"] = inventario.salvar_lugares()
	if not inventario.salvar_bolso().is_empty():
		d["bolso"] = inventario.salvar_bolso()
	if not lampiao.aceso:
		d["lampiao"] = false
	return d

func carregar(d: Dictionary) -> void:
	if d.is_empty():
		return
	_pular_pra(Vector3(d["pos"][0], d["pos"][1], d["pos"][2]))
	var gravada := int(d["camera"])  # 2 era a visão de cima, que saiu: abre em 3ª, sem a inclinação de lá
	camera_rig.usar(mini(gravada, CameraRig.Modo.TERCEIRA))
	camera_rig._yaw = d["olhar"][0]
	if gravada <= CameraRig.Modo.TERCEIRA:
		camera_rig._pitch = d["olhar"][1]
	estamina = d["estamina"]
	selecionado = int(d["selecionado"])
	inventario.carregar(d["inventario"], d.get("barra", []))
	var sairam := inventario.carregar_corpo(d.get("lugares", d.get("corpo")))
	inventario.carregar_bolso(d.get("bolso", []))
	if not sairam.is_empty():
		_novidade = "Agora cada acessório tem o seu lugar no corpo. Foi pra mochila: " + ", ".join(sairam.map(func(id: StringName) -> String: return Dados.nome(id).to_lower()))
	lampiao.acender(d.get("lampiao", true))

# Metade de cada pilha sai da mochila e fica no corpo; ferramenta nunca. [{id, n}]
func _separar_metade() -> Array:
	var fica := {}
	for s: Variant in inventario.slots:
		if s == null or Dados.item(s["id"]).has("tool") or s["n"] < 2:
			continue
		var n := int(s["n"]) / 2
		s["n"] -= n
		fica[s["id"]] = fica.get(s["id"], 0) + n
	inventario.avisar()
	return fica.keys().map(func(id: StringName) -> Dictionary: return {"id": id, "n": fica[id]})

# O pedido de desmaiar: metade do que a pessoa leva fica no corpo dela, onde caiu. Quem visita só faz a conta; o corpo é quem hospeda que põe.
func _cair(pedido: Dictionary) -> String:
	var quem: Jogador = pedido["quem"]
	var fica := quem._separar_metade()
	quem._deixou = not fica.is_empty()
	if Jogo.mando:
		Jogo.caidos.deixar(quem, fica, quem.vestido(), quem.inventario.veste())
		if Jogo.em_rede:
			Junto.caidos.contar(quem)
	return ""

func renascer() -> void:
	for tela: Node in get_tree().get_nodes_in_group("fecha_ao_desmaiar") if Jogo.em_rede else []:  # com amigo o menu não para o mundo: dá pra desmaiar com um aberto
		if tela.get("visible"):
			tela.call("fechar")
	golpe.parar()
	arco.parar()
	bumerangue.parar()
	pesca.parar()
	puxao.parar()
	rolamento.parar()
	escudo.largar()
	dormindo = false
	_deixou = false
	if Jogo.caidos != null:
		Pedidos.aplicar({"tipo": &"desmaiar", "quem": self, "item": mao()}, _cair)
	var caiu_em := Jogo.caidos.lista[-1].position if _deixou and Jogo.mando else corpo.position
	if barco != null:
		desembarcar(corpo.position)
	var acorda: Dictionary = Jogo.masmorras.onde_acordar(self) if Jogo.masmorras != null else {}
	if acorda.is_empty() and Jogo.sono != null:
		acorda = Jogo.sono.onde_acordar()
	_pular_pra(acorda.get("onde", corpo.mundo.comeco()))
	status.vida = 100.0
	status.fome = 50.0
	status.calor = 100.0
	status.prato = &""
	status.espera = 0.0
	status.males.limpar()
	var aviso: String = acorda.get("aviso", "Você desmaiou e acordou no centro da ilha")
	if _deixou:
		aviso += ". " + Jogo.caidos.onde_ficou(caiu_em, corpo.position)
	Eventos.aviso.emit(aviso)
