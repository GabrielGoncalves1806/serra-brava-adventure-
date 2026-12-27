extends RefCounted
# A pesca no celular (tarefa X3): o botão que muda de nome no modo de botões, e o dedo na água no modo touch. E a dica que ensina o gesto.

const DT := 1.0 / 60.0
const Y := 51
const PE := Vector3(128.5, Y, 134.5)

var p: Principal
var j: Jogador
var t: Toque

func _abrir(modo: int) -> void:
	Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("modo_toque", modo)
	j = p.jogador
	t = p.find_children("*", "Toque", true, false)[0] if not p.find_children("*", "Toque", true, false).is_empty() else null
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	Jogo.tempo = 60.0
	for x in range(110, 147):
		for z in range(108, 146):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 2, z), Mundo.Bloco.PEDRA)
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.AGUA if z < 131 and z > 109 and x > 111 and x < 145 else Mundo.Bloco.TERRA)
	j._pular_pra(PE)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.25
	j.inventario.slots[0] = {"id": &"vara_pesca", "n": 1}
	j.selecionar(0)
	j.pesca.sorte.seed = 5
	await _passos(6)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Toque.apontando = false
	Input.action_release("quebrar")
	Jogo.pausar(false)
	Jogo.tempo = 0.0

func _passos(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
	await Engine.get_main_loop().process_frame

func _dedo(onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _passos(3)

func _ate(fase: Pesca.Fase) -> bool:
	for i in 1300:
		if j.pesca.fase == fase:
			return true
		await Engine.get_main_loop().physics_frame
	return false

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func test_no_modo_de_botoes() -> bool:
	await _abrir(0)
	var certo := [t != null]
	var agir := t.centro("agir")
	certo.append(t._nos["agir"].texto == "Jogar")
	await _dedo(agir, true)
	await _dedo(agir, false)
	certo.append(j.pesca.ativo())
	await _passos(2)
	certo.append(t._nos["agir"].texto == "Recolher")
	certo.append(await _ate(Pesca.Fase.FISGOU))
	await _passos(1)
	certo.append(t._nos["agir"].texto == "Puxar!")
	j.pesca.presa = &"peixe_lambari"
	await _dedo(agir, true)
	await _dedo(agir, false)
	certo.append(j.pesca.fase == Pesca.Fase.VOLTA)
	await _passos(50)
	certo.append(j.inventario.contar(&"peixe") == 1)
	_fechar()
	return _certo(certo)

func test_no_dedo_direto() -> bool:
	await _abrir(1)
	var certo := []
	var tela: Vector2 = Engine.get_main_loop().root.get_visible_rect().size
	var agua := Vector2(tela.x * 0.5, tela.y * 0.52)
	await _dedo(agua, true)
	await _dedo(agua, false)
	await _passos(3)
	certo.append(j.pesca.ativo())
	certo.append(await _ate(Pesca.Fase.FISGOU))
	j.pesca.presa = &"peixe_lambari"
	await _dedo(Vector2(tela.x * 0.55, tela.y * 0.4), true)  # encostou em qualquer lugar: já puxa, sem esperar soltar
	certo.append(j.pesca.fase == Pesca.Fase.VOLTA)
	await _dedo(Vector2(tela.x * 0.55, tela.y * 0.4), false)
	await _passos(50)
	certo.append(j.inventario.contar(&"peixe") == 1 and not j.pesca.ativo())
	_fechar()
	return _certo(certo)

func test_a_dica_ensina_ate_o_primeiro_peixe() -> bool:
	await _abrir(0)
	var d: Dicas = p.find_children("*", "Dicas", true, false)[0]
	var certo := [d._qual().contains("toque em Jogar")]
	j.pesca.ponto = PE + Vector3(0, -0.2, -8)
	j.pesca.fase = Pesca.Fase.BOIA
	certo.append(d._qual().begins_with("Espere a boia"))
	j.pesca.fase = Pesca.Fase.FISGOU
	certo.append(d._qual().begins_with("Agora!"))
	Jogo.progressao.marcar("pescou")
	certo.append(not d._qual().begins_with("Agora!"))
	_fechar()
	return _certo(certo)
