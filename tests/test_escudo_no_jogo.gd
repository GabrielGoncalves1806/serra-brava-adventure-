extends RefCounted
# O escudo nos quatro jeitos de jogar (tarefa L47): quem levanta, quem continua colocando, e o botão do celular.

const S := Inventario.SEGUNDA
const PE := Vector3(128.5, 51, 127.5)
const TELAS := [Vector2(1280, 960), Vector2(1280, 720), Vector2(1440, 720), Vector2(1560, 720), Vector2(1600, 720)]
const ACOES := ["colocar", "defender", "quebrar", "mover_frente", "mover_direita", "correr", "rolar"]

var p: Principal
var j: Jogador

func _abrir(item: StringName, escudo: StringName = &"escudo_madeira", modo := -1) -> void:
	Toque.usando = modo >= 0
	Controle.usando = false
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("modo_toque", maxi(0, modo))
	Opcoes.mudar("botoes", {})
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(118, 140):
		for z in range(112, 134):
			Jogo.mundo.definir_bloco(Vector3i(x, 50, z), Mundo.Bloco.TERRA)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.9
	j.inventario.slots[S] = {"id": escudo, "n": 1} if escudo != &"" else null
	_na_mao(item)
	j._pular_pra(PE)
	await _quadros(6)

func _na_mao(item: StringName, n := 5) -> void:
	j.inventario.slots[0] = null if item == &"" else {"id": item, "n": mini(n, Inventario.pilha(item))}
	j.selecionar(0)

func _fechar() -> void:
	for acao: String in ACOES:
		Input.action_release(acao)
	Opcoes.mudar("modo_toque", 0)
	Opcoes.mudar("botoes", {})
	Jogo.pausado = false
	p.free()
	Toque.usando = false

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _dedo(qual: int, onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = qual
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(3)

func _arrasta(qual: int, de: Vector2, pra: Vector2) -> void:
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	var e := InputEventScreenDrag.new()
	e.index = qual
	e.position = tela * pra
	e.relative = tela.basis_xform(pra - de)
	Input.parse_input_event(e)
	await _quadros(3)

func _terra() -> int:
	return j.inventario.contar(&"terra")

func test_botao_direito_e_lt_defendem_com_arma_e_colocam_com_o_resto() -> bool:
	await _abrir(&"")
	var certo := []
	var gatilho := InputEventJoypadMotion.new()
	gatilho.axis = JOY_AXIS_TRIGGER_LEFT
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_RIGHT
	for item: StringName in [&"", &"espada_cobre", &"lanca", &"machado1", &"picareta2", &"enxada",
			&"terra", &"pedra", &"bau", &"parede", &"muda_arvore", &"fio_cobre", &"tocha", &"carne", &"assada", &"fruta", &"semente_milho", &"madeira"]:
		var arma: bool = item == &"" or Dados.item(item).has("tool")
		for jeito: String in ["mouse", "controle"]:
			_na_mao(item)
			await _quadros(1)
			for apertou: bool in [true, false]:
				if jeito == "mouse":
					clique.pressed = apertou
					Input.parse_input_event(clique.duplicate())
				else:
					gatilho.axis_value = 1.0 if apertou else 0.0
					Input.parse_input_event(gatilho.duplicate())
				await _quadros(4)
				if j.escudo.erguido != (arma and apertou):
					print(jeito, " com ", item, ", apertado ", apertou, ": erguido ", j.escudo.erguido)
					certo.append(false)
	_fechar()
	return _certo(certo)

func test_bloco_na_mao_continua_indo_pro_chao_e_o_ultimo_nao_levanta_o_escudo() -> bool:
	await _abrir(&"terra")
	Input.action_press("colocar")
	await _quadros(3)
	var pos := _terra()
	Input.action_release("colocar")
	await _quadros(2)
	_na_mao(&"terra", 1)
	j._pular_pra(PE + Vector3(4, 0, 0))
	await _quadros(20)
	Input.action_press("colocar")
	await _quadros(10)
	var acabou := j.mao() == &""
	var ergueu := j.escudo.erguido
	_fechar()
	return _certo([pos == 4, acabou, not ergueu])

func test_sem_escudo_o_botao_direito_nao_faz_nada() -> bool:
	await _abrir(&"espada_cobre", &"")
	Input.action_press("colocar")
	Input.action_press("mover_frente")
	await _quadros(4)
	var de := j.corpo.position
	await _quadros(20)
	var andou := j.corpo.position.distance_to(de)
	var ergueu := j.escudo.erguido
	_fechar()
	return _certo([not ergueu, andou > 4.2 * 20.0 / 60.0 * 0.9])

func test_defendendo_anda_devagar_nao_corre_e_nao_bate() -> bool:
	await _abrir(&"espada_cobre")
	Input.action_press("colocar")
	Input.action_press("correr")
	Input.action_press("mover_frente")
	Input.action_press("quebrar")
	await _quadros(4)
	var de := j.corpo.position
	await _quadros(30)
	var andou := j.corpo.position.distance_to(de) / 0.5
	var bateu := j.golpe.numero
	var ergueu := j.escudo.erguido
	Input.action_release("colocar")
	await _quadros(4)
	var depois := j.golpe.numero
	_fechar()
	return _certo([ergueu, andou > 1.2, andou < 3.0, bateu == 0, depois > 0])

func test_de_guarda_erguida_o_folego_nao_volta() -> bool:
	await _abrir(&"espada_cobre")
	Input.action_press("colocar")
	await _quadros(3)
	j.estamina = 5.0
	await _quadros(40)
	var erguido := j.estamina
	Input.action_release("colocar")
	await _quadros(90)
	var depois := j.estamina
	_fechar()
	return _certo([is_equal_approx(erguido, 5.0), is_equal_approx(depois, 14.0)])

# O escudo aponta pra onde a câmera olha, mesmo andando pro lado: é girando ela que se acompanha o bicho.
func test_o_escudo_segue_a_camera() -> bool:
	await _abrir(&"espada_cobre")
	j.camera_rig.usar(CameraRig.Modo.TERCEIRA)
	Input.action_press("colocar")
	Input.action_press("mover_direita")
	await _quadros(30)
	var certo := [j.escudo.frente().angle_to(Vector3.FORWARD) < 0.05, j.boneco.basis.z.angle_to(Vector3.FORWARD) < 0.25]
	j.camera_rig._yaw = PI / 2.0
	await _quadros(30)
	certo.append_array([j.escudo.frente().angle_to(Vector3.LEFT) < 0.05, j.boneco.basis.z.angle_to(Vector3.LEFT) < 0.25])
	_fechar()
	return _certo(certo)

func test_no_celular_o_botao_segura_e_gira_a_camera_com_o_mesmo_dedo() -> bool:
	var certo := []
	for modo in 2:
		await _abrir(&"espada_cobre", &"tocha", modo)
		var t := p.toque
		certo.append(not t.a_vista("defender"))
		j.inventario.slots[S] = {"id": &"escudo_madeira", "n": 1}
		await _quadros(3)
		certo.append(t.a_vista("defender"))
		var cruz := t.centro("direcional")
		await _dedo(0, cruz, true)
		await _arrasta(0, cruz, cruz + Vector2(0, -60))
		var onde := t.centro("defender")
		await _dedo(1, onde, true)
		var de := j.camera_rig._yaw
		certo.append_array([j.escudo.erguido, Input.is_action_pressed("mover_frente")])
		await _arrasta(1, onde, onde + Vector2(-40, 0))
		await _arrasta(1, onde + Vector2(-40, 0), onde + Vector2(-140, 0))
		certo.append_array([j.escudo.erguido, absf(j.camera_rig._yaw - de) > 0.2])
		await _dedo(1, onde + Vector2(-140, 0), false)
		certo.append_array([not j.escudo.erguido, Input.is_action_pressed("mover_frente"), j.golpe.numero == 0])
		# com bloco na mão, na emboscada, o botão defende do mesmo jeito
		_na_mao(&"terra")
		await _quadros(2)
		await _dedo(1, onde, true)
		certo.append_array([j.escudo.erguido, _terra() == 5])
		p.pausa.alternar()
		await _quadros(3)
		certo.append(not Input.is_action_pressed("defender"))
		p.pausa.alternar()
		await _dedo(1, onde, false)
		await _dedo(0, cruz, false)
		_fechar()
	return _certo(certo)

# O botão novo nasce livre em qualquer tela, e também em cima de qualquer arrumação que já existia. E não empurra ninguém.
func test_o_botao_novo_nao_encosta_em_nada_nem_na_arrumacao_antiga() -> bool:
	var certo := true
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	for rodada in 40:
		for modo in 2:
			for tela: Vector2 in TELAS:
				Opcoes.mudar("botoes", {})
				var fabrica := LugaresToque.todos(tela, modo)
				if rodada == 1:  # alguém já mora bem ali
					LugaresToque.arrumar(modo, "rolar", fabrica["defender"].get_center() - fabrica["rolar"].get_center(), 1.0)
				elif rodada > 1:
					for nome: String in fabrica:
						if nome == "defender":
							continue
						var antes := (Opcoes.pegar("botoes") as Dictionary).duplicate()
						LugaresToque.arrumar(modo, nome, Vector2(sorte.randf_range(-260, 160), sorte.randf_range(-260, 160)), sorte.randf_range(0.7, 1.5))
						if LugaresToque.bate(nome, tela, modo):  # o editor não deixaria
							Opcoes.mudar("botoes", antes)
				var lugares := LugaresToque.todos(tela, modo)
				var meu: Rect2 = lugares["defender"]
				if LugaresToque.bate("defender", tela, modo) or not Rect2(Vector2.ZERO, tela).encloses(meu):
					print("rodada ", rodada, " modo ", modo, " ", tela, ": ", meu, " bate em alguém")
					certo = false
				for nome: String in lugares:
					var a := LugaresToque.ajuste(modo, nome)
					var devia := (fabrica[nome].get_center() + a[0]) as Vector2
					if not nome in LugaresToque.NOVOS and Rect2(Vector2.ZERO, tela).grow(-170).has_point(devia) and lugares[nome].get_center().distance_to(devia) > 0.5:
						print("rodada ", rodada, ": ", nome, " saiu do lugar dele")
						certo = false
	Opcoes.mudar("botoes", {})
	return certo

# Na tela dele, bater, rolar e defender cabem no mesmo dedão.
func test_na_tela_dele_fica_perto_de_bater_e_de_rolar() -> bool:
	Opcoes.mudar("botoes", {})
	var certo := []
	for modo in 2:
		var l := LugaresToque.todos(Vector2(1600, 720), modo)
		var meu: Vector2 = l["defender"].get_center()
		for outro: String in ["rolar", "pular"] + (["agir"] if modo == 0 else []):
			certo.append(meu.distance_to(l[outro].get_center()) < 260.0)
		certo.append(meu.distance_to(Vector2(1600, 720)) < 380.0)
	return _certo(certo)

func test_da_pra_arrastar_no_editor_e_fica_guardado() -> bool:
	Opcoes.mudar("botoes", {})
	var tela := Vector2(1600, 720)
	for modo in 2:
		var antes: Vector2 = LugaresToque.todos(tela, modo)["defender"].get_center()
		LugaresToque.arrumar(modo, "defender", Vector2(-120, -200), 1.2)
		var r: Rect2 = LugaresToque.todos(tela, modo)["defender"]
		if r.get_center().distance_to(antes + Vector2(-120, -200)) > 1.0 or not is_equal_approx(r.size.x, LugaresToque.LADOS["defender"] * 1.2):
			print("modo ", modo, ": foi pra ", r)
			Opcoes.mudar("botoes", {})
			return false
	Opcoes.mudar("botoes", {})
	return true

# A borda de baixo é do Android: o dedo que segura não pode morar nela.
func test_nao_encosta_na_borda_de_baixo() -> bool:
	Opcoes.mudar("botoes", {})
	var certo := true
	for modo in 2:
		for tela: Vector2 in TELAS:
			var r: Rect2 = LugaresToque.todos(tela, modo)["defender"]
			if r.end.y > tela.y - 14.0:
				print("modo ", modo, " ", tela, ": acaba em ", r.end.y)
				certo = false
	return certo

# De cima não há câmera pra apontar: no mouse é o cursor, no dedo é quem está brigando.
func test_na_visao_de_cima_aponta_pro_cursor_ou_pro_bicho() -> bool:
	var certo := []
	for modo: int in [-1, 0, 1]:
		await _abrir(&"espada_cobre", &"escudo_madeira", modo)
		j.camera_rig.usar(CameraRig.Modo.CIMA)
		await _quadros(20)
		var a := Jogo.fauna.criar("javali", PE + Vector3(3, 0, 0))
		a.set_physics_process(false)
		a.estado = Animal.Estado.ATACA
		Input.action_press("defender")
		await _quadros(3)
		if modo >= 0:
			certo.append(j.escudo.frente().angle_to(Vector3.RIGHT) < 0.2)
		else:
			j.raio = {"origem": PE + Vector3(-3, 20, 0), "dir": Vector3.DOWN, "ate": 9.0}
			certo.append(j.escudo.frente().angle_to(Vector3.LEFT) < 0.2)
		_fechar()
	return _certo(certo)

# Cada dica fala com as palavras de cada jeito de jogar, e some quando a pessoa aprende.
func test_as_dicas_ensinam_na_ordem_e_somem() -> bool:
	var certo := []
	for caso: Array in [[-1, "botão direito"], [0, "botão do escudo"], [1, "botão do escudo"]]:
		await _abrir(&"espada_cobre", &"", caso[0])
		var d: Dicas = p.barra.find_children("*", "Dicas", true, false)[0]
		for passo: Array in Dicas.PASSOS + [["encarado"], ["rolar"], ["rolar_tecla"], ["noite"], ["caverna"]]:
			Jogo.progressao.marcar("dica:" + passo[0])
		Jogo.covil.visto = true
		certo.append(d._qual() == "")
		j.inventario.slots[8] = {"id": &"escudo_madeira", "n": 1}
		certo.append(d._qual().contains("2ª mão"))
		j.inventario.mover(8, S)
		certo.append(d._qual() == "")
		var a := Jogo.fauna.criar("javali", PE + Vector3(0, 0, -3))
		a.set_physics_process(false)
		a.estado = Animal.Estado.ATACA
		certo.append(d._qual().contains(caso[1]))
		j.escudo.numero = 1
		j.escudo.defesa = Escudo.Defesa.SEGUROU
		certo.append(d._qual().contains("na hora"))
		j.escudo.defesa = Escudo.Defesa.APAROU
		certo.append(d._qual() == "")
		_fechar()
		Jogo.concluidos = []
	return _certo(certo)
