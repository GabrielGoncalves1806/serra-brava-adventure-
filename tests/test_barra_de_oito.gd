extends RefCounted
# A barra rápida com oito lugares (tarefa Q11). A partida de quando eram seis abre com tudo onde estava.

const TELAS := [Vector2(1600, 720), Vector2(1560, 720), Vector2(1280, 720), Vector2(1280, 960)]

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("falhou o item ", lista.find(false), " de ", lista)
	return not lista.has(false)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _abrir_jogo() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	await _quadros(3)
	return p

# O que a versão de antes gravava: 24 lugares, um item diferente em cada, e o que estava na mão no fim.
func _lista_de_antes(com_mao: bool) -> Array:
	var ids: Array = Dados.itens.keys().filter(func(id: String) -> bool: return Inventario.pilha(StringName(id)) == Inventario.PILHA)
	var lista := range(24).map(func(i: int) -> Array: return [ids[i], i + 1])
	return lista + ([[ids[30], 9]] if com_mao else [])

func test_a_lista_de_antes_abre_no_mesmo_lugar() -> bool:
	var certo := []
	for com_mao: bool in [false, true]:
		var antes := _lista_de_antes(com_mao)
		var inv := Inventario.do_jogador()
		inv.carregar(JSON.parse_string(JSON.stringify(antes)))
		for i in 24:
			var agora := i if i < 6 else i + 2  # a fileira e a coluna da mochila são as mesmas
			certo.append(inv.slots[agora] == {"id": StringName(antes[i][0]), "n": antes[i][1]})
		certo.append(inv.preso == null and inv.slots[7] == null)
		certo.append(inv.slots[6] == ({"id": StringName(antes[24][0]), "n": 9} if com_mao else null))
		# gravar e abrir de novo não empurra nada, e a lista de sempre não muda de forma: a versão de antes ainda a abre
		inv.slots[7] = {"id": &"tocha", "n": 4}
		var outro := Inventario.do_jogador()
		outro.carregar(JSON.parse_string(JSON.stringify(inv.salvar())), JSON.parse_string(JSON.stringify(inv.salvar_barra())))
		certo.append(outro.slots == inv.slots and JSON.stringify(inv.salvar()) == JSON.stringify(antes.slice(0, 24)))
	return _certo(certo)

func test_o_bau_nao_muda() -> bool:
	var bau := Bau.new()
	var antes := _lista_de_antes(false)
	bau.carregar(JSON.parse_string(JSON.stringify({"slots": antes, "aberto": true})))
	var certo := [bau.slots.slots.size() == 24]
	for i in 24:
		certo.append(bau.slots.slots[i] == {"id": StringName(antes[i][0]), "n": antes[i][1]})
	certo.append(JSON.stringify(bau.salvar()) == JSON.stringify({"slots": antes, "aberto": true}))
	return _certo(certo)

func test_o_corpo_e_o_lugar_escolhido_voltam() -> bool:
	var p := await _abrir_jogo()
	var j := p.jogador
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	d["inventario"] = _lista_de_antes(false)
	d["corpo"] = [["casaco", 1], ["escudo_madeira", 1], ["lampiao", 1], ["armadura_couro", 1], ["bota_de_mola", 1], null, ["garra_de_escalada", 1]]
	d["selecionado"] = 5
	j.carregar(d)
	var inv := j.inventario
	var certo := [inv.no(Inventario.CASACO) == &"casaco", inv.no(Inventario.SEGUNDA) == &"escudo_madeira", inv.no(Inventario.CINTURA) == &"lampiao",
		inv.no(Inventario.ARMADURA) == &"colete_couro" and inv.conjunto() == "couro", inv.no(Inventario.BOTA) == &"bota_de_mola", inv.no(Inventario.COSTAS) == &"",
		inv.no(Inventario.LUVA) == &"garra_de_escalada", j.selecionado == 5, String(j.mao()) == d["inventario"][5][0]]
	var outra: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	certo.append(not outra.has("barra"))  # vazios, a partida grava como antes
	inv.slots[6] = {"id": &"tocha", "n": 3}
	j.carregar(JSON.parse_string(JSON.stringify(j.salvar())))
	certo.append(j.inventario.slots[6] == {"id": &"tocha", "n": 3} and j.inventario.slots[7] == null)
	certo.append(outra["corpo"].slice(0, 3) == JSON.parse_string(JSON.stringify(d["corpo"].slice(0, 3))) and outra["corpo"][3] == ["colete_couro", 1.0] and outra["corpo"][4] == ["bota_de_mola", 1.0] and outra["corpo"].has(["garra_de_escalada", 1.0]))  # a de antes ainda acha os dois
	p.free()
	return _certo(certo)

# Mochila cheia e mais uma pilha na mão, vinda de um baú: fechar o jogo assim não come a pilha.
func test_cheia_e_com_a_mao_ocupada_nao_perde() -> bool:
	var inv := Inventario.do_jogador()
	for i in inv.cabem:
		inv.slots[i] = {"id": &"terra", "n": 99}
	inv.preso = {"id": &"pedra", "n": 40}
	var novo := Inventario.do_jogador()
	novo.carregar(JSON.parse_string(JSON.stringify(inv.salvar())), JSON.parse_string(JSON.stringify(inv.salvar_barra())))
	return _certo([novo.slots == inv.slots, novo.preso == {"id": &"pedra", "n": 40}])

func test_7_e_8_escolhem_e_a_volta_e_de_oito() -> bool:
	var p := await _abrir_jogo()
	var j := p.jogador
	var certo := [Inventario.BARRA == 8, p.barra.slots.size() == 8, Teclas.dizer("{barra}") == "1 a 8"]
	for par: Array in [[KEY_7, 6], [KEY_8, 7], [KEY_1, 0]]:
		for apertada: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = par[0]
			e.keycode = par[0]
			e.pressed = apertada
			Input.parse_input_event(e)
			await _quadros(2)
		certo.append(j.selecionado == par[1])
	j.selecionar(-1)
	certo.append(j.selecionado == 7)
	j.selecionar(8)
	certo.append(j.selecionado == 0)
	p.free()
	return _certo(certo)

func test_a_barra_nao_encosta_em_botao_nem_no_que_ele_arrumou() -> bool:
	var certo := []
	for arrumou: Dictionary in [{}, {"0:mochila": [10.0, -4.0, 1.0], "1:mochila": [0.0, 0.0, 1.2], "0:lampiao": [-470.0, 480.0, 1.0]}]:
		Opcoes.mudar("botoes", arrumou)
		for tela: Vector2 in TELAS:
			for modo in 2:
				var barra := LugaresToque.barra(tela)
				var lugares := LugaresToque.todos(tela, modo)
				for nome: String in lugares:
					var r: Rect2 = lugares[nome]
					var c := r.get_center()
					if c.distance_to(c.clamp(barra.position, barra.end)) < r.size.x / 2.0 - LugaresToque.FOLGA:
						print(tela, " modo ", modo, ": a barra encosta em ", nome, " ", r, " ", barra)
						certo.append(false)
	Opcoes.mudar("botoes", {"0:pular": [-100.0, -100.0, 1.0]})  # longe da barra, o que ele arrumou fica onde está
	certo.append(LugaresToque.todos(TELAS[0], 0)["pular"].get_center().is_equal_approx(Vector2(1226, 409)))
	Opcoes.mudar("botoes", {})
	return _certo(certo)

# O dedo acerta os oito, e a barra desenhada é a que os botões respeitam.
func test_no_dedo_os_oito_se_tocam() -> bool:
	var raiz: Window = Engine.get_main_loop().root
	var antes := raiz.size
	var certo := []
	for tela: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720)]:
		raiz.size = tela
		Toque.usando = true
		var p := await _abrir_jogo()
		var livre := LugaresToque.barra(raiz.get_visible_rect().size).grow(1)
		for i in 8:
			var s := p.barra.slots[i]
			certo.append(livre.encloses(s.get_global_rect()) and s.size.x >= 71.0)
			for apertada: bool in [true, false]:
				var e := InputEventScreenTouch.new()
				e.position = raiz.get_final_transform() * s.get_global_rect().get_center()
				e.pressed = apertada
				Input.parse_input_event(e)
				await _quadros(2)
			certo.append(p.jogador.selecionado == i)
		p.free()
		Toque.usando = false
	raiz.size = antes
	return _certo(certo)
