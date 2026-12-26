extends RefCounted
# O golpe de luta (tarefa L3). Jogador num tablado no céu, olhando pra -Z; os passos da física são contados na mão.

const DT := 1.0 / 60.0
const PE := Vector3(128.5, 51, 127.5)

var p: Principal
var j: Jogador

func _abrir(item: StringName) -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(120, 138):
		for z in range(119, 137):
			Jogo.mundo.definir_bloco(Vector3i(x, 50, z), Mundo.Bloco.TERRA)
	j._pular_pra(PE)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.45
	j.inventario.slots[0] = {"id": item, "n": 1} if item != &"" else null
	j.selecionar(0)
	j.set_physics_process(false)
	for i in 4:
		await Engine.get_main_loop().process_frame

func _fechar() -> void:
	Input.action_release("quebrar")
	Jogo.pausado = false
	p.free()

func _bicho(especie: String, giro: float, longe: float) -> Animal:
	var a := Jogo.fauna.criar(especie, PE + Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(giro)) * longe)
	a.set_physics_process(false)
	a.vida = 1000.0
	return a

# Anda a física e devolve [[segundos, quanto tirou], ...] deste bicho.
func _andar(a: Animal, segundos: float) -> Array:
	var tirou := []
	for i in int(round(segundos / DT)):
		var antes := a.vida
		j._physics_process(DT)
		if a.vida < antes:
			tirou.append([(i + 1) * DT, antes - a.vida])
	return tirou

func _parecido(veio: Array, era: Array) -> bool:
	if veio.size() != era.size():
		return false
	for i in era.size():
		if not is_equal_approx(veio[i], era[i]):
			return false
	return true

func test_o_dano_sai_quando_a_lamina_passa() -> bool:
	var certo := true
	for caso: Array in [[&"espada_cobre", 4.0], [&"machado2", 3.0], [&"lanca", 5.0], [&"", 1.0]]:
		await _abrir(caso[0])
		var a := _bicho("lobo", 0, 1.6)
		Input.action_press("quebrar")
		var tirou := _andar(a, DT)
		var no_aperto := tirou.size()
		Input.action_release("quebrar")  # um toque só: o golpe termina sozinho, e não repete
		tirou = _andar(a, 1.5)
		if no_aperto != 0 or tirou.size() != 1 or tirou[0][0] < 0.08 or tirou[0][0] > 0.35 or not is_equal_approx(tirou[0][1], caso[1]):
			print("'", caso[0], "': no aperto ", no_aperto, ", depois ", tirou)
			certo = false
		_fechar()
	return certo

func test_espada_segue_a_sequencia_e_recomeca() -> bool:
	await _abrir(&"espada_cobre")
	var a := _bicho("lobo", 0, 1.6)
	Input.action_press("quebrar")
	var tirou := _andar(a, 3.4)
	var quanto := tirou.slice(0, 5).map(func(t: Array) -> float: return t[1])
	Input.action_release("quebrar")
	_andar(a, 2.0)
	Input.action_press("quebrar")
	var depois := _andar(a, 0.4)
	var certo := _parecido(quanto, [4.0, 4.0, 6.0, 4.0, 4.0]) and depois.size() == 1 and is_equal_approx(depois[0][1], 4.0)
	if not certo:
		print("segurando ", tirou, ", depois de parar ", depois)
	_fechar()
	return certo

func test_lanca_bate_mais_devagar_que_a_espada() -> bool:
	var golpes := []
	for item: StringName in [&"espada_cobre", &"lanca", &"machado2"]:
		await _abrir(item)
		var a := _bicho("lobo", 0, 1.6)
		Input.action_press("quebrar")
		golpes.append(_andar(a, 7.0).size())
		_fechar()
	var certo: bool = golpes[0] >= 11 and golpes[0] <= 15 and golpes[1] >= 8 and golpes[1] <= 10 and golpes[2] >= 13 and golpes[2] <= 17
	if not certo:
		print("em 7 s, espada, lança e machado deram ", golpes)
	return certo

func test_arco_pega_quem_esta_na_frente() -> bool:
	var certo := true
	# giro e distância; quem a espada pega; quem a lança pega
	var onde := [[0, 1.6, true, true], [45, 1.7, true, false], [-45, 1.7, true, false], [180, 1.5, false, false], [100, 1.7, false, false], [20, 4.5, false, false]]
	for arma: Array in [[&"espada_ferro", 2], [&"lanca", 3]]:
		await _abrir(arma[0])
		var bichos := onde.map(func(o: Array) -> Animal: return _bicho("lobo", o[0], o[1]))
		Input.action_press("quebrar")
		_andar(bichos[0], DT)
		Input.action_release("quebrar")
		_andar(bichos[0], 0.6)
		for i in onde.size():
			if (bichos[i].vida < 1000.0) != onde[i][arma[1]]:
				print(arma[0], ": bicho a ", onde[i][0], " graus e ", onde[i][1], " m ficou com ", bichos[i].vida)
				certo = false
		_fechar()
	return certo

func test_arco_pega_mesmo_sem_mirar_e_nao_atravessa_parede() -> bool:
	await _abrir(&"espada_cobre")
	j.camera_rig._pitch = 0.6  # olhando pro céu
	await Engine.get_main_loop().process_frame
	var livre := _bicho("lobo", 35, 1.7)
	var atras := _bicho("lobo", -35, 2.2)
	for y in 3:
		for x in range(129, 132):
			Jogo.mundo.definir_bloco(Vector3i(x, 51 + y, 126), Mundo.Bloco.PEDRA)
	Input.action_press("quebrar")
	_andar(livre, 0.4)
	var certo := livre.vida < 1000.0 and atras.vida == 1000.0
	if not certo:
		print("livre ", livre.vida, ", atrás da parede ", atras.vida)
	_fechar()
	return certo

func test_trocar_de_item_ou_abrir_menu_mata_o_golpe() -> bool:
	var certo := true
	for como in 2:
		await _abrir(&"espada_cobre")
		var a := _bicho("lobo", 0, 1.6)
		Input.action_press("quebrar")
		_andar(a, DT * 2)
		Input.action_release("quebrar")
		if como == 0:
			j.selecionar(1)
		else:
			Jogo.pausado = true
			_andar(a, DT * 2)
			Jogo.pausado = false
		_andar(a, 1.0)
		if a.vida != 1000.0:
			print("o golpe saiu mesmo assim, caso ", como)
			certo = false
		_fechar()
	return certo

# Bloco e árvore: o efeito sai no aperto, e segurando repete a cada 0,42 s, como sempre foi.
func test_minerar_e_cortar_no_ritmo_de_antes() -> bool:
	var certo := true
	await _abrir(&"picareta2")
	var bloco := Vector3i(128, 51, 125)
	Jogo.mundo.definir_bloco(bloco, Mundo.Bloco.PEDRA)
	Input.action_press("quebrar")
	var quebrou := 0.0
	while Jogo.mundo.solido(bloco) and quebrou < 5.0:
		j._physics_process(DT)
		quebrou += DT
	if absf(quebrou - (Regua.golpes("pedra", &"picareta2") - 1) * 0.42) > 0.16:  # o primeiro golpe sai na hora
		print("a pedra quebrou em ", quebrou, " s")
		certo = false
	_fechar()
	await _abrir(&"machado2")
	var arvore := ObjetoMundo.new()
	arvore.configurar("arvore", bloco)
	arvore.fincar(Jogo.mundo)
	Input.action_press("quebrar")
	var vidas := []
	for i in 80:
		var antes := arvore.vida
		j._physics_process(DT)
		if arvore.vida < antes:
			vidas.append(i)
	if vidas.size() != 4 or vidas[0] > 1 or absi(vidas[3] - vidas[0] - 76) > 3:
		print("o machado bateu nos passos ", vidas)
		certo = false
	arvore.free()
	_fechar()
	return certo
