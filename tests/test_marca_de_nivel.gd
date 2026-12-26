extends RefCounted
# O nível se lê no desenho do item (tarefa L91), igual em toda tela, sem abrir nada.

func _marca(no: Control) -> int:
	for c in no.get_children():
		if c is MarcaDeNivel:
			return c.nivel if c.visible else 0
	return 0

func test_so_quem_tem_degrau_leva_marca() -> bool:
	var certo := true
	for id: String in Dados.itens:
		var item := Dados.item(StringName(id))
		var era := int(item["tier"]) if item.get("tool", "") in ["pick", "axe", "sword", "shield", "armor"] else 0
		if Ficha.nivel(StringName(id)) != era:
			certo = false
	return certo and Ficha.nivel(&"picareta4") == 4 and Ficha.nivel(&"espada_bronze") == 2 and Ficha.nivel(&"lanca") == 0 and Ficha.nivel(&"madeira") == 0

func test_o_slot_troca_a_marca_com_o_item() -> bool:
	var s := Slot.new(64, true)
	var veio := []
	for item: Variant in [{"id": &"picareta4", "n": 1}, {"id": &"madeira", "n": 5}, {"id": &"espada_cobre", "n": 1}, null, {"id": &"escudo_ferro", "n": 1}]:
		s.mostrar(item, false, &"tocha")
		veio.append(_marca(s._icone))
	s.free()
	if veio != [4, 0, 1, 0, 2]:
		print(veio)
	return veio == [4, 0, 1, 0, 2]

func test_aparece_na_mao_na_mochila_na_oficina_e_na_jornada() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	Jogo.receitas = Descobertas.todas()
	p.jogador.inventario.slots[0] = {"id": &"machado3", "n": 1}
	Eventos.inventario_mudou.emit()
	p.mochila.abrir()
	await Engine.get_main_loop().process_frame
	var certo := [_marca(p.barra.slots[0]._icone) == 3, _marca(p.mochila.slots[0]._icone) == 3]
	for c in p.mochila.cartoes:
		if c.receita["saida"] == "espada_ferro":
			certo.append(c.find_children("*", "TextureRect", true, false).any(func(t: Control) -> bool: return _marca(t) == 3))
	certo.append(certo.size() == 3)
	p.mochila.slots[0].clicado.emit(false, false)
	await Engine.get_main_loop().process_frame
	await Engine.get_main_loop().process_frame
	var no_mouse: ItemNoMouse = p.mochila.get_children().filter(func(n: Node) -> bool: return n is ItemNoMouse)[0]
	certo.append(_marca(no_mouse._figura) == 3 and _marca(p.mochila.slots[0]._icone) == 0)
	var f := FichaDoNo._figura("picareta4", 40)
	certo.append(_marca(f) == 4)
	f.free()
	p.free()
	Jogo.pausar(false)
	if certo.has(false):
		print(certo)
	return not certo.has(false)
