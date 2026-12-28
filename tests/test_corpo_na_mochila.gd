extends RefCounted
# A tela do corpo em volta do boneco (tarefa O26): tudo cabe, nada encosta, e cada lugar diz o que é.

const DEDO := [Vector2i(1600, 720), Vector2i(1560, 720), Vector2i(1480, 720), Vector2i(1400, 720), Vector2i(1350, 720), Vector2i(1280, 720), Vector2i(1280, 960)]  # recorte de câmera maior que 40 é o mesmo que tela mais estreita
const MINIMO := 64.0  # na tela dele são 80

var p: Principal
var j: Jogador

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _abrir(dedo: bool, tela: Vector2i) -> void:
	Engine.get_main_loop().root.size = tela
	Toque.usando = dedo
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	p.mochila.abrir()
	await _quadros(4)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Jogo.pausar(false)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("falhou o item ", lista.find(false), " de ", lista, " ", extra)
	return not lista.has(false)

func _caixa(c: Control) -> Rect2:
	return c.get_global_rect()

func test_tudo_cabe_e_nada_encosta() -> bool:
	var raiz: Window = Engine.get_main_loop().root
	var era := raiz.size
	var certo := []
	for caso: Array in [[false, Vector2i(1280, 720)]] + DEDO.map(func(t: Vector2i) -> Array: return [true, t]):
		await _abrir(caso[0], caso[1])
		var m := p.mochila
		var tela := raiz.get_visible_rect()
		var pecas := {"boneco": _caixa(m._retrato), "guardar": _caixa(m.guardar), "ajuda": _caixa(m._dica)}
		for i in m.slots.size():
			pecas["lugar %d" % i] = _caixa(m.slots[i])
			certo.append(m.slots[i].is_visible_in_tree() and m.slots[i].size.x >= MINIMO and is_equal_approx(m.slots[i].size.x, m.slots[i].size.y))
		certo.append(pecas["guardar"].position.y > _caixa(m.slots[0]).end.y and pecas["guardar"].position.x >= pecas["ajuda"].end.x)  # o Guardar nos baús mora embaixo da barra, à direita da ajuda (D287)
		if caso[0]:
			var fora: Slot = m.find_children("*", "Slot", true, false).filter(func(s: Slot) -> bool: return s.lugar.has("chao"))[0]
			pecas["jogar fora"] = _caixa(fora)
			certo.append(pecas["guardar"].position.x - _caixa(fora).end.x > 200.0)  # longe um do outro
			certo.append(_caixa(fora).position.y > _caixa(m.slots[Inventario.BARRA - 1]).end.y)  # embaixo da barra
			for i in range(Inventario.TAMANHO, m.slots.size()):  # e nunca do lado de um lugar do corpo
				certo.append(_caixa(fora).position.x > _caixa(m.slots[i]).end.x)
		for k in 3:
			pecas["medidor %d" % k] = _caixa(m._medidores[k])
		var nomes := pecas.keys()
		for a in nomes.size():
			if not tela.encloses(pecas[nomes[a]]):
				print(caso, ": ", nomes[a], " sai da tela: ", pecas[nomes[a]], " em ", tela)
				certo.append(false)
			for b in a:
				if pecas[nomes[a]].intersects(pecas[nomes[b]]):
					print(caso, ": ", nomes[a], " encosta em ", nomes[b], ": ", pecas[nomes[a]], pecas[nomes[b]])
					certo.append(false)
		var placa: Control = m.abas
		while not placa is PanelContainer:
			placa = placa.get_parent()
		if not tela.encloses(_caixa(placa)):
			print(caso, ": a placa sai da tela: ", _caixa(placa), " em ", tela)
			certo.append(false)
		certo.append(m.slots.size() == 39)
		_fechar()
	raiz.size = era
	return _certo(certo)

# De cima pra baixo do lado direito: capacete, colete, calça e bota. Do outro: 2ª mão, luva e anel. Em cima: pescoço, casaco e costas. Embaixo do boneco, o cinto.
func test_cada_lugar_na_altura_da_parte_do_corpo() -> bool:
	var raiz: Window = Engine.get_main_loop().root
	var era := raiz.size
	var certo := []
	for dedo: bool in [false, true]:
		await _abrir(dedo, Vector2i(1600, 720) if dedo else Vector2i(1280, 720))
		var s := p.mochila.slots
		var b := _caixa(p.mochila._retrato)
		for lado: Array in [[Inventario.CABECA, Inventario.ARMADURA, Inventario.CALCA, Inventario.BOTA], [Inventario.SEGUNDA, Inventario.LUVA, Inventario.ANEL]]:
			for k in lado.size():
				var r := _caixa(s[lado[k]])
				certo.append(r.position.x >= b.end.x if lado[0] == Inventario.CABECA else r.end.x <= b.position.x)
				certo.append(k == 0 or r.position.y >= _caixa(s[lado[k - 1]]).end.y)
				certo.append(lado[k] == Inventario.BOTA or r.position.y >= b.position.y and r.end.y <= b.end.y + 1.0)  # do lado dele, e não da fila do alto
		for fila: Array in [[Inventario.PESCOCO, Inventario.CASACO, Inventario.COSTAS], Inventario.CINTO]:
			for k in 3:
				var r := _caixa(s[fila[k]])
				certo.append(r.end.y <= b.position.y if fila[0] == Inventario.PESCOCO else r.position.y >= b.end.y)
				certo.append(k == 0 or r.position.x >= _caixa(s[fila[k - 1]]).end.x)
		_fechar()
	raiz.size = era
	return _certo(certo)

# Lugar vazio que hoje não recebe nada não pode parecer defeito: diz o que é, no mouse e no dedo.
func test_o_lugar_vazio_se_explica() -> bool:
	var raiz: Window = Engine.get_main_loop().root
	var era := raiz.size
	var certo := []
	for dedo: bool in [false, true]:
		await _abrir(dedo, Vector2i(1600, 720) if dedo else Vector2i(1280, 720))
		var m := p.mochila
		var ditos := {}
		for i in range(Inventario.TAMANHO, m.slots.size()):
			var s := m.slots[i]
			certo.append(s._icone.texture != null and s._icone.modulate.a < 0.5 and (s.tooltip_text != "" or dedo))
			for item: String in Dados.itens:  # não entrega o nome do que ele ainda não achou
				if Dados.item(StringName(item)).has("acessorio"):
					certo.append(not Dados.nome(StringName(item)).to_lower() in s.tooltip_text.to_lower())
			if dedo:
				var antes: String = m._dica.text
				for encosta: bool in [true, false]:
					var e := InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
					e.pressed = encosta
					e.position = s.size / 2.0
					m.escolha.dedo(s, e)
				ditos[m._dica.text] = true
				certo.append(m._dica.text != antes or ditos.size() > 1)
		certo.append(not dedo or ditos.size() >= 10)  # o cinto diz o mesmo nos três
		# cada peça acende só o lugar dela; o chapéu também vai na cabeça
		var vazio := m.slots[Inventario.CABECA]._icone.modulate.a
		j.inventario.slots[Inventario.ARMADURA] = {"id": &"colete_couro", "n": 1}
		Eventos.inventario_mudou.emit()
		for i: int in [Inventario.CABECA, Inventario.CALCA]:
			certo.append(m.slots[i].item == &"" and m.slots[i]._icone.modulate.a == vazio)
		certo.append(m._retrato._defesa.text == "Defesa 10%")
		j.inventario.slots[Inventario.CABECA] = {"id": &"capacete_couro", "n": 1}
		j.inventario.slots[Inventario.CALCA] = {"id": &"calca_couro", "n": 1}
		Eventos.inventario_mudou.emit()
		certo.append(m.slots[Inventario.CALCA].item == &"calca_couro" and m._retrato._defesa.text == "Defesa 20%\nConjunto de couro")
		j.inventario.slots[Inventario.CALCA] = null
		j.inventario.slots[Inventario.CABECA] = {"id": &"chapeu_de_pena", "n": 1}
		Eventos.inventario_mudou.emit()
		certo.append(m.slots[Inventario.CABECA].item == &"chapeu_de_pena" and m.slots[Inventario.CABECA]._icone.modulate.a == 1.0)
		j.inventario.slots[Inventario.ARMADURA] = null
		j.inventario.slots[Inventario.CABECA] = null
		Eventos.inventario_mudou.emit()
		certo.append(m.slots[Inventario.CABECA]._icone.modulate.a == vazio)
		_fechar()
	raiz.size = era
	return _certo(certo)

# Com o comando de verdade de cada jeito: os dez vão pro lugar deles, voltam, e trocam com o que estava. A soma nunca muda.
func test_veste_tira_e_troca_nos_quatro_jeitos() -> bool:
	var raiz: Window = Engine.get_main_loop().root
	var era := raiz.size
	var certo := []
	for jeito: String in ["mouse", "controle", "split", "touch"]:
		await _abrir(jeito in ["split", "touch"], Vector2i(1600, 720) if jeito in ["split", "touch"] else Vector2i(1280, 720))
		Opcoes.mudar("modo_toque", int(jeito == "touch"))
		Jogo.concluidos = Dados.objetivos_arr.map(func(n: Dictionary) -> String: return n["id"])
		var inv := j.inventario
		var ids := Dados.itens.keys().filter(func(id: String) -> bool: return Dados.item(StringName(id)).has("acessorio")).map(func(id: String) -> StringName: return StringName(id))
		for id: StringName in ids:
			for i in inv.slots.size():
				inv.slots[i] = null
			inv.slots[15] = {"id": id, "n": 1}
			inv.slots[16] = {"id": &"pedra", "n": 9}
			Eventos.inventario_mudou.emit()
			await _quadros(2)
			await _manda(jeito, p.mochila.slots[15])
			var onde: int = Inventario.lugar_de(id)
			certo.append(inv.no(onde) == id and inv.slots[15] == null and inv.preso == null)
			await _manda(jeito, p.mochila.slots[onde])
			certo.append(inv.contar(id) == 1 and inv.slots[onde] == null and inv.contar(&"pedra") == 9 and inv.preso == null)
			if certo.has(false):
				print(jeito, " ", id, ": ", inv.slots, inv.preso)
				_fechar()
				raiz.size = era
				return false
		for i in inv.slots.size():
			inv.slots[i] = null
		inv.slots[Inventario.LUVA] = {"id": &"luva_de_arqueiro", "n": 1}
		inv.slots[15] = {"id": &"garra_de_escalada", "n": 1}
		Eventos.inventario_mudou.emit()
		await _quadros(2)
		await _manda(jeito, p.mochila.slots[15])
		certo.append(inv.no(Inventario.LUVA) == &"garra_de_escalada" and inv.no(15) == &"luva_de_arqueiro")
		p.mochila.fechar()
		await _quadros(2)
		certo.append(inv.preso == null and inv.contar(&"luva_de_arqueiro") == 1 and j.boneco.enfeites.a_vista() == ([&"garra_de_escalada"] as Array[StringName]))
		_fechar()
		Controle.usando = false
		Opcoes.mudar("modo_toque", 0)
	raiz.size = era
	return _certo(certo)

# Mandar pro outro lado: Shift + clique, A duas vezes, ou dois toques.
func _manda(jeito: String, s: Slot) -> void:
	var raiz: Window = Engine.get_main_loop().root
	var onde: Vector2 = raiz.get_final_transform() * _caixa(s).get_center()
	if jeito == "controle":
		Controle.por_cursor(s.get_viewport(), _caixa(s).get_center())
		await _quadros(2)
	elif jeito == "mouse":
		var m := InputEventMouseMotion.new()
		m.position = onde
		Input.parse_input_event(m)
	for k in 2 if jeito == "mouse" else 4:
		var e: InputEvent
		match jeito:
			"mouse":
				e = InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.shift_pressed = true
				e.position = onde
			"controle":
				e = InputEventJoypadButton.new()
				e.button_index = JOY_BUTTON_A
			_:
				e = InputEventScreenTouch.new()
				e.position = onde
		e.pressed = k % 2 == 0
		Input.parse_input_event(e)
		await _quadros(2)
	await _quadros(26)  # o próximo não conta como o segundo de dois
