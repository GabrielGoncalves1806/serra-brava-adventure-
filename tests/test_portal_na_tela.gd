extends RefCounted
# A tela do portal (tarefa A29): pede o nome ao colocar, mostra os outros, atravessa num toque só, e escrever o nome não aperta tecla do jogo.

const Campo := preload("res://tests/campo_da_farm.gd")

var campo := Campo.new()
var j: Jogador

func _montar(toque := false) -> void:
	Toque.usando = toque
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	j = campo.p.jogador

func _fechar() -> void:
	campo.fechar()
	Toque.usando = false
	Jogo.pausar(false)

func _quadros(n: int) -> void:
	for k in n:
		await Engine.get_main_loop().process_frame

func _tecla(k: Key, letra := "") -> void:
	for ap: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.unicode = letra.unicode_at(0) if letra != "" and ap else 0
		e.pressed = ap
		Input.parse_input_event(e)
		await _quadros(1)

func test_poe_batiza_e_atravessa() -> bool:
	await _montar()
	var t := campo.p.tela_portal
	j.inventario.adicionar(&"portal", 2)
	for i in Inventario.BARRA:
		if j.inventario.slots[i] != null and j.inventario.slots[i]["id"] == &"portal":
			j.selecionar(i)
	j._pular_pra(Vector3(Campo.Q) + Vector3(4.5, 0, 6.5))
	var chao := Campo.Q + Vector3i(4, -1, 3)
	var disse := j.acoes.colocar({"bloco": chao, "normal": Vector3i.UP, "objeto": null}, j)
	var certo := [disse == "", t.visible, Jogo.pausado, t.de_nome.visible, not t.de_lista.visible, Jogo.portais.lista.size() == 1]
	if Jogo.portais.lista.is_empty():
		print("   ", disse)
		_fechar()
		return false
	var a: Estrutura = Jogo.portais.lista[0]
	certo.append(t.de_nome.campo.text == Portais.de(a).nome and t.de_nome.campo.text != "")  # já vem com um pronto
	t.de_nome.campo.grab_focus()
	t.de_nome.campo.select_all()
	for l: Array in [[KEY_M, "M"], [KEY_E, "e"], [KEY_U, "u"]]:  # o E é a tecla de usar, e o M, a do mapa
		await _tecla(l[0], l[1])
	certo.append_array([t.visible, not campo.p.tela_mapa.visible, t.de_nome.campo.text == "Meu"])
	t._guardar(t.de_nome.campo.text)
	certo.append_array([not t.visible, not Jogo.pausado, Portais.de(a).nome == "Meu"])
	var b := campo.construir(&"portal", Vector3i(14, 0, 3))
	Portais.de(b).nome = "Lá longe"
	var g := campo.construir(&"gerador", Vector3i(8, 0, 10))
	a.interagir(j)
	certo.append_array([t.visible, t.de_lista.visible, t.linhas.size() == 1, t.recado.text.contains("Sem energia nenhuma")])
	t.linhas[0].pressed.emit()  # sem energia: fica na tela, e diz por quê
	certo.append_array([t.visible, t.recado.text.contains("energia")])
	(Jogo.fabrica.peca(g) as Maquina).inserir(&"madeira", 20)
	Jogo.fabrica.ligar(g, a)
	await _quadros(6)
	t.chave.button_pressed = false
	certo.append_array([a.desligada, t.recado.text.contains("Não gasta")])
	t.chave.button_pressed = true
	await _quadros(4)
	certo.append(not a.desligada and Jogo.portais.problema(a, b) == "")
	t.linhas[0].pressed.emit()
	certo.append_array([not t.visible, Jogo.travessia.ativa(), Jogo.pausado])
	while Jogo.travessia.ativa():
		await _quadros(1)
	certo.append_array([not Jogo.pausado, j.corpo.position.distance_to(b.position) < 2.5])
	b.interagir(j)  # lá não tem fio: vale a de cá, e a tela diz
	certo.append(t.recado.text.contains("o outro lado tem"))
	t.fechar()
	_fechar()
	return Campo.certo(certo)

# Oito portais: a lista cabe na tela do celular, cada linha tem altura de dedo, e nada passa da borda.
func test_cabe_no_celular() -> bool:
	await _montar(true)
	var t := campo.p.tela_portal
	var a := campo.construir(&"portal", Vector3i(2, 0, 2))
	for k in 7:
		Portais.de(campo.construir(&"portal", Vector3i(6 + 4 * (k % 4), 0, 2 + 4 * (k / 4)))).nome = "MMMMMMMMMMMMMMMM %d" % k
	var certo := []
	for novo: bool in [true, false]:
		t.abrir(a, novo)
		await _quadros(3)
		var tela := t.get_viewport().get_visible_rect()
		for no: Control in t.find_children("*", "Control", true, false):
			if no.is_visible_in_tree() and not t.rola.is_ancestor_of(no) and not no is ColorRect:
				if not tela.grow(1).encloses(no.get_global_rect()):
					print("   passa da tela: ", no, no.get_global_rect())
					certo.append(false)
		t.fechar()
	certo.append(t.linhas.size() == 7 and t.linhas.all(func(l: LinhaDoPortal) -> bool: return l.size.y >= Tamanhos.ALVO))
	for l in t.linhas:  # o nome não encosta no que vem do lado
		var partes := l.get_child(0).get_children()
		for k in partes.size() - 1:
			certo.append(partes[k].get_global_rect().end.x <= partes[k + 1].get_global_rect().position.x + 1.0)
		certo.append(partes[-1].get_global_rect().end.x <= l.get_global_rect().end.x)
	_fechar()
	return Campo.certo(certo)

func test_o_direcional_anda_na_lista() -> bool:
	await _montar()
	var t := campo.p.tela_portal
	var a := campo.construir(&"portal", Vector3i(2, 0, 2))
	for k in 3:
		campo.construir(&"portal", Vector3i(6 + 5 * k, 0, 2))
	Portais.de(a).destino = Jogo.portais.lista[2].celula  # nem o primeiro posto, nem o mais perto
	Controle.usando = true
	t.abrir(a, false)
	await _quadros(3)
	var certo := [Controle.direcional.is_valid(), t.marcada == 0, t.linhas[0].portal == Jogo.portais.lista[2]]
	certo.append(t.linhas[0].get_global_rect().has_point(t.get_viewport().get_mouse_position()) or DisplayServer.get_name() == "headless")
	Controle.direcional.call(Vector2i.DOWN)
	Controle.direcional.call(Vector2i.DOWN)
	Controle.direcional.call(Vector2i.DOWN)
	certo.append(t.marcada == 2)
	t.fechar()
	Controle.usando = false
	certo.append(not Controle.direcional.is_valid())
	_fechar()
	return Campo.certo(certo)
