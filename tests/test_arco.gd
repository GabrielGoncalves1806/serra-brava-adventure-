extends RefCounted
# Puxar e soltar o arco (tarefa L109). Num tablado no céu, olhando pra -Z; os passos da física são contados na mão, menos no dedo.

const DT := 1.0 / 60.0
const Y := 51
const PE := Vector3(128.5, Y, 134.5)
const ACOES := ["quebrar", "colocar", "defender", "rolar", "correr", "mover_frente"]

var p: Principal
var j: Jogador
var _avisos := []

func _abrir(dedo := false, modo := 0) -> void:
	Toque.usando = dedo
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("modo_toque", modo)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(116, 141):
		for z in range(108, 138):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
	j._pular_pra(PE)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = 0.0
	j.inventario.slots[0] = {"id": &"arco", "n": 1}
	j.inventario.slots[1] = {"id": &"machado1", "n": 1}
	j.inventario.slots[8] = {"id": &"flecha_cobre", "n": 4}
	j.inventario.slots[9] = {"id": &"flecha", "n": 4}
	j.selecionar(0)
	j.set_physics_process(dedo)
	Jogo.flechas.set_physics_process(false)
	Jogo.flechas.quebra = 0.0
	_avisos = []
	Eventos.aviso.connect(_ao_avisar)
	await _quadros(6)

# Outro caso na mesma partida: abrir uma nova custa segundos.
func _de_novo() -> void:
	for acao: String in ACOES:
		Input.action_release(acao)
	Jogo.pausado = false
	await _quadros(2)  # "acabou de apertar" vale até o quadro virar
	_andar(1.0)
	for f in Jogo.flechas.voando().duplicate():
		Jogo.flechas._tirar(f)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	j._pular_pra(PE)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = 0.0
	j.inventario.slots[8] = {"id": &"flecha_cobre", "n": 4}
	j.inventario.slots[9] = {"id": &"flecha", "n": 4}
	j.selecionar(0)
	j.camera_rig.seguir(j.corpo.position + Jogador.OLHOS, 1.0)
	_avisos = []

func _fechar() -> void:
	Eventos.aviso.disconnect(_ao_avisar)
	for acao: String in ACOES:
		Input.action_release(acao)
	Jogo.pausado = false
	Opcoes.mudar("modo_toque", 0)
	p.free()
	Toque.usando = false
	Controle.usando = false

func _ao_avisar(texto: String) -> void:
	_avisos.append(texto)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _andar(segundos: float) -> void:
	for i in int(round(segundos / DT)):
		j._physics_process(DT)

func _tiro(segura: float) -> Array[Flecha]:
	Input.action_press("quebrar")
	_andar(segura)
	Input.action_release("quebrar")
	_andar(DT)
	return Jogo.flechas.voando()

func _bicho(onde: Vector3) -> Animal:
	var a := Jogo.fauna.criar("cervo", onde)
	a.set_physics_process(false)
	return a

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func test_segura_puxa_e_soltar_atira() -> bool:
	var certo := []
	await _abrir()
	for caso: Array in [[0.05, 0, 0.0], [0.5, 1, 0.5], [1.05, 1, 1.0], [3.0, 1, 1.0]]:
		await _de_novo()
		Input.action_press("quebrar")
		_andar(caso[0])
		certo.append(Jogo.flechas.voando().is_empty() and j.arco.puxando())  # segurando, nada sai
		Input.action_release("quebrar")
		_andar(DT)
		var no_ar := Jogo.flechas.voando()
		certo.append(no_ar.size() == caso[1] and not j.arco.puxando())
		certo.append(j.inventario.contar(&"flecha_cobre") == 4 - caso[1] and j.inventario.contar(&"flecha") == 4)  # a primeira da mochila
		if not no_ar.is_empty():
			certo.append(absf(no_ar[0].forca - caso[2]) < 0.05 and no_ar[0].id == &"flecha_cobre")
	_fechar()
	return _certo(certo)

func test_uma_de_cada_vez_e_devagar() -> bool:
	await _abrir()
	var tiros := 0
	var passou := 0.0
	while passou < 10.0:  # solta assim que chega na força toda, e puxa de novo na hora
		Input.action_press("quebrar")
		_andar(DT)
		if j.arco.puxada >= 1.0:
			Input.action_release("quebrar")
			_andar(DT)
			tiros += 1
			j.inventario.adicionar(&"flecha", 1)
		passou += DT
	var por_segundo := tiros / 10.0
	var certo := [por_segundo > 0.65, por_segundo * 5.0 < Golpe.por_segundo(&"lanca") * 5.0 * 0.7]  # de perto, a lança ganha com folga
	if not certo[0] or not certo[1]:
		print(por_segundo, " tiros por segundo")
	_fechar()
	return _certo(certo)

func test_sem_flecha_avisa_uma_vez() -> bool:
	await _abrir()
	j.inventario.slots[8] = null
	j.inventario.slots[9] = null
	var no_ar := _tiro(1.0)
	var certo := [no_ar.is_empty(), _avisos.size() == 1]
	_fechar()
	return _certo(certo)

func test_larga_a_puxada_sem_gastar() -> bool:
	var certo := []
	await _abrir()
	for como: String in ["colocar", "defender", "rolar", "item", "menu"]:
		await _de_novo()
		j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_madeira", "n": 1}
		Input.action_press("quebrar")
		_andar(0.6)
		var puxava := j.arco.puxando()
		match como:
			"item":
				j.selecionar(1)
			"menu":
				Jogo.pausado = true
			_:
				Input.action_press(como)
		_andar(0.1)
		var largou := not j.arco.puxando()
		if como in ["colocar", "defender"]:
			largou = largou and j.escudo.erguido
		if como == "item":
			j.selecionar(0)
		Jogo.pausado = false
		Input.action_release("quebrar")
		if como not in ["item", "menu"]:
			Input.action_release(como)
		_andar(0.8)
		if not (puxava and largou and Jogo.flechas.voando().is_empty() and j.inventario.contar(&"flecha_cobre") == 4):
			print(como, ": puxava ", puxava, ", largou ", largou, ", no ar ", Jogo.flechas.voando().size())
			certo.append(false)
	_fechar()
	return _certo(certo)

func test_puxando_se_anda_devagar_e_nao_se_corre() -> bool:
	await _abrir()
	Input.action_press("mover_frente")
	Input.action_press("correr")
	_andar(0.5)
	var correndo := j._correndo
	Input.action_press("quebrar")
	_andar(0.2)
	var antes := j.corpo.position
	_andar(0.5)
	var andou := antes.distance_to(j.corpo.position) / 0.5
	var certo := [correndo, not j._correndo, andou > 0.8, andou < j.velocidade_andar * 0.6]
	_fechar()
	return _certo(certo)

func test_o_arco_nao_da_soco_nem_cava() -> bool:
	await _abrir()
	var a := _bicho(PE + Vector3.FORWARD * 1.6)
	Input.action_press("quebrar")
	_andar(0.8)
	var certo := [is_equal_approx(a.vida, a.vida_cheia()), not j.golpe.ativo()]
	Jogo.fauna.sumir(a)
	j.camera_rig._pitch = -1.4
	_andar(4.0)
	certo.append(Jogo.mundo.bloco(Vector3i(128, Y - 1, 134)) == Mundo.Bloco.TERRA)
	_fechar()
	return _certo(certo)

# Quanto a flecha saiu torta da mira, em graus, com um cervo a tantos graus dela.
func _torto(graus: float, longe: float, parede := false) -> float:
	var a := _bicho(PE + Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(graus)) * longe)
	if parede:
		for x in range(120, 137):
			for y in range(Y, Y + 8):
				Jogo.mundo.definir_bloco(Vector3i(x, y, 130), Mundo.Bloco.PEDRA)
	j.camera_rig._pitch = -0.05
	var no_ar := _tiro(1.0)
	var pra := no_ar[0].velocidade.normalized()
	var mira: Vector3 = j.camera_rig.raio_mira()["dir"]
	Jogo.fauna.sumir(a)
	if parede:
		for x in range(120, 137):
			for y in range(Y, Y + 8):
				Jogo.mundo.definir_bloco(Vector3i(x, y, 130), Mundo.Bloco.AR)
	return rad_to_deg(Vector2(pra.x, pra.z).angle_to(Vector2(mira.x, mira.z)))

func test_ajuda_leve_no_dedo_e_no_controle_e_nenhuma_no_mouse() -> bool:
	var certo := []
	await _abrir()
	for quem: String in ["mouse", "controle", "dedo"]:
		for caso: Array in [[3.0, false, true], [25.0, false, false], [3.0, true, false]]:  # graus, com parede no meio, ajuda?
			await _de_novo()
			Controle.usando = quem == "controle"
			Toque.usando = quem == "dedo"
			var torto := absf(_torto(caso[0], 14.0, caso[1]))
			var bom: bool = torto > 1.0 and torto <= 6.0 if caso[2] and quem != "mouse" else torto < 0.4
			if not bom:
				print(quem, " ", caso, ": saiu ", torto, " graus torta")
			certo.append(bom)
	_fechar()
	return _certo(certo)

func _dedo(qual: int, onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = qual
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _arrasta(qual: int, de: Vector2, pra: Vector2) -> void:
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	var e := InputEventScreenDrag.new()
	e.index = qual
	e.position = tela * pra
	e.relative = tela.basis_xform(pra - de)
	Input.parse_input_event(e)
	await _quadros(2)

func test_split_puxa_no_botao_e_mira_arrastando() -> bool:
	await _abrir(true, 0)
	var c := p.toque.centro("agir")
	await _dedo(0, c, true)
	await _quadros(20)
	var yaw := j.camera_rig._yaw
	await _arrasta(0, c, c + Vector2(-90, 0))
	await _quadros(50)
	var certo := [j.arco.puxando(), not is_equal_approx(yaw, j.camera_rig._yaw)]
	await _dedo(0, c + Vector2(-90, 0), false)
	await _quadros(4)
	var no_ar := Jogo.flechas.voando()
	certo.append(no_ar.size() == 1)
	if no_ar.size() == 1:
		var pra := j.camera_rig.direcao(Vector2(0, -1))
		certo.append(rad_to_deg(pra.angle_to(no_ar[0].velocidade * Vector3(1, 0, 1))) < 1.5)
	_fechar()
	return _certo(certo)

func test_touch_segura_no_alvo_e_solta() -> bool:
	await _abrir(true, 1)
	var a := _bicho(PE + Vector3(3.0, 0, -12.0))
	var onde := j.camera_rig.camera.unproject_position(a.caixa().get_center())
	var yaw := j.camera_rig._yaw
	await _dedo(0, onde + Vector2(-60, 0), true)
	await _quadros(40)
	var certo := [j.arco.puxando()]
	await _arrasta(0, onde + Vector2(-60, 0), onde)  # puxando, o dedo leva a mira, e a câmera fica
	await _quadros(50)
	certo.append(is_equal_approx(yaw, j.camera_rig._yaw))
	await _dedo(0, onde, false)
	await _quadros(4)
	var no_ar := Jogo.flechas.voando()
	certo.append(no_ar.size() == 1)
	for i in 60:
		Jogo.flechas.passo(DT)
	certo.append(not is_instance_valid(a) or a.vida < a.vida_cheia())
	_fechar()
	return _certo(certo)

# O cervo corre, e o dedo vai atrás dele desde o começo (tarefa L114).
func test_touch_o_dedo_atras_do_bicho_ja_puxa() -> bool:
	var certo := []
	await _abrir(true, 1)
	for em_cima: bool in [true, false]:
		var a := _bicho(PE + Vector3(-3.0, 0, -12.0))
		var onde := j.camera_rig.camera.unproject_position(a.caixa().get_center()) + (Vector2.ZERO if em_cima else Vector2(380, 0))
		var yaw := j.camera_rig._yaw
		await _dedo(0, onde, true)
		for k in 14:
			await _arrasta(0, onde + Vector2(k * 8, 0), onde + Vector2(k * 8 + 8, 0))
		certo.append(j.arco.puxando() == em_cima)
		certo.append(is_equal_approx(yaw, j.camera_rig._yaw) == em_cima)  # longe de bicho, arrastar é olhar
		await _dedo(0, onde + Vector2(112, 0), false)
		Jogo.fauna.sumir(a)
		j.camera_rig._yaw = 0.0
		await _quadros(6)
	_fechar()
	return _certo(certo)

func test_touch_toque_rapido_nao_atira() -> bool:
	await _abrir(true, 1)
	var a := _bicho(PE + Vector3(0, 0, -2.0))
	var onde := j.camera_rig.camera.unproject_position(a.caixa().get_center())
	await _dedo(0, onde, true)
	await _dedo(0, onde, false)
	await _quadros(12)
	var certo := [Jogo.flechas.voando().is_empty(), is_equal_approx(a.vida, a.vida_cheia()), j.inventario.contar(&"flecha_cobre") == 4]
	_fechar()
	return _certo(certo)

# Levou uma pancada puxando (tarefa L113): começa de novo, sem gastar a flecha e sem ter que soltar o botão.
func test_pancada_larga_a_puxada() -> bool:
	await _abrir()
	Input.action_press("quebrar")
	_andar(0.8)
	var antes := j.arco.puxada
	j.receber({"dano": 9.0}, j.corpo.position + Vector3.BACK)
	var certo := [antes > 0.7, is_zero_approx(j.arco.puxada), Jogo.flechas.voando().is_empty()]
	_andar(1.0)
	certo.append(j.arco.puxada > 0.4 and j.arco.puxada < 0.8 and j.arco.quantas() == 8)
	_fechar()
	return _certo(certo)

# Na barra, o arco diz quantas flechas sobraram (tarefa L112).
func test_a_barra_conta_as_flechas() -> bool:
	await _abrir()
	var certo := [p.barra.slots[0]._conta.text == "8"]
	_tiro(1.0)
	certo.append(p.barra.slots[0]._conta.text == "7")
	j.inventario.slots[8] = null
	j.inventario.slots[9] = null
	Eventos.inventario_mudou.emit()
	certo.append(p.barra.slots[0]._conta.text == "0")
	_fechar()
	return _certo(certo)

# Na 1ª pessoa a flecha na mão aponta pra cruz, puxando pouco ou muito, e a que sai aparece saindo do arco (tarefa J1).
func test_de_perto_a_flecha_aponta_pra_cruz() -> bool:
	await _abrir()
	var certo := []
	var camera := j.camera_rig.camera
	for olhar: Vector2 in [Vector2.ZERO, Vector2(0.8, 0.3), Vector2(-2.0, -0.5)]:
		await _de_novo()
		j.camera_rig._yaw = olhar.x
		j.camera_rig._pitch = olhar.y
		await _quadros(60)  # a mão alcança o olhar
		Input.action_press("quebrar")
		for puxa: float in [0.4, 0.8]:
			_andar(puxa)
			await _quadros(40)
			var na_mao: Vector3 = (camera.global_basis.inverse() * j.de_perto._corda._flecha.global_basis.y).normalized()
			certo.append(rad_to_deg(na_mao.angle_to(Vector3.FORWARD)) < 1.5)
			if not certo[-1]:
				print("olhando ", olhar, ", puxada ", j.arco.puxada, ": a da mão aponta ", na_mao)
		var ponta := camera.global_transform.affine_inverse() * j.de_perto._corda.ponta()
		Input.action_release("quebrar")
		_andar(DT)
		var f := Jogo.flechas.voando()[0]
		var saiu := camera.global_transform.affine_inverse() * (f.position + f.do_arco)
		certo.append(rad_to_deg(ponta.angle_to(saiu)) < 1.5)  # no mesmo lugar da tela em que estava na mão
		var dir := camera.global_transform.affine_inverse().basis * f.velocidade.normalized()
		certo.append(absf(rad_to_deg(atan2(dir.x, -dir.z))) < 0.2)  # e vai reto pra cruz
		for i in 12:
			Jogo.flechas.passo(DT)
		if not Jogo.flechas.voando().is_empty():
			certo.append((f._corpo.position + Vector3.UP * Flecha.TAMANHO).length() < 0.01)  # logo o desenho está em cima dela
	_fechar()
	return _certo(certo)

# No modo touch a mira é o dedo, e não o meio da tela: a flecha da mão aponta pra ele, e a que sai aparece saindo do arco (tarefa O21).
func test_touch_a_flecha_aponta_pro_dedo() -> bool:
	await _abrir(true, 1)
	var certo := []
	var camera := j.camera_rig.camera
	var tela := camera.get_viewport().get_visible_rect().size
	for onde: Vector2 in [Vector2(0.3, 0.35), Vector2(0.5, 0.5), Vector2(0.68, 0.45), Vector2(0.45, 0.68)]:
		await _de_novo()
		await _dedo(0, tela * onde, true)
		for k in 120:
			if j.arco.puxada < 0.9:
				await Engine.get_main_loop().physics_frame
		await _quadros(30)
		var volta := camera.global_transform.affine_inverse()
		var na_mao := (volta.basis * j.de_perto._corda._flecha.global_basis.y).normalized()
		var no_dedo := (volta.basis * camera.project_ray_normal(tela * onde)).normalized()
		var ponta := volta * j.de_perto._corda.ponta()
		certo.append(j.arco.puxando() and rad_to_deg(na_mao.angle_to(no_dedo)) < 2.0)
		certo.append(camera.is_position_in_frustum(j.de_perto._corda.ponta()))
		await _dedo(0, tela * onde, false)
		await _quadros(3)
		var no_ar := Jogo.flechas.voando()
		certo.append(no_ar.size() == 1 and rad_to_deg(ponta.angle_to(volta * (no_ar[0].position + no_ar[0].do_arco))) < 2.0)
		if certo.slice(-3).has(false):
			print("dedo em ", onde, ": a da mão a ", rad_to_deg(na_mao.angle_to(no_dedo)), " graus dele; no ar ", no_ar.size())
	_fechar()
	return _certo(certo)
