extends RefCounted
# Tarefa P7: depois de um remédio ou curativo, os dois esperam. Sem isso, dava pra ficar parado bebendo.

const DT := 1.0 / 60.0

var p: Principal
var j: Jogador
var _avisos: Array[String] = []

func _novo() -> Status:
	var s := Status.new()
	s.vida = 10.0
	s.fome = 50.0
	return s

func _abrir(dedo := false) -> void:
	Toque.usando = dedo
	Opcoes.mudar("modo_toque", 0)
	Jogo.semente = 12345
	Jogo.concluidos = []
	Salvar.caminho = "user://save_espera.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Salvar.automatico = false
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	for k in j.inventario.slots.size():
		j.inventario.slots[k] = null
	j.inventario.slots[0] = {"id": &"remedio", "n": 3}
	j.inventario.slots[1] = {"id": &"curativo", "n": 3}
	j.inventario.slots[2] = {"id": &"assada", "n": 3}
	j.selecionar(0)
	j.status.vida = 10.0

func _fechar() -> void:
	Input.action_release("quebrar")
	p.free()
	Toque.usando = false
	Jogo.pausar(false)
	Jogo.concluidos = []
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save_espera.json"))

func _diz(certo: Array) -> bool:
	var falhou := range(certo.size()).filter(func(i: int) -> bool: return not certo[i])
	if not falhou.is_empty():
		print("   falhou: ", falhou, " de ", certo)
	return falhou.is_empty()

func test_depois_de_um_os_dois_esperam() -> bool:
	var s := _novo()
	var certo := [s.comer(&"remedio") == "", s.vida == 70.0, s.espera == 20.0,
		s.comer(&"curativo") == "Espere 20 s pra se curar de novo", s.vida == 70.0, s.espera == 20.0]
	s.vida = 10.0
	s.passar(19.0)
	certo.append_array([s.comer(&"remedio") == "Espere 1 s pra se curar de novo", s.comer(&"curativo") != ""])
	s.passar(1.1)
	s.vida = 10.0
	certo.append_array([s.espera == 0.0, s.comer(&"curativo") == "", s.espera == 10.0, s.comer(&"remedio") != ""])
	s.passar(10.0)
	certo.append(s.comer(&"remedio") == "")
	s.vida = 100.0  # de vida cheia, o que se diz é isso
	certo.append(s.comer(&"curativo") == "Tá com a vida inteira")
	s.free()
	return _diz(certo)

func test_comida_e_prato_nao_esperam() -> bool:
	var s := _novo()
	s.comer(&"remedio")
	s.fome = 10.0
	var certo := [s.comer(&"assada") == "", s.comer(&"carne") == "", s.comer(&"ensopado") == "", s.espera == 20.0]
	certo.append_array([s.falta_da(&"assada") == 0.0, s.falta_da(&"ensopado") == 0.0, s.falta_da(&"remedio") == 1.0, s.falta_da(&"curativo") == 1.0])
	s.free()
	return _diz(certo)

func test_vai_no_save_e_dormir_zera() -> bool:
	var s := _novo()
	var certo := [not s.salvar().has("espera")]  # sem espera, o save é o de antes
	s.comer(&"remedio")
	s.passar(5.0)
	var outro := _novo()
	outro.carregar(JSON.parse_string(JSON.stringify(s.salvar())))
	certo.append_array([outro.espera == 15.0, is_equal_approx(outro.falta_da(&"curativo"), 0.75)])
	outro.dormir(1.0)
	certo.append(outro.espera == 0.0)
	s.carregar({})
	certo.append(s.espera == 0.0)
	s.free()
	outro.free()
	return _diz(certo)

func test_na_mao_nao_gasta_e_diz_por_que_e_desmaiar_zera() -> bool:
	_abrir()
	_avisos.clear()
	var ouvir := func(t: String) -> void: _avisos.append(t)
	Eventos.aviso.connect(ouvir)
	Input.action_press("quebrar")
	for k in 200:  # segurando: a primeira bebe, as outras esperam
		j._physics_process(DT)
	Input.action_release("quebrar")
	var certo := [j.inventario.contar(&"remedio") == 2, j.status.vida == 70.0, _avisos.any(func(t: String) -> bool: return t.begins_with("Espere"))]
	j.renascer()
	certo.append(j.status.espera == 0.0)
	Eventos.aviso.disconnect(ouvir)
	_fechar()
	return _diz(certo)

func test_a_barra_a_mochila_e_o_botao_mostram() -> bool:
	_abrir(true)
	j.status.comer(&"remedio")
	p.barra._process(0.1)
	var certo := [p.barra.slots[0].espera == 1.0, p.barra.slots[1].espera == 1.0, p.barra.slots[2].espera == 0.0]
	j.status.passar(10.0)
	p.barra._process(0.1)
	p.toque._process(0.1)
	certo.append_array([is_equal_approx(p.barra.slots[0].espera, 0.5), is_equal_approx(p.toque._nos["agir"].espera, 0.5)])
	j.selecionar(2)
	p.toque._process(0.1)
	certo.append(p.toque._nos["agir"].espera == 0.0)
	p.mochila.abrir()
	certo.append_array([is_equal_approx(p.mochila._grade.slots[1].espera, 0.5), p.mochila._grade.slots[2].espera == 0.0])
	_fechar()
	return _diz(certo)

func test_a_ficha_diz_a_espera() -> bool:
	return _diz([Ficha.serve(&"remedio").contains("20 s"), Ficha.serve(&"curativo").contains("10 s"), not Ficha.serve(&"assada").contains(" s,")])
