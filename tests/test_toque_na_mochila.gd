extends RefCounted
# Mexer na mochila com o dedo (tarefa Q10): tocar marca, tocar em outro troca, segurar divide, dois toques mandam. Item nunca some nem dobra, em nenhum gesto interrompido.

const CHAO := Vector3i(130, 50, 127)

var p: Principal
var j: Jogador
var inv: Inventario
var _tela: Vector2i

func _abrir(dedo := true) -> void:
	_tela = Engine.get_main_loop().root.size
	Engine.get_main_loop().root.size = Vector2i(1600, 720) if dedo else Vector2i(1280, 720)
	Toque.usando = dedo
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(2)
	j = p.jogador
	inv = j.inventario
	Jogo.fauna.set_physics_process(false)
	Jogo.concluidos = Dados.objetivos_arr.map(func(n: Dictionary) -> String: return n["id"])  # prêmio de quest caindo na mochila mudaria a soma
	for x in range(-3, 6):
		for z in range(-6, 4):
			for y in range(-1, 5):
				Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 128 + z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(128.5, 50, 127.5))

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Controle.usando = false
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _pra_tela(onde: Vector2) -> Vector2:
	return Engine.get_main_loop().root.get_final_transform() * onde

func _dedo(onde: Vector2, encosta: bool, qual := 0, cancelado := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = qual
	e.position = _pra_tela(onde)
	e.pressed = encosta
	e.canceled = cancelado
	Input.parse_input_event(e)
	await _quadros(2)

func _anda(de: Vector2, pra: Vector2, qual := 0) -> void:
	for i in range(1, 5):
		var e := InputEventScreenDrag.new()
		e.index = qual
		e.position = _pra_tela(de.lerp(pra, i / 4.0))
		e.relative = _pra_tela((pra - de) / 4.0)
		Input.parse_input_event(e)
		await _quadros(1)

func _meio(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _toca(c: Control) -> void:
	await _dedo(_meio(c), true)
	await _dedo(_meio(c), false)

# O segundo toque, o de pra onde vai. Com a ficha em cima do lugar, o primeiro só a esconde.
func _leva_pra(c: Control) -> void:
	for f: FichaDoItem in Engine.get_main_loop().get_nodes_in_group("ficha"):
		if f.is_visible_in_tree() and f.get_global_rect().has_point(_meio(c)):
			await _toca(f)
	await _toca(c)

# Um toque que não conta como o segundo de dois.
func _toca_devagar(c: Control) -> void:
	await _quadros(40)
	await _toca(c)

func _poe(coisas: Dictionary) -> void:
	for i in inv.slots.size():
		inv.slots[i] = null
	for i: int in coisas:
		inv.slots[i] = {"id": coisas[i][0], "n": coisas[i][1]}
	Eventos.inventario_mudou.emit()

func _ve(i: int, id: StringName, n: int, onde: Inventario = null) -> bool:
	var s: Variant = (inv if onde == null else onde).slots[i]
	return s == null if n == 0 else s != null and s["id"] == id and s["n"] == n

func _construir(tipo: StringName, longe := 0) -> Estrutura:
	Jogo.construcao.colocar(tipo, CHAO + Vector3i(longe, 0, 0), 0)
	return Jogo.construcao.em(CHAO + Vector3i(longe, 0, 0))

# Tudo que existe: mochila, barra, corpo, mão, dentro do que foi construído e no chão.
func _soma(dentro: Array = []) -> Dictionary:
	var tudo := {}
	var conta := func(id: StringName, n: int) -> void: tudo[id] = tudo.get(id, 0) + n
	for s: Variant in inv.slots + [inv.preso]:
		if s != null:
			conta.call(s["id"], s["n"])
	for e: Estrutura in dentro:
		var tem: Dictionary = Jogo.fabrica.peca(e).conteudo()
		for id: StringName in tem:
			conta.call(id, tem[id])
	for d in Jogo.drops.lista():
		conta.call(d.id, d.n)
	for c: Caido in Jogo.caidos.lista:
		for s: Dictionary in c.tem:
			conta.call(s["id"], s["n"])
	return tudo

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("falhou o item ", lista.find(false), " de ", lista)
	return not lista.has(false)

func test_tocar_marca_na_hora_e_o_item_fica_no_lugar() -> bool:
	await _abrir()
	_poe({9: [&"pedra", 8]})
	p.mochila.abrir()
	await _quadros(3)
	var s := p.mochila.slots
	await _dedo(_meio(s[9]), true)
	var certo := [p.mochila.escolha.marcado == s[9], _ve(9, &"pedra", 8), inv.preso == null]  # sem soltar ainda
	await _dedo(_meio(s[9]), false)
	certo.append(p.mochila.escolha.marcado == s[9] and p.mochila.ficha.visible and p.mochila.ficha.item == &"pedra")
	await _toca_devagar(s[9])  # no mesmo: desmarca
	certo.append(p.mochila.escolha.marcado == null and not p.mochila.ficha.visible and _ve(9, &"pedra", 8))
	await _toca_devagar(s[9])
	await _toca(p.mochila._retrato)  # fora dos lugares: desmarca
	certo.append(p.mochila.escolha.marcado == null and _ve(9, &"pedra", 8))
	await _toca_devagar(s[12])  # lugar vazio: nada
	certo.append(p.mochila.escolha.marcado == null)
	_fechar()
	return _certo(certo)

func test_tocar_em_outro_move_troca_e_junta() -> bool:
	await _abrir()
	_poe({0: [&"espada_cobre", 1], 7: [&"machado1", 1], 9: [&"pedra", 60], 10: [&"pedra", 50]})
	var antes := _soma()
	p.mochila.abrir()
	await _quadros(3)
	var s := p.mochila.slots
	await _toca(s[0]); await _leva_pra(s[7])
	var certo := [_ve(0, &"machado1", 1), _ve(7, &"espada_cobre", 1), inv.preso == null, p.mochila.escolha.marcado == null]
	await _toca(s[7]); await _leva_pra(s[14])
	certo.append(_ve(7, &"", 0) and _ve(14, &"espada_cobre", 1))
	await _toca(s[9]); await _leva_pra(s[10])  # só cabem 49: o resto nem sai do lugar
	certo.append(_ve(10, &"pedra", 99) and _ve(9, &"pedra", 11) and inv.preso == null)
	certo.append(_soma() == antes)
	_fechar()
	return _certo(certo)

func test_segurar_divide_e_o_numero_sobe() -> bool:
	await _abrir()
	_poe({9: [&"pedra", 40], 10: [&"madeira", 5], 11: [&"machado1", 1]})
	var antes := _soma()
	p.mochila.abrir()
	await _quadros(3)
	var s := p.mochila.slots
	var e := p.mochila.escolha
	await _dedo(_meio(s[9]), true)
	var certo := [e.quantos == 0]
	await _quadros(40)
	var no_meio := e.quantos
	await _quadros(20)
	var depois := e.quantos
	await _dedo(_meio(s[9]), false)
	var parte := e.quantos
	certo.append(no_meio >= 1 and depois > no_meio and parte >= depois and parte < 40)
	certo.append(_ve(9, &"pedra", 40) and e.marcado == s[9])  # nada saiu ainda
	certo.append(not p.mochila.ficha.visible)  # dividindo, ela sai da frente
	await _leva_pra(s[10])  # em cima de outro item a parte não troca, e segue marcada
	certo.append(_ve(9, &"pedra", 40) and _ve(10, &"madeira", 5) and e.marcado == s[9] and e.quantos == parte)
	await _toca(s[13])
	certo.append(_ve(13, &"pedra", parte) and _ve(9, &"pedra", 40 - parte) and e.marcado == null)
	await _dedo(_meio(s[9]), true)  # segurou até o fim: é a pilha inteira
	await _quadros(260)
	await _dedo(_meio(s[9]), false)
	certo.append(e.marcado == s[9] and e.quantos == 0)
	await _toca(s[13])
	certo.append(_ve(13, &"pedra", 40) and _ve(9, &"", 0))
	await _dedo(_meio(s[11]), true)  # um só não se divide
	await _quadros(60)
	await _dedo(_meio(s[11]), false)
	certo.append(e.marcado == s[11] and e.quantos == 0)
	certo.append(_soma() == antes)
	_fechar()
	return _certo(certo)

func test_dois_toques_mandam_pro_outro_lado() -> bool:
	await _abrir()
	_poe({9: [&"armadura_ferro", 1], 10: [&"pedra", 7]})
	var bau := _construir(&"bau")
	var antes := _soma([bau])
	p.mochila.abrir()
	await _quadros(3)
	var s := p.mochila.slots
	await _toca(s[9]); await _toca(s[9])  # sem baú, veste
	var certo := [_ve(Inventario.ARMADURA, &"armadura_ferro", 1), _ve(9, &"", 0)]
	await _toca_devagar(s[10]); await _toca_devagar(s[10])  # devagar é marcar e desmarcar
	certo.append(_ve(10, &"pedra", 7) and p.mochila.escolha.marcado == null)
	p.mochila.fechar()
	Eventos.peca_aberta.emit(bau)
	await _quadros(3)
	var t := p.tela_maquina
	await _toca(t.mochila[10]); await _toca(t.mochila[10])
	var dentro: Inventario = Jogo.fabrica.peca(bau).slots
	certo.append(_ve(0, &"pedra", 7, dentro) and _ve(10, &"", 0))
	await _toca(t.dentro[0]); await _leva_pra(t.dentro[0])
	certo.append(_ve(0, &"", 0, dentro) and inv.contar(&"pedra") == 7)
	certo.append(_soma([bau]) == antes)
	_fechar()
	return _certo(certo)

func test_arrastar_vale_e_soltar_fora_nao_faz_nada() -> bool:
	await _abrir()
	_poe({9: [&"pedra", 8], 10: [&"madeira", 3]})
	var antes := _soma()
	p.mochila.abrir()
	await _quadros(3)
	var s := p.mochila.slots
	await _dedo(_meio(s[9]), true)
	await _anda(_meio(s[9]), _meio(s[10]))
	var certo := [_ve(9, &"pedra", 8), not p.mochila.ficha.visible]
	await _dedo(_meio(s[10]), false)
	certo.append(_ve(10, &"pedra", 8) and _ve(9, &"madeira", 3))
	await _dedo(_meio(s[10]), true)
	await _anda(_meio(s[10]), Vector2(4, 4))
	await _dedo(Vector2(4, 4), false)
	certo.append(_ve(10, &"pedra", 8) and p.mochila.escolha.marcado == null and Jogo.drops.lista().is_empty())
	await _dedo(_meio(s[10]), true)  # segura, e já sai arrastando a parte
	await _quadros(50)
	await _anda(_meio(s[10]), _meio(s[12]))
	await _dedo(_meio(s[12]), false)
	certo.append(inv.slots[12] != null and inv.slots[12]["n"] < 8 and inv.contar(&"pedra") == 8)
	certo.append(_soma() == antes and inv.preso == null)
	_fechar()
	return _certo(certo)

func test_jogar_fora_larga_o_marcado() -> bool:
	await _abrir()
	_poe({9: [&"pedra", 8]})
	var antes := _soma()
	p.mochila.abrir()
	await _quadros(3)
	var fora: Slot = p.mochila.find_children("*", "Slot", true, false).filter(func(s: Slot) -> bool: return s.lugar.has("chao"))[0]
	await _toca(fora)  # sem nada marcado, nada
	var certo := [_ve(9, &"pedra", 8)]
	await _toca(p.mochila.slots[9]); await _leva_pra(fora)
	certo.append(_ve(9, &"", 0) and _soma() == antes and Jogo.drops.lista().size() == 1)
	_fechar()
	return _certo(certo)

func test_na_fornalha_e_nas_maquinas() -> bool:
	await _abrir()
	_poe({9: [&"cobre", 8], 10: [&"madeira", 6], 11: [&"machado1", 1], 12: [&"machado2", 1], 13: [&"terra", 5]})
	var forno := _construir(&"fornalha")
	var quebrador := _construir(&"quebrador", 2)
	var filtro := _construir(&"filtro", -4)
	var antes := _soma([forno, quebrador])
	var m: Maquina = Jogo.fabrica.peca(forno)
	var t := p.tela_maquina
	Eventos.peca_aberta.emit(forno)
	await _quadros(3)
	await _toca(t.mochila[13]); await _leva_pra(t.painel.lugares[&"entra"][0])  # terra não entra, e não sai do lugar
	var certo := [m.entrada.is_empty() and _ve(13, &"terra", 5) and t.escolha.marcado == t.mochila[13]]
	await _toca_devagar(t.mochila[13])
	await _toca_devagar(t.mochila[9]); await _leva_pra(t.painel.lugares[&"entra"][0])
	certo.append(m.entrada == {&"cobre": 8} and _ve(9, &"", 0))
	await _toca(t.painel.lugares[&"entra"][0]); await _leva_pra(t.painel.lugares[&"sai"][0])  # no que sai não se põe
	certo.append(m.entrada == {&"cobre": 8} and m.saida.is_empty())
	await _toca_devagar(t.painel.lugares[&"entra"][0]);
	await _toca_devagar(t.painel.lugares[&"entra"][0]); await _leva_pra(t.mochila[14])
	certo.append(m.entrada.is_empty() and _ve(14, &"cobre", 8))
	t.fechar()
	await _quadros(20)
	Eventos.peca_aberta.emit(quebrador)
	await _quadros(3)
	await _toca(t.mochila[11]); await _leva_pra(t.dentro[0])
	certo.append(Jogo.fabrica.peca(quebrador).ferramenta == &"machado1" and _ve(11, &"", 0))
	await _toca(t.mochila[12]); await _leva_pra(t.dentro[0])  # a ferramenta de dentro troca com a de fora
	certo.append(Jogo.fabrica.peca(quebrador).ferramenta == &"machado2" and _ve(12, &"machado1", 1))
	t.fechar()
	await _quadros(20)
	Eventos.peca_aberta.emit(filtro)
	await _quadros(3)
	await _toca(t.mochila[10]); await _leva_pra(t.dentro[0])  # no filtro só se escolhe: nada sai da mochila
	certo.append(Jogo.fabrica.peca(filtro).escolhido == &"madeira" and _ve(10, &"madeira", 6))
	await _toca_devagar(t.dentro[0])
	certo.append(Jogo.fabrica.peca(filtro).escolhido == &"")
	certo.append(_soma([forno, quebrador]) == antes and inv.preso == null)
	_fechar()
	return _certo(certo)

# Fechar, trocar de aba, dedo cancelado pelo aparelho, segundo dedo, o item que sai do lugar e o baú que some no meio.
func test_gesto_interrompido_nao_perde_nada() -> bool:
	await _abrir()
	_poe({9: [&"pedra", 40], 10: [&"madeira", 6]})
	var bau := _construir(&"bau")
	var antes := _soma([bau])
	var certo := []
	var s := p.mochila.slots
	var e := p.mochila.escolha
	p.mochila.abrir()
	await _quadros(3)
	await _dedo(_meio(s[9]), true)
	await _quadros(40)  # no meio da barrinha
	p.mochila.fechar()
	await _quadros(2)
	await _dedo(_meio(s[9]), false)
	p.mochila.abrir()
	await _quadros(3)
	certo.append(e.marcado == null and _soma([bau]) == antes)
	await _dedo(_meio(s[9]), true)
	await _anda(_meio(s[9]), _meio(s[10]))
	await _dedo(_meio(s[10]), false, 0, true)  # o aparelho cancelou
	certo.append(_ve(9, &"pedra", 40) and _ve(10, &"madeira", 6))
	await _dedo(_meio(s[9]), true)
	await _dedo(_meio(s[10]), true, 1)  # o segundo dedo não conta
	await _dedo(_meio(s[10]), false, 1)
	await _dedo(_meio(s[9]), false)
	certo.append(_ve(9, &"pedra", 40) and _ve(10, &"madeira", 6))
	p.mochila.abas.current_tab = 1
	await _quadros(2)
	certo.append(e.marcado == null)
	p.mochila.abas.current_tab = 0
	await _quadros(20)
	await _toca(s[10])
	inv.remover(&"madeira", 6)  # a oficina gastou
	await _quadros(2)
	certo.append(e.marcado == null)
	inv.adicionar(&"madeira", 6)
	p.mochila.fechar()
	antes = _soma([bau])
	Eventos.peca_aberta.emit(bau)
	await _quadros(3)
	await _toca(p.tela_maquina.mochila[9])
	var ali := _meio(p.tela_maquina.dentro[3])
	Jogo.construcao.quebrar(CHAO)
	await _quadros(2)
	await _dedo(ali, true)
	await _dedo(ali, false)
	certo.append(_ve(9, &"pedra", 40) and inv.preso == null and p.tela_maquina.escolha.marcado == null)
	_fechar()
	return _certo(certo)

# Desmaiou no meio do gesto: metade fica no corpo caído, como sempre, e a outra metade continua sendo dele. A soma é a mesma na hora e depois de terminar o gesto.
func test_desmaiar_com_o_item_marcado() -> bool:
	var certo := []
	for onde: String in ["mochila", "baú"]:
		for gesto: String in ["marcado", "dividido", "segurando", "arrastando"]:
			await _abrir()
			_poe({6: [&"terra", 10], 7: [&"cobre", 8], 9: [&"pedra", 40], 10: [&"madeira", 6], 11: [&"machado1", 1]})
			var bau := _construir(&"bau")
			var antes := _soma([bau])
			if onde == "mochila":
				p.mochila.abrir()
			else:
				Eventos.peca_aberta.emit(bau)
			await _quadros(3)
			var s: Array[Slot] = p.mochila.slots if onde == "mochila" else p.tela_maquina.mochila
			var pra: Slot = s[14] if onde == "mochila" else p.tela_maquina.dentro[5]
			var e: EscolhaNoDedo = p.mochila.escolha if onde == "mochila" else p.tela_maquina.escolha
			await _dedo(_meio(s[9]), true)
			if gesto in ["dividido", "segurando"]:
				await _quadros(95)
			elif gesto == "arrastando":
				await _anda(_meio(s[9]), _meio(pra))
			if gesto in ["marcado", "dividido"]:
				await _dedo(_meio(s[9]), false)
			j.renascer()
			await _quadros(3)
			var na_hora := _soma([bau]) == antes and Jogo.caidos.lista.size() == 1 and inv.contar(&"pedra") == 20
			var no_corpo := {}
			for t: Dictionary in Jogo.caidos.lista[0].tem:
				no_corpo[t["id"]] = t["n"]
			na_hora = na_hora and no_corpo == {&"pedra": 20, &"madeira": 3, &"terra": 5, &"cobre": 4}  # o 7º e o 8º da barra também
			var cabe := e.marcado == null or e.quantos < e.marcado.quanto + int(gesto == "segurando")  # não promete mais do que sobrou
			if gesto in ["marcado", "dividido"]:
				await _leva_pra(pra)
			else:
				await _dedo(_meio(s[9]) if gesto == "segurando" else _meio(pra), false)
			await _toca(pra)
			var depois := _soma([bau]) == antes and inv.preso == null
			e.marcar(s[6])
			if onde == "mochila":
				p.mochila.fechar()
			else:
				p.tela_maquina.fechar()
			depois = depois and e.marcado == null and e.quantos == 0 and _soma([bau]) == antes  # fechou: nada fica marcado
			if not (na_hora and cabe and depois):
				print(onde, ", ", gesto, ": ", [na_hora, cabe, depois], antes, _soma([bau]))
			certo.append(na_hora and cabe and depois)
			_fechar()
	return _certo(certo)

# Mil gestos ao acaso, com dedo de verdade: a soma não muda e nenhuma pilha passa do limite.
func test_dedo_doido_nunca_some_nem_dobra() -> bool:
	await _abrir()
	_poe({0: [&"espada_cobre", 1], 1: [&"pedra", 99], 2: [&"pedra", 30], 6: [&"madeira", 50], 7: [&"madeira", 60], 8: [&"tocha", 9], 9: [&"casaco", 1], 10: [&"armadura_couro", 1], 11: [&"escudo_madeira", 1],
		12: [&"bota_de_mola", 1], 13: [&"remedio", 3], Inventario.CINTURA: [&"lampiao", 1]})
	var bau := _construir(&"bau")
	var serraria := _construir(&"serraria", 2)
	Jogo.fabrica.peca(bau).inserir(&"terra", 120)
	var antes := _soma([bau, serraria])
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 38
	var certo := []
	for tela: CanvasLayer in [p.mochila, p.tela_maquina, p.tela_maquina]:
		if tela == p.mochila:
			p.mochila.abrir()
		else:
			Eventos.peca_aberta.emit(bau if certo.size() == 1 else serraria)
		await _quadros(3)
		for vez in 130:
			var lugares := tela.find_children("*", "Slot", true, false).filter(func(s: Slot) -> bool: return s.is_visible_in_tree() and not s.lugar.has("chao"))
			var de: Vector2 = _meio(lugares[sorte.randi() % lugares.size()])
			var pra: Vector2 = _meio(lugares[sorte.randi() % lugares.size()]) if sorte.randf() < 0.8 else Vector2(6, 300)
			await _dedo(de, true)
			if sorte.randf() < 0.3:
				await _quadros(sorte.randi_range(15, 60))
			if sorte.randf() < 0.4:
				await _anda(de, pra)
				de = pra
			await _dedo(de, false, 0, sorte.randf() < 0.05)
			if _soma([bau, serraria]) != antes:
				print("no gesto ", vez, " de ", tela, ": ", antes, " virou ", _soma([bau, serraria]))
				_fechar()
				return false
		if tela == p.mochila:
			p.mochila.fechar()
		else:
			p.tela_maquina.fechar()
		await _quadros(2)
		certo.append(inv.preso == null)
	for i in inv.slots.size():
		certo.append(inv.slots[i] == null or inv.slots[i]["n"] > 0 and inv.slots[i]["n"] <= Inventario.limite(i, inv.slots[i]["id"]))
	_fechar()
	return _certo(certo)

func test_a_ficha_nunca_tapa_o_boneco_o_item_nem_o_dedo() -> bool:
	await _abrir()
	var certo := []
	var tela := Rect2(Vector2.ZERO, Engine.get_main_loop().root.get_visible_rect().size)
	p.mochila.abrir()
	await _quadros(3)
	var bau := _construir(&"bau")
	var casos := [[&"picareta4", 1], [&"pele", 5], [&"armadura_ferro", 1], [&"terra", 9], [&"bota_de_mola", 1]]
	for caso: Array in casos:
		for i in p.mochila.slots.size():
			if Inventario.limite(i, caso[0]) == 0:
				continue
			_poe({i: caso})
			await _quadros(1)
			p.mochila.escolha.marcar(p.mochila.slots[i])
			await _quadros(2)
			var f := p.mochila.ficha
			var r := f.get_global_rect()
			if r.size.x > p.mochila.slots[i].size.x * 2.3 or r.size.y > p.mochila.slots[i].size.x * 2.3:  # pequena: o próximo toque é num lugar do lado
				print(caso[0], ": ficha grande, ", r.size)
				certo.append(false)
			if not f.visible or not tela.encloses(r) or r.intersects(p.mochila.slots[i].get_global_rect()) or r.intersects(p.mochila._retrato.get_global_rect()) or r.has_point(_meio(p.mochila.slots[i]) + Vector2(0, 60)):
				print(caso[0], " no lugar ", i, ": ficha em ", r, ", item em ", p.mochila.slots[i].get_global_rect(), ", boneco em ", p.mochila._retrato.get_global_rect())
				certo.append(false)
			p.mochila.escolha.limpar()
	_poe({9: [&"pedra", 5]})
	await _quadros(1)
	await _toca(p.mochila.slots[9])
	await _toca(p.mochila.ficha)  # some, e a marca fica
	certo.append(not p.mochila.ficha.visible and p.mochila.escolha.marcado == p.mochila.slots[9])
	p.mochila.fechar()
	Eventos.peca_aberta.emit(bau)
	await _quadros(3)
	await _toca(p.tela_maquina.mochila[9])
	var g := p.tela_maquina.ficha
	certo.append(g.visible and g.item == &"pedra" and tela.encloses(g.get_global_rect()) and not g.get_global_rect().intersects(p.tela_maquina.mochila[9].get_global_rect()))
	_fechar()
	return _certo(certo)

func test_no_controle_a_duas_vezes_manda() -> bool:
	await _abrir(false)
	_poe({9: [&"pedra", 7], 10: [&"madeira", 4]})
	var bau := _construir(&"bau")
	var antes := _soma([bau])
	Eventos.peca_aberta.emit(bau)
	await _quadros(3)
	var t := p.tela_maquina
	var aperta := func(alvo: Control, vezes: int) -> void:
		Controle.por_cursor(alvo.get_viewport(), _meio(alvo))
		await _quadros(2)
		for k in vezes * 2:
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_A
			e.pressed = k % 2 == 0
			Input.parse_input_event(e)
			await _quadros(2)
	await aperta.call(t.mochila[9], 2)
	var dentro: Inventario = Jogo.fabrica.peca(bau).slots
	var certo := [_ve(0, &"pedra", 7, dentro) and _ve(9, &"", 0) and inv.preso == null]
	await aperta.call(t.dentro[0], 2)
	certo.append(dentro.contar(&"pedra") == 0 and inv.contar(&"pedra") == 7 and inv.preso == null)
	await aperta.call(t.mochila[10], 1)  # uma vez pega, como sempre
	certo.append(inv.preso == {"id": &"madeira", "n": 4})
	await aperta.call(t.dentro[5], 1)
	certo.append(_ve(5, &"madeira", 4, dentro) and _soma([bau]) == antes)
	_fechar()
	return _certo(certo)
