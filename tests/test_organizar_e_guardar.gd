extends RefCounted
# Organizar o baú e guardar nos baús de perto (tarefa Q12). A soma nunca muda.

const P := Vector3i(128, 50, 127)

var p: Principal
var j: Jogador
var inv: Inventario
var _tela: Vector2i

func _abrir(dedo := false) -> void:
	_tela = Engine.get_main_loop().root.size
	Engine.get_main_loop().root.size = Vector2i(1600, 720) if dedo else Vector2i(1280, 720)
	Toque.usando = dedo
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(2)
	j = p.jogador
	inv = j.inventario
	Jogo.fauna.set_physics_process(false)
	Jogo.concluidos = Dados.objetivos_arr.map(func(n: Dictionary) -> String: return n["id"])
	for x in range(-3, 14):
		for z in range(-3, 4):
			for y in range(-1, 4):
				Jogo.mundo.definir_bloco(P + Vector3i(x, y, z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(128.5, 50, 128.5))

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Controle.usando = false
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _bau(longe: int) -> Estrutura:
	Jogo.construcao.colocar(&"bau", P + Vector3i(longe, 0, 0), 0)
	return Jogo.construcao.em(P + Vector3i(longe, 0, 0))

func _dentro(e: Estrutura) -> Inventario:
	return (Jogo.fabrica.peca(e) as Bau).slots

func _poe(onde: Inventario, coisas: Dictionary) -> void:
	for i: int in coisas:
		onde.slots[i] = {"id": coisas[i][0], "n": coisas[i][1]}

func _soma(quais: Array) -> Dictionary:
	var tudo := {}
	for i: Inventario in quais:
		for s: Variant in i.slots + [i.preso]:
			if s != null:
				tudo[s["id"]] = tudo.get(s["id"], 0) + s["n"]
	return tudo

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("falhou o item ", lista.find(false), " de ", lista)
	return not lista.has(false)

func test_organizar_junta_ordena_e_nao_perde() -> bool:
	var i := Inventario.new()
	_poe(i, {0: [&"trofeu_ogro", 1], 2: [&"pedra", 60], 3: [&"ferro", 5], 5: [&"machado1", 1], 9: [&"pedra", 70], 11: [&"madeira", 3], 14: [&"espada_ferro", 1], 15: [&"machado1", 1], 20: [&"cobre", 8], 23: [&"assada", 4]})
	var antes := _soma([i])
	i.organizar()
	var ids := i.slots.filter(func(s: Variant) -> bool: return s != null).map(func(s: Dictionary) -> Array: return [String(s["id"]), s["n"]])
	var certo := [_soma([i]) == antes, i.slots.size() == 24, ids == [["espada_ferro", 1], ["machado1", 1], ["machado1", 1], ["assada", 4], ["madeira", 3], ["pedra", 99], ["pedra", 31], ["cobre", 8], ["ferro", 5], ["trofeu_ogro", 1]]]
	if certo.has(false):
		print(ids)
	var uma := i.slots.duplicate(true)
	i.organizar()
	certo.append(i.slots == uma)  # de novo, nada anda
	return _certo(certo)

func test_organizar_ao_acaso_a_soma_e_a_mesma() -> bool:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 12
	var ids := Dados.itens.keys()
	for vez in 300:
		var i := Inventario.do_jogador() if vez % 2 == 0 else Inventario.new()
		for k in i.cabem:
			if sorte.randf() < 0.9:
				var id := StringName(ids[sorte.randi() % (8 if vez % 3 == 0 else ids.size())])
				i.slots[k] = {"id": id, "n": sorte.randi_range(1, Inventario.pilha(id))}
		if vez % 5 == 0:
			i.slots[3] = {"id": &"terra", "n": 5000}  # estragado: na dúvida não mexe
		var antes := _soma([i])
		i.organizar()
		if _soma([i]) != antes:
			print("na vez ", vez, " a soma mudou")
			return false
	return true

func test_guardar_so_leva_o_que_o_bau_ja_tem() -> bool:
	await _abrir()
	var perto := _dentro(_bau(1))
	var outro := _dentro(_bau(4))
	var longe := _dentro(_bau(12))
	_poe(perto, {0: [&"pedra", 90], 1: [&"madeira", 1]})
	for k in range(2, 24):
		perto.slots[k] = {"id": &"tijolo_pedra", "n": 99}
	_poe(outro, {5: [&"pedra", 1]})
	_poe(longe, {0: [&"ferro", 1]})
	for k in inv.slots.size():
		inv.slots[k] = null
	_poe(inv, {0: [&"pedra", 20], 7: [&"madeira", 9], 8: [&"pedra", 50], 9: [&"madeira", 12], 10: [&"ferro", 6], 11: [&"cobre", 3], Inventario.SEGUNDA: [&"tocha", 5]})
	inv.preso = {"id": &"pedra", "n": 2}
	var antes := _soma([inv, perto, outro, longe])
	var disse := j.interacao.guardar_perto()
	var certo := [_soma([inv, perto, outro, longe]) == antes, inv.slots[0] == {"id": &"pedra", "n": 20}, inv.slots[7] == {"id": &"madeira", "n": 9}, inv.preso == {"id": &"pedra", "n": 2},
		inv.slots[8] == null and perto.contar(&"pedra") == 99 and outro.contar(&"pedra") == 42, inv.slots[9] == null and perto.contar(&"madeira") == 13,
		inv.contar(&"ferro") == 6 and inv.contar(&"cobre") == 3, longe.contar(&"ferro") == 1, disse == "Guardou 50 pedra, 12 madeira em 2 baús"]
	certo.append(j.interacao.guardar_perto().begins_with("Nada pra guardar"))
	if certo.has(false):
		print(disse, inv.slots)
	_fechar()
	return _certo(certo)

func test_bau_do_mundo_fechado_nao_recebe() -> bool:
	await _abrir()
	for k in inv.slots.size():
		inv.slots[k] = null
	_poe(inv, {9: [&"pedra", 5]})
	var certo := [j.interacao.guardar_perto().begins_with("Nenhum baú")]
	var ruina: Vector3i = Terreno.da(Jogo.semente).ruinas.baus[0]["pos"]
	var e := Jogo.construcao.em(ruina)
	_dentro(e).adicionar(&"pedra", 1)
	j._pular_pra(Vector3(ruina) + Vector3(0.5, 1.0, 1.5))
	certo.append(j.interacao.guardar_perto().begins_with("Nenhum baú") and inv.contar(&"pedra") == 5)
	j.interacao.abrir_bau(e)
	certo.append(j.interacao.guardar_perto().begins_with("Guardou 5 pedra") and inv.contar(&"pedra") == 0)
	_fechar()
	return _certo(certo)

func _tecla(codigo: Key) -> void:
	for apertada: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = codigo
		e.keycode = codigo
		e.pressed = apertada
		Input.parse_input_event(e)
		await _quadros(2)

# O botão, a tecla e o botão do controle, cada um na sua tela.
func test_pelo_botao_pela_tecla_e_pelo_controle() -> bool:
	var certo := []
	for jeito: String in ["mouse", "tecla", "controle", "dedo"]:
		await _abrir(jeito == "dedo")
		var e := _bau(1)
		var bau := _dentro(e)
		_poe(bau, {7: [&"pedra", 3], 3: [&"machado1", 1]})
		for k in inv.slots.size():
			inv.slots[k] = null
		_poe(inv, {9: [&"pedra", 5]})
		p.mochila.abrir()
		await _quadros(3)
		await _aperta(jeito, p.mochila.guardar)
		certo.append(bau.contar(&"pedra") == 8 and inv.contar(&"pedra") == 0 and p.mochila._dica.text == "Guardou 5 pedra no baú")
		p.mochila.fechar()
		Eventos.peca_aberta.emit(e)
		await _quadros(3)
		await _aperta(jeito, p.tela_maquina.organizar)
		certo.append(bau.slots[0] == {"id": &"machado1", "n": 1} and bau.slots[1] == {"id": &"pedra", "n": 8} and bau.slots[7] == null)
		_fechar()
	return _certo(certo)

func _aperta(jeito: String, botao: Button) -> void:
	var onde: Vector2 = Engine.get_main_loop().root.get_final_transform() * botao.get_global_rect().get_center()
	if jeito == "tecla":
		await _tecla(KEY_R)
		return
	for apertado: bool in [true, false]:
		var e: InputEvent
		if jeito == "controle":
			e = InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_RIGHT_SHOULDER
		elif jeito == "dedo":
			e = InputEventScreenTouch.new()
			e.position = onde
		else:
			e = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = onde
			e.global_position = onde
		e.pressed = apertado
		Input.parse_input_event(e)
		await _quadros(2)
