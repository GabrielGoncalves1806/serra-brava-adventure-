extends RefCounted
# Rolar pra desviar (tarefa L5). Jogador num tablado no céu, olhando pra -Z; os passos da física são contados na mão.

const DT := 1.0 / 60.0
const PE := Vector3(128.5, 51, 127.5)
const ANDAR := ["mover_frente", "mover_tras", "mover_esquerda", "mover_direita"]
const CHEIO := 14.0

var p: Principal
var j: Jogador

func _quadro() -> void:
	await Engine.get_main_loop().process_frame

func _abrir(item: StringName = &"") -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(120, 138):
		for z in range(119, 137):
			Jogo.mundo.definir_bloco(Vector3i(x, 50, z), Mundo.Bloco.TERRA)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.45
	j.inventario.slots[0] = {"id": item, "n": 5} if item != &"" else null
	j.selecionar(0)
	j.set_physics_process(false)
	for i in 4:
		await _quadro()
	_por(PE)

func _por(onde: Vector3) -> void:
	j._pular_pra(onde)
	j.estamina = CHEIO
	j.status.vida = 100.0
	_passos(2)

func _fechar() -> void:
	for acao: String in ANDAR + ["rolar", "quebrar", "pular"]:
		Input.action_release(acao)
	Jogo.pausado = false
	p.free()

func _passos(n: int) -> void:
	for i in n:
		j._physics_process(DT)

# Aperta e solta. O quadro no meio é pra o aperto não contar de novo nos passos seguintes.
func _aperta(anda := "") -> void:
	if anda != "":
		Input.action_press(anda)
	Input.action_press("rolar")
	_passos(1)
	await _quadro()
	Input.action_release("rolar")

func _solta() -> void:
	for acao: String in ANDAR:
		Input.action_release(acao)

func _bicho(onde: Vector3) -> Animal:
	var a := Jogo.fauna.criar("lobo", onde)
	a.set_physics_process(false)
	a.vida = 1000.0
	return a

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func test_rola_uns_3_metros_pra_onde_anda_e_parado_pra_tras() -> bool:
	await _abrir()
	var certo := true
	for caso: Array in [["mover_direita", Vector3.RIGHT], ["mover_esquerda", Vector3.LEFT], ["mover_frente", Vector3.FORWARD], ["mover_tras", Vector3.BACK], ["", Vector3.BACK]]:
		_por(PE)
		await _aperta(caso[0])
		_solta()  # o rumo já está decidido
		_passos(14)
		var no_meio := j.corpo.position - PE
		_passos(16)
		var foi := j.corpo.position - PE
		_passos(30)
		var fim := j.corpo.position - PE
		var longe := foi.dot(caso[1])
		if longe < 2.7 or longe > 3.8 or (foi - caso[1] * longe).length() > 0.05 or no_meio.length() < longe * 0.55 or fim.distance_to(foi) > 0.05:
			print("'", caso[0], "': no meio ", no_meio, ", no fim ", foi, ", depois ", fim)
			certo = false
	_fechar()
	return certo

func test_segue_a_camera_e_nao_muda_de_rumo_no_meio() -> bool:
	await _abrir()
	j.camera_rig._yaw = PI / 2.0  # olhando pra -X: a direita é -Z
	await _aperta("mover_direita")
	_passos(5)
	j.camera_rig._yaw = 0.0
	_solta()
	Input.action_press("mover_esquerda")
	_passos(24)
	var foi := j.corpo.position - PE
	_fechar()
	return _certo([foi.z < -2.6, absf(foi.x) < 0.2])

func test_segurar_rola_uma_vez_so() -> bool:
	await _abrir()
	Input.action_press("rolar")
	_passos(1)
	await _quadro()
	_passos(180)
	var foi := j.corpo.position.distance_to(PE)
	_fechar()
	return _certo([foi > 2.7, foi < 3.8])

func test_gasta_folego_e_sem_folego_nao_rola() -> bool:
	await _abrir()
	await _aperta()
	var gastou := CHEIO - j.estamina
	_passos(35)
	var logo_depois := j.estamina
	_passos(120)
	var descansou := j.estamina
	_por(PE)
	j.estamina = 3.0
	await _aperta()
	_passos(5)
	var parado := j.corpo.position.distance_to(PE)
	_fechar()
	return _certo([gastou > 4.0, gastou < 6.0, logo_depois <= CHEIO - gastou + 0.01, is_equal_approx(descansou, CHEIO), parado < 0.05])

func test_no_comeco_nada_acerta() -> bool:
	await _abrir()
	j.ferir(10.0)
	var parado := j.status.vida
	j.status.vida = 100.0
	await _aperta("mover_direita")
	j.ferir(10.0)
	_passos(12)  # 0,2 s
	j.ferir(10.0)
	var rolando := j.status.vida
	_passos(14)  # 0,45 s
	j.ferir(10.0)
	var no_fim := j.status.vida
	_fechar()
	return _certo([is_equal_approx(parado, 90.0), rolando == 100.0, is_equal_approx(no_fim, 90.0)])

func test_parede_segura_e_degrau_sobe() -> bool:
	await _abrir()
	for z in range(119, 137):
		for y in 3:
			Jogo.mundo.definir_bloco(Vector3i(130, 51 + y, z), Mundo.Bloco.PEDRA)
		Jogo.mundo.definir_bloco(Vector3i(126, 51, z), Mundo.Bloco.TERRA)
		Jogo.mundo.definir_bloco(Vector3i(125, 51, z), Mundo.Bloco.TERRA)
	await _aperta("mover_direita")
	_passos(35)
	var na_parede := j.corpo.position
	_solta()
	_por(PE)
	await _aperta("mover_esquerda")
	_passos(29)
	var no_degrau := j.corpo.position
	_fechar()
	return _certo([na_parede.x > 129.0, na_parede.x < 129.75, is_equal_approx(na_parede.y, 51.0), no_degrau.x < 126.5, is_equal_approx(no_degrau.y, 52.0)])

func test_beirada_de_barranco_segura_e_degrau_desce() -> bool:
	await _abrir()
	_por(Vector3(136.5, 51, 127.5))  # o tablado acaba em x = 138, no céu
	await _aperta("mover_direita")
	_solta()
	_passos(40)
	var na_beirada := j.corpo.position
	for z in range(119, 137):  # um degrau de 1 embaixo do outro lado
		Jogo.mundo.definir_bloco(Vector3i(120, 50, z), Mundo.Bloco.AR)
		Jogo.mundo.definir_bloco(Vector3i(119, 49, z), Mundo.Bloco.TERRA)
		Jogo.mundo.definir_bloco(Vector3i(120, 49, z), Mundo.Bloco.TERRA)
	_por(Vector3(122.0, 51, 127.5))
	await _aperta("mover_esquerda")
	_solta()
	_passos(40)
	var desceu := j.corpo.position
	_fechar()
	return _certo([na_beirada.x > 137.0, is_equal_approx(na_beirada.y, 51.0), desceu.x < 121.0, is_equal_approx(desceu.y, 50.0)])

func test_na_agua_e_no_ar_nao_rola() -> bool:
	await _abrir()
	for x in range(126, 132):
		for z in range(125, 131):
			for y in 2:
				Jogo.mundo.definir_bloco(Vector3i(x, 51 + y, z), Mundo.Bloco.AGUA)
	_por(PE)
	await _aperta("mover_direita")
	_solta()
	_passos(20)
	var na_agua := j.corpo.position.x - PE.x
	for x in range(126, 132):
		for z in range(125, 131):
			for y in 2:
				Jogo.mundo.definir_bloco(Vector3i(x, 51 + y, z), Mundo.Bloco.AR)
	_por(PE)
	Input.action_press("pular")
	_passos(6)
	Input.action_release("pular")
	await _aperta("mover_direita")
	_solta()
	_passos(8)
	var no_ar := j.corpo.position.x - PE.x
	var fora_do_chao := j.corpo.position.y > 51.2
	_fechar()
	return _certo([absf(na_agua) < 0.3, fora_do_chao, absf(no_ar) < 0.3])

func test_no_meio_nao_bate_nem_pula_e_depois_bate() -> bool:
	await _abrir(&"espada_cobre")
	var a := _bicho(PE + Vector3(0, 0, -1.6))
	Input.action_press("quebrar")  # o golpe já estava saindo: rolar cancela
	_passos(3)
	await _aperta("mover_direita")
	_solta()
	Input.action_press("pular")
	var alto := 0.0
	for i in 28:
		a.corpo.position = j.corpo.position + Vector3(0, 0, -1.6)
		_passos(1)
		alto = maxf(alto, j.corpo.position.y)
	var rolando := a.vida
	Input.action_release("pular")
	_passos(30)
	a.corpo.position = j.corpo.position + Vector3(0, 0, -1.6)
	_passos(40)
	var depois := a.vida
	_fechar()
	return _certo([rolando == 1000.0, alto < 51.1, depois < 1000.0])

func test_nao_atravessa_bicho() -> bool:
	await _abrir()
	var a := _bicho(PE + Vector3(1.8, 0, 0))
	await _aperta("mover_direita")
	_solta()
	_passos(35)
	var de_frente := j.corpo.position
	_por(PE)
	a.corpo.position = PE + Vector3(1.8, 0, 0.45)  # um pouco de lado: escorrega e passa
	await _aperta("mover_direita")
	_solta()
	var perto := INF
	for i in 35:
		_passos(1)
		perto = minf(perto, j.corpo.position.distance_to(a.corpo.position))
	var de_lado := j.corpo.position
	_por(PE)
	a.corpo.position = PE + Vector3(0.2, 0, 0)  # já em cima: consegue sair
	await _aperta("mover_esquerda")
	_solta()
	_passos(35)
	var saiu := PE.x - j.corpo.position.x
	_fechar()
	return _certo([de_frente.x < PE.x + 1.4, de_frente.x > PE.x + 0.5, perto > 0.55, de_lado.x > PE.x + 1.8, saiu > 2.7])

func test_menu_no_meio_acaba_e_aperto_no_menu_nao_vale() -> bool:
	await _abrir()
	await _aperta("mover_direita")
	_solta()
	_passos(5)
	Jogo.pausado = true
	_passos(3)
	var parou := j.corpo.position
	j.ferir(10.0)
	var vida := j.status.vida
	Input.action_press("rolar")
	_passos(1)
	await _quadro()
	Jogo.pausado = false
	_passos(40)
	var depois := j.corpo.position
	_fechar()
	return _certo([parou.x > PE.x + 0.3, vida < 100.0, depois.distance_to(parou) < 0.05])

func _evento_do_controle(b: JoyButton, apertou: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = apertou
	Input.parse_input_event(e)
	for i in 2:
		await _quadro()

func test_tecla_e_controle() -> bool:
	await _abrir()
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_C
	tecla.pressed = true
	var certo := [InputMap.has_action("rolar") and InputMap.event_is_action(tecla, "rolar")]
	await _evento_do_controle(JOY_BUTTON_X, true)
	certo.append(Input.is_action_pressed("rolar"))
	await _evento_do_controle(JOY_BUTTON_X, false)
	certo.append(not Input.is_action_pressed("rolar"))
	j.inventario.slots[0] = {"id": &"bau", "n": 1}
	j.selecionar(0)
	var giro: int = Jogo.construcao.giro
	await _evento_do_controle(JOY_BUTTON_X, true)
	certo.append_array([not Input.is_action_pressed("rolar"), Jogo.construcao.giro != giro])
	await _evento_do_controle(JOY_BUTTON_X, false)
	Controle.usando = false
	_fechar()
	return _certo(certo)

func _dedo(onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	for i in 2:
		await _quadro()

# Nos dois modos: rola com um toque, solta, solta também quando abre o menu, e não fica em cima de nada.
func test_botao_do_celular() -> bool:
	Toque.usando = true
	await _abrir(&"bau")  # com construção na mão aparecem todos os botões
	var t := p.toque
	var certo := []
	for modo in 2:
		Opcoes.mudar("modo_toque", modo)
		for i in 4:
			await _quadro()
		certo.append(t.a_vista("rolar"))
		await _dedo(t.centro("rolar"), true)
		certo.append(Input.is_action_pressed("rolar"))
		await _dedo(t.centro("rolar"), false)
		certo.append(not Input.is_action_pressed("rolar"))
		await _dedo(t.centro("rolar"), true)
		p.mochila.abrir()
		for i in 3:
			await _quadro()
		certo.append(not Input.is_action_pressed("rolar"))
		await _dedo(t.centro("rolar"), false)
		p.mochila.fechar()
		for i in 3:
			await _quadro()
		for tela: Vector2 in [Vector2(1280, 960), Vector2(1280, 720), Vector2(1440, 720), Vector2(1600, 720)]:
			t.arrumar(tela)
			var a := t.lugar("rolar")
			certo.append(Rect2(Vector2.ZERO, tela).encloses(a) and not a.intersects(Rect2(tela.x / 2.0 - 270.0, tela.y - 118.0, 540.0, 102.0)))
			for nome: String in ["direcional", "agir", "quebrar", "girar", "pular", "mochila", "camera", "pausa"]:
				var b := t.lugar(nome)
				if t.a_vista(nome) and a.get_center().distance_to(b.get_center()) < (a.size.x + b.size.x) / 2.0:
					print("modo ", modo, " ", tela, " rolar encosta em ", nome)
					certo.append(false)
	Opcoes.mudar("modo_toque", 0)
	Toque.usando = false
	_fechar()
	return _certo(certo)
