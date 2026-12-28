extends RefCounted
# O slot do casaco e o da segunda mão (tarefa D9). São do jogador: o baú não tem.

const C := Inventario.CASACO
const S := Inventario.SEGUNDA

func _ve(inv: Inventario, i: int, id: StringName, n: int) -> bool:
	return inv.slots[i] == null if n == 0 else inv.slots[i] != null and inv.slots[i]["id"] == id and inv.slots[i]["n"] == n

func _abrir_jogo() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	await _quadros(3)
	return p

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func test_so_o_do_jogador_tem_e_o_que_se_pega_nao_cai_la() -> bool:
	var inv := Inventario.do_jogador()
	var certo: bool = Inventario.new().slots.size() == 24 and Bau.new().slots.slots.size() == 24 and inv.slots.size() == 45
	certo = certo and inv.adicionar(&"tocha", 99 * 27) == 99 and _ve(inv, S, &"", 0) and not inv.cabe(&"tocha", 1)
	# o que está no corpo não é material: não conta, não some numa receita
	inv = Inventario.do_jogador()
	inv.slots[S] = {"id": &"tocha", "n": 5}
	return certo and inv.contar(&"tocha") == 0 and not inv.remover(&"tocha", 1) and _ve(inv, S, &"tocha", 5)

func test_cada_slot_so_aceita_o_que_e_dele() -> bool:
	var inv := Inventario.do_jogador()
	inv.preso = {"id": &"pedra", "n": 3}
	inv.clicar(C)
	inv.clicar(S)
	var certo: bool = _ve(inv, C, &"", 0) and _ve(inv, S, &"", 0) and inv.preso["n"] == 3
	inv.preso = {"id": &"casaco", "n": 2}
	inv.clicar(S)
	inv.clicar(C)
	certo = certo and _ve(inv, S, &"", 0) and _ve(inv, C, &"casaco", 1) and inv.preso["n"] == 1
	inv.clicar(C)  # já tem um vestido
	certo = certo and _ve(inv, C, &"casaco", 1) and inv.preso["n"] == 1
	inv.preso = {"id": &"pedra", "n": 3}
	inv.clicar(C)  # não troca casaco por pedra
	certo = certo and _ve(inv, C, &"casaco", 1) and inv.preso["id"] == &"pedra"
	inv.preso = {"id": &"tocha", "n": 7}
	inv.clicar(C)
	inv.clicar(S)
	certo = certo and _ve(inv, S, &"tocha", 7) and inv.preso == null
	inv.clicar(C)
	return certo and _ve(inv, C, &"", 0) and inv.preso == {"id": &"casaco", "n": 1}

func test_segunda_mao_aceita_luz_e_escudo_e_mais_nada() -> bool:
	var inv := Inventario.do_jogador()
	var entram := []
	for id: String in Dados.itens:
		inv.preso = {"id": StringName(id), "n": 1}
		inv.slots[S] = null
		inv.clicar(S)
		if inv.slots[S] != null:
			entram.append(id)
	entram.sort()
	inv.slots[S] = {"id": &"tocha", "n": 6}
	inv.preso = {"id": &"lampiao", "n": 2}
	inv.clicar(S)  # um troca com o outro
	return entram == ["escudo_do_cavaleiro", "escudo_ferro", "escudo_madeira", "lampiao", "lanterna_do_rei", "tocha"] and _ve(inv, S, &"lampiao", 2) and inv.preso == {"id": &"tocha", "n": 6}

func test_mover_e_shift_respeitam_os_slots() -> bool:
	var inv := Inventario.do_jogador()
	inv.slots[0] = {"id": &"pedra", "n": 4}
	inv.slots[1] = {"id": &"casaco", "n": 2}
	inv.slots[2] = {"id": &"tocha", "n": 6}
	inv.mover(0, C)
	inv.mover(0, S)
	var certo := _ve(inv, 0, &"pedra", 4) and _ve(inv, C, &"", 0) and _ve(inv, S, &"", 0)
	inv.mover(1, C)
	inv.mover(2, S)
	certo = certo and _ve(inv, 1, &"casaco", 1) and _ve(inv, C, &"casaco", 1) and _ve(inv, S, &"tocha", 6) and inv.slots[2] == null
	inv.mover(S, 0)  # a pedra não entra na segunda mão, então ninguém troca
	certo = certo and _ve(inv, 0, &"pedra", 4) and _ve(inv, S, &"tocha", 6)
	inv.trocar_de_fileira(C)
	inv.trocar_de_fileira(S)
	certo = certo and _ve(inv, C, &"", 0) and _ve(inv, S, &"", 0) and inv.contar(&"casaco") == 2 and inv.contar(&"tocha") == 6
	inv.trocar_de_fileira(1)  # Shift no casaco veste
	return certo and _ve(inv, C, &"casaco", 1) and inv.contar(&"casaco") == 1

func test_mochila_cheia_nao_perde_o_que_estava_vestido() -> bool:
	var inv := Inventario.do_jogador()
	for i in Inventario.TAMANHO:
		inv.slots[i] = {"id": &"terra", "n": 99}
	inv.slots[C] = {"id": &"casaco", "n": 1}
	inv.trocar_de_fileira(C)
	return _ve(inv, C, &"casaco", 1)

# Partida de antes dos slots: abre com o casaco vestido e não perde nada, nem o que estava no mouse.
func test_save_antigo_abre_vestido_e_inteiro() -> bool:
	var p := await _abrir_jogo()
	var j := p.jogador
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	d.erase("corpo")
	var lista := []
	lista.resize(24)
	lista[0] = ["machado2", 1]
	lista[7] = ["tocha", 12]
	lista[23] = ["casaco", 2]
	d["inventario"] = lista + [["pedra", 9]]
	j.carregar(d)
	var inv := j.inventario
	var certo := _ve(inv, C, &"casaco", 1) and _ve(inv, 25, &"casaco", 1) and _ve(inv, S, &"", 0)
	certo = certo and _ve(inv, 0, &"machado2", 1) and _ve(inv, 9, &"tocha", 12) and inv.contar(&"pedra") == 9 and j.boneco.agasalho.visible
	d["inventario"][23] = null
	j.carregar(d)
	certo = certo and _ve(inv, C, &"", 0) and not j.boneco.agasalho.visible
	p.free()
	return certo

func test_save_novo_guarda_o_que_esta_no_corpo() -> bool:
	var p := await _abrir_jogo()
	var j := p.jogador
	j.inventario.slots[C] = {"id": &"casaco", "n": 1}
	j.inventario.slots[S] = {"id": &"tocha", "n": 5}
	j.inventario.slots[3] = {"id": &"casaco", "n": 1}
	j.inventario.preso = {"id": &"pedra", "n": 2}
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	j.inventario.carregar([])
	j.carregar(d)
	var inv := j.inventario
	var certo := _ve(inv, C, &"casaco", 1) and _ve(inv, S, &"tocha", 5) and _ve(inv, 3, &"casaco", 1) and inv.contar(&"pedra") == 2
	# tirou o casaco de propósito: não volta vestido
	inv.slots[C] = null
	d = JSON.parse_string(JSON.stringify(j.salvar()))
	j.carregar(d)
	certo = certo and _ve(inv, C, &"", 0) and _ve(inv, 3, &"casaco", 1)
	p.free()
	return certo

func test_desmaiar_larga_metade_da_tocha_e_nunca_o_casaco() -> bool:
	var p := await _abrir_jogo()
	var j := p.jogador
	j.inventario.slots[C] = {"id": &"casaco", "n": 1}
	j.inventario.slots[S] = {"id": &"tocha", "n": 5}
	j.renascer()
	var certo := _ve(j.inventario, C, &"casaco", 1) and _ve(j.inventario, S, &"tocha", 3) and Jogo.caidos.lista[0].tem == [{"id": &"tocha", "n": 2}]
	p.free()
	return certo

# Só vestido esquenta; tocha na segunda mão segura o frio e ilumina com a ferramenta na outra.
func test_vestido_esquenta_e_tocha_na_segunda_mao_vale() -> bool:
	Jogo.semente = 777
	var p := await _abrir_jogo()
	var j := p.jogador
	var t := Terreno.da(777)
	var pico := 0
	for i in t.topo.size():
		if t.topo[i] > t.topo[pico]:
			pico = i
	var onde := Vector2i(pico % Mundo.TAM.x, pico / Mundo.TAM.x)
	j._pular_pra(Vector3(onde.x + 0.5, Jogo.mundo.altura(onde.x, onde.y), onde.y + 0.5))
	j.inventario.slots[0] = {"id": &"picareta2", "n": 1}
	j.selecionar(0)
	await _quadros(2)
	var certo := not j._tocha.visible
	var perdeu := {}
	for caso: String in ["nada", "guardado", "tocha", "vestido"]:
		j.inventario.slots[8] = {"id": &"casaco", "n": 1} if caso == "guardado" else null
		j.inventario.slots[S] = {"id": &"tocha", "n": 1} if caso == "tocha" else null
		j.inventario.slots[C] = {"id": &"casaco", "n": 1} if caso == "vestido" else null
		Eventos.inventario_mudou.emit()
		j.status.calor = 50.0
		await _quadros(30)
		perdeu[caso] = 50.0 - j.status.calor
		certo = certo and j._tocha.visible == (caso == "tocha") and j.boneco.agasalho.visible == (caso == "vestido")
		certo = certo and (j.boneco.na_esquerda.mesh != null) == (caso == "tocha") and j.boneco.ferramenta.mesh != null
	# um em cada mão: a luz é a do lampião
	for maos: Array in [[&"picareta2", &"lampiao"], [&"tocha", &"lampiao"], [&"lampiao", &"tocha"]]:
		j.inventario.slots[0] = {"id": maos[0], "n": 1}
		j.inventario.slots[S] = {"id": maos[1], "n": 1}
		Eventos.inventario_mudou.emit()
		await _quadros(2)
		certo = certo and j._tocha.visible and j._tocha._luz.omni_range == 15.0
	certo = certo and perdeu["nada"] > 0.0 and absf(perdeu["guardado"] - perdeu["nada"]) < 0.05
	certo = certo and absf(perdeu["tocha"] - perdeu["nada"] / 2.0) < 0.05 and perdeu["vestido"] < 0.0
	if not certo:
		print("calor perdido: ", perdeu)
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return certo

func test_na_mochila_da_pra_vestir_com_clique() -> bool:
	var p := await _abrir_jogo()
	p.jogador.inventario.adicionar(&"casaco", 1)
	p.jogador.inventario.adicionar(&"tocha", 4)
	p.mochila.abrir()
	p.mochila.slots[0].clicado.emit(false, false)
	p.mochila.slots[C].clicado.emit(false, false)
	p.mochila.slots[1].clicado.emit(false, false)
	p.mochila.slots[S].clicado.emit(false, false)
	var inv := p.jogador.inventario
	var certo := _ve(inv, C, &"casaco", 1) and _ve(inv, S, &"tocha", 4) and inv.preso == null and p.mochila.slots[C].is_visible_in_tree()
	p.free()
	return certo

# O lugar da armadura se acha na mochila, no mouse e no dedo, e o boneco diz quanto ela segura (tarefa L105).
func test_na_mochila_veste_a_armadura_e_diz_a_defesa() -> bool:
	var certo := []
	for dedo: bool in [false, true]:
		Toque.usando = dedo
		var p := await _abrir_jogo()
		p.jogador.inventario.adicionar(&"armadura_ferro", 1)
		p.mochila.abrir()
		await _quadros(2)
		certo.append(not p.mochila._retrato._defesa.visible)
		p.mochila.slots[0].clicado.emit(false, false)
		p.mochila.slots[Inventario.ARMADURA].clicado.emit(false, false)
		await _quadros(2)
		certo.append(_ve(p.jogador.inventario, Inventario.ARMADURA, &"armadura_ferro", 1) and p.mochila.slots.size() == 39)
		certo.append(p.mochila._retrato._defesa.visible and p.mochila._retrato._defesa.text == "Defesa 35%")
		for i in range(Inventario.TAMANHO, p.mochila.slots.size()):
			certo.append(p.mochila.slots[i].is_visible_in_tree())
		p.free()
		Toque.usando = false
		Jogo.pausar(false)
	if certo.has(false):
		print(certo)
	return not certo.has(false)
