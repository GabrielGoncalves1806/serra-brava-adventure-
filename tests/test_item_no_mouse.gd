extends RefCounted
# A pilha presa no mouse (tarefa S2). A soma nunca muda, venha o clique que vier.

func _inv(coisas: Dictionary) -> Inventario:
	var inv := Inventario.new()
	for i: int in coisas:
		inv.slots[i] = {"id": coisas[i][0], "n": coisas[i][1]}
	return inv

func _ve(inv: Inventario, i: int, id: StringName, n: int) -> bool:
	return inv.slots[i] == null if n == 0 else inv.slots[i] != null and inv.slots[i]["id"] == id and inv.slots[i]["n"] == n

func test_pega_larga_junta_e_troca() -> bool:
	var inv := _inv({0: [&"pedra", 10], 3: [&"madeira", 5], 4: [&"pedra", 95]})
	inv.clicar(0)
	var certo: bool = inv.preso == {"id": &"pedra", "n": 10} and _ve(inv, 0, &"", 0)
	inv.clicar(7)
	certo = certo and inv.preso == null and _ve(inv, 7, &"pedra", 10)
	inv.clicar(7)
	inv.clicar(4)  # só cabem 4: o resto continua preso
	certo = certo and _ve(inv, 4, &"pedra", 99) and inv.preso["n"] == 6
	inv.clicar(3)  # outro item: troca
	certo = certo and _ve(inv, 3, &"pedra", 6) and inv.preso == {"id": &"madeira", "n": 5}
	inv.clicar(1)
	inv.clicar(2)  # vazio com vazio, nada
	return certo and _ve(inv, 1, &"madeira", 5) and inv.preso == null

func test_direito_divide_e_larga_um() -> bool:
	var inv := _inv({0: [&"pedra", 9], 2: [&"machado1", 1]})
	inv.clicar(0, true)
	var certo: bool = inv.preso["n"] == 5 and _ve(inv, 0, &"pedra", 4)
	inv.clicar(1, true)
	inv.clicar(1, true)
	certo = certo and _ve(inv, 1, &"pedra", 2) and inv.preso["n"] == 3
	inv.clicar(2, true)  # em cima de outro item o direito não faz nada
	certo = certo and _ve(inv, 2, &"machado1", 1) and inv.preso["n"] == 3
	for i in 3:
		inv.clicar(5, true)
	return certo and inv.preso == null and _ve(inv, 5, &"pedra", 3)

func test_shift_troca_de_fileira() -> bool:
	var inv := _inv({0: [&"pedra", 10], 8: [&"pedra", 95], 9: [&"madeira", 3]})
	inv.trocar_de_fileira(0)
	var certo := _ve(inv, 0, &"", 0) and _ve(inv, 8, &"pedra", 99) and _ve(inv, 6, &"pedra", 6)
	inv.trocar_de_fileira(9)
	certo = certo and _ve(inv, 0, &"madeira", 3) and _ve(inv, 9, &"", 0)
	for i in range(1, 6):
		inv.slots[i] = {"id": &"machado1", "n": 1}
	inv.trocar_de_fileira(6)  # barra cheia: fica onde está
	return certo and _ve(inv, 6, &"pedra", 6)

func test_entre_mochila_e_bau() -> bool:
	var inv := _inv({0: [&"pedra", 10]})
	var bau := _inv({5: [&"pedra", 1]})
	inv.clicar(0)
	inv.clicar(5, true, bau)
	var certo: bool = _ve(bau, 5, &"pedra", 2) and inv.preso["n"] == 9
	inv.clicar(5, false, bau)
	certo = certo and _ve(bau, 5, &"pedra", 11) and inv.preso == null
	bau.passar(5, inv)
	certo = certo and bau.contar(&"pedra") == 0 and inv.contar(&"pedra") == 11
	# não coube tudo: o resto fica
	var cheio := Inventario.new()
	for i in Inventario.TAMANHO:
		cheio.slots[i] = {"id": &"terra", "n": 99}
	cheio.slots[3]["n"] = 97
	var outro := _inv({2: [&"terra", 5]})
	outro.passar(2, cheio)
	return certo and _ve(outro, 2, &"terra", 3) and cheio.slots[3]["n"] == 99

func test_salvar_com_item_preso_nao_perde() -> bool:
	var inv := _inv({0: [&"pedra", 10], 1: [&"madeira", 4]})
	inv.clicar(0, true)
	var novo := Inventario.new()
	novo.carregar(JSON.parse_string(JSON.stringify(inv.salvar())))
	var certo: bool = novo.contar(&"pedra") == 10 and novo.contar(&"madeira") == 4 and novo.preso == null
	certo = certo and inv.preso["n"] == 5  # salvar não mexe em quem está jogando
	return certo and inv.devolver_preso().is_empty() and inv.contar(&"pedra") == 10 and inv.preso == null

# Cliques de verdade, pelo mouse, na tela de verdade.
func _mouse(botao: MouseButton, onde: Vector2, apertou: bool, shift := false) -> void:
	var raiz := Engine.get_main_loop().root as Window
	var e := InputEventMouseButton.new()
	e.button_index = botao
	e.pressed = apertou
	e.shift_pressed = shift
	e.position = raiz.get_final_transform() * onde
	e.global_position = e.position
	raiz.push_input(e)
	await Engine.get_main_loop().process_frame

func _meio(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func test_na_tela_clicar_arrastar_e_jogar_fora() -> bool:
	var raiz := Engine.get_main_loop().root as Window
	var antes := raiz.size
	raiz.size = Vector2i(1280, 720)
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	raiz.add_child(p)
	await Engine.get_main_loop().process_frame
	var inv := p.jogador.inventario
	inv.adicionar(&"pedra", 8)
	p.mochila.abrir()
	for i in 4:
		await Engine.get_main_loop().process_frame
	var s := p.mochila.slots
	# clica, solta, clica no destino
	for i: int in [0, 10]:
		await _mouse(MOUSE_BUTTON_LEFT, _meio(s[i]), true)
		await _mouse(MOUSE_BUTTON_LEFT, _meio(s[i]), false)
	var certo := _ve(inv, 10, &"pedra", 8)
	if not certo:
		print("clicar: ", inv.slots, inv.preso)
	# arrasta
	await _mouse(MOUSE_BUTTON_LEFT, _meio(s[10]), true)
	await _mouse(MOUSE_BUTTON_LEFT, _meio(s[3]), false)
	if not _ve(inv, 3, &"pedra", 8) or inv.preso != null:
		print("arrastar: ", inv.slots, inv.preso)
		certo = false
	# metade no mouse, e joga fora do painel: um, depois o resto
	await _mouse(MOUSE_BUTTON_RIGHT, _meio(s[3]), true)
	await _mouse(MOUSE_BUTTON_RIGHT, _meio(s[3]), false)
	await _mouse(MOUSE_BUTTON_RIGHT, Vector2(20, 400), true)
	await _mouse(MOUSE_BUTTON_LEFT, Vector2(20, 400), true)
	var no_chao := 0
	for d in Jogo.drops.lista():
		no_chao += d.n
	if no_chao != 4 or inv.contar(&"pedra") != 4 or inv.preso != null:
		print("jogar fora: chão=", no_chao, " mochila=", inv.contar(&"pedra"), " preso=", inv.preso)
		certo = false
	# fechou com item preso: volta pra mochila
	await _mouse(MOUSE_BUTTON_LEFT, _meio(s[3]), true)
	p.mochila.fechar()
	certo = certo and inv.preso == null and inv.contar(&"pedra") == 4
	p.free()
	raiz.size = antes
	return certo

func test_na_maquina_e_no_bau() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var y := 45
	for x in range(60, 70):
		for z in range(60, 70):
			Jogo.mundo.definir_bloco(Vector3i(x, y - 1, z), Mundo.Bloco.TERRA)
	p.jogador._pular_pra(Vector3(64.5, y, 64.5))
	Jogo.construcao.colocar(&"serraria", Vector3i(64, y, 61), 0)
	Jogo.construcao.colocar(&"bau", Vector3i(62, y, 63), 0)
	var inv := p.jogador.inventario
	var tela := p.tela_maquina
	inv.adicionar(&"madeira", 40)
	Jogo.construcao.em(Vector3i(64, y, 61)).interagir(p.jogador)
	var m: Maquina = Jogo.fabrica.peca(Jogo.construcao.em(Vector3i(64, y, 61)))
	tela.mochila[0].clicado.emit(false, false)
	tela.dentro[0].clicado.emit(true, false)  # direito larga uma
	var certo: bool = m.entrada == {&"madeira": 1} and inv.preso["n"] == 39
	tela.dentro[0].clicado.emit(false, false)  # cabem 30: o resto fica no mouse
	certo = certo and m.entrada == {&"madeira": 30} and inv.preso["n"] == 10
	tela.mochila[4].clicado.emit(false, false)
	tela.dentro[0].clicado.emit(false, false)  # mão vazia: pega de volta
	certo = certo and m.entrada.is_empty() and inv.preso["n"] == 30 and _ve(inv, 4, &"madeira", 10)
	tela.fechar()
	certo = certo and inv.preso == null and inv.contar(&"madeira") == 40
	Jogo.construcao.em(Vector3i(62, y, 63)).interagir(p.jogador)
	var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(Vector3i(62, y, 63)))
	tela.mochila[4].clicado.emit(false, true)
	certo = certo and bau.conteudo().get(&"madeira", 0) + inv.contar(&"madeira") == 40 and bau.conteudo().has(&"madeira")
	tela.mochila[0].clicado.emit(false, false)
	if inv.preso != null:
		tela.dentro[13].clicado.emit(false, false)
		certo = certo and bau.slots.slots[13] != null and bau.slots.slots[13]["id"] == &"madeira"
	certo = certo and bau.conteudo()[&"madeira"] + inv.contar(&"madeira") == 40
	if not certo:
		print("bau=", bau.conteudo(), " mochila=", inv.slots, " preso=", inv.preso)
	p.free()
	return certo
