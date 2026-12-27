extends RefCounted
# Os três lugares de acessório (tarefa O1): o que entra neles, save novo e antigo, desmaio, o desenho no boneco, e o ímã.

const LUGARES: Array[int] = [28, 29, 30]
const IMA := &"ima_de_cobre"

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	await _quadros(3)

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _por(i: int, id: StringName, n := 1) -> void:
	j.inventario.slots[i] = {"id": id, "n": n} if id != &"" else null
	Eventos.inventario_mudou.emit()

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func test_so_entra_acessorio_e_qualquer_um_em_qualquer_lugar() -> bool:
	var inv := Inventario.do_jogador()
	var certo := [Inventario.ACESSORIOS == LUGARES, inv.slots.size() == 31]
	for i in LUGARES:
		var entram := []
		for id: String in Dados.itens:
			inv.preso = {"id": StringName(id), "n": 1}
			inv.slots[i] = null
			inv.clicar(i)
			if inv.slots[i] != null:
				entram.append(id)
		certo.append(entram == Dados.itens.keys().filter(func(id: String) -> bool: return Dados.item(StringName(id)).has("acessorio")) and entram.has("ima_de_cobre"))
	certo.append(Inventario.pilha(IMA) == 1 and inv.contar(IMA) == 0)
	return _certo(certo)

func test_shift_veste_no_primeiro_livre_e_nao_veste_dois_iguais() -> bool:
	var inv := Inventario.do_jogador()
	inv.slots[8] = {"id": IMA, "n": 1}
	inv.slots[9] = {"id": IMA, "n": 1}
	inv.trocar_de_fileira(8)
	var certo := [inv.no(LUGARES[0]) == IMA, inv.slots[8] == null, inv.usa(IMA)]
	inv.trocar_de_fileira(9)  # o segundo vai pra barra, como qualquer item
	certo.append(inv.slots[LUGARES[1]] == null and inv.no(0) == IMA)
	inv.trocar_de_fileira(LUGARES[0])
	certo.append(not inv.usa(IMA) and inv.contar(IMA) == 2)  # na mochila não vale
	inv.slots[LUGARES[0]] = {"id": &"pedra", "n": 1}  # o primeiro ocupado: vai pro segundo
	inv.trocar_de_fileira(0)
	certo.append(inv.no(LUGARES[1]) == IMA)
	return _certo(certo)

func test_save_novo_e_antigo() -> bool:
	await _abrir()
	_por(LUGARES[2], IMA)
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	_por(LUGARES[2], &"")
	j.carregar(d)
	var certo := [j.inventario.slots[LUGARES[2]] == {"id": IMA, "n": 1}, j.inventario.slots[LUGARES[0]] == null]
	d["corpo"] = [["casaco", 1], null, ["lampiao", 1], ["armadura_ferro", 1]]  # de antes dos acessórios
	j.carregar(d)
	certo.append(LUGARES.all(func(i: int) -> bool: return j.inventario.slots[i] == null) and j.inventario.no(Inventario.ARMADURA) == &"armadura_ferro")
	certo.append(JSON.parse_string(JSON.stringify(j.salvar()))["corpo"] == JSON.parse_string('[["casaco",1],null,["lampiao",1],["armadura_ferro",1]]'))
	_fechar()
	return _certo(certo)

func test_desmaiar_nao_tira_e_o_corpo_caido_mostra() -> bool:
	await _abrir()
	_por(LUGARES[1], IMA)
	_por(3, &"madeira", 10)
	_por(4, IMA)
	j.renascer()
	var c: Caido = Jogo.caidos.lista[0]
	var certo := [j.inventario.no(LUGARES[1]) == IMA, j.inventario.no(4) == IMA, c.tem == [{"id": &"madeira", "n": 5}], _desenhos(c._boneco) == 1]
	Jogo.caidos.carregar(JSON.parse_string(JSON.stringify(Jogo.caidos.salvar())))
	certo.append(_desenhos(Jogo.caidos.lista[0]._boneco) == 1)
	_fechar()
	return _certo(certo)

func _desenhos(b: Boneco) -> int:
	return b.enfeites.a_vista().size()

func test_aparece_no_boneco_com_tudo_o_que_se_veste_por_cima() -> bool:
	await _abrir()
	var certo := [_desenhos(j.boneco) == 0]
	_por(LUGARES[0], IMA)
	_por(LUGARES[1], IMA)  # dois iguais: um só no corpo
	certo.append(_desenhos(j.boneco) == 1)
	for armadura: StringName in [&"", &"armadura_couro", &"armadura_ferro", &"armadura_ogro", &"armadura_escama"]:
		for casaco: StringName in [&"", &"casaco"]:
			_por(Inventario.ARMADURA, armadura)
			_por(Inventario.CASACO, casaco)
			await _quadros(2)
			certo.append(_desenhos(j.boneco) == 1)
	_por(LUGARES[0], &"")
	_por(LUGARES[1], &"")
	certo.append(_desenhos(j.boneco) == 0)
	_fechar()
	return _certo(certo)

# Um item a `longe` metros de quem está parado num chão liso: em quantos segundos chega na mochila; -1 = não veio em 2 s.
func _vem(longe: float, atraso := 0.0, muro := false) -> float:
	var chao := Vector3i(128, 50, 128)
	for x in range(-2, 14):
		for z in range(-2, 3):
			for y in range(0, 5):
				Jogo.mundo.definir_bloco(chao + Vector3i(x, y - 1, z), Mundo.Bloco.PEDRA if y == 0 else Mundo.Bloco.AR)
	if muro:
		for z in range(-2, 3):
			for y in 4:
				Jogo.mundo.definir_bloco(chao + Vector3i(3, y, z), Mundo.Bloco.PEDRA)
	j._pular_pra(Vector3(chao) + Vector3(0.5, 0, 0.5))
	var tinha := j.inventario.contar(&"graveto")
	var d := Jogo.drops.soltar(&"graveto", 1, Vector3(chao) + Vector3(0.5 + longe, 0.1, 0.5), atraso)
	var veio := -1.0
	for k in 120:
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			d._physics_process(1.0 / 60.0)
		if j.inventario.contar(&"graveto") > tinha:
			veio = k / 60.0
			break
	if is_instance_valid(d):
		d.free()
	return veio

func test_o_ima_puxa_de_longe_sem_atravessar_parede() -> bool:
	await _abrir()
	j.set_physics_process(false)
	var sem := [_vem(1.2), _vem(3.0), _vem(7.0)]
	_por(LUGARES[0], IMA)
	var com := [_vem(1.2), _vem(3.0), _vem(7.0), _vem(9.0)]
	var certo := [sem[0] >= 0.0, sem[1] < 0.0, sem[2] < 0.0, com[0] >= 0.0, com[1] >= 0.0, com[2] >= 0.0 and com[2] < 1.2, com[3] < 0.0]
	certo.append(_vem(6.0, 0.0, true) < 0.0)
	certo.append(_vem(6.0, 0.1) >= 0.0)  # recém-caído do bloco: só espera
	# largado de propósito não volta sozinho, nem depois dos 2 s
	_vem(1.0)
	var d := Jogo.drops.soltar(&"graveto", 1, j.corpo.position + Vector3(6, 0.1, 0), Interacao.ATRASO_LARGADO)
	for k in 300:
		d._physics_process(1.0 / 60.0)
	certo.append(is_instance_valid(d) and d.position.distance_to(j.corpo.position) > 5.0)
	d.free()
	# com a mochila cheia, fica onde está
	for i in Inventario.TAMANHO:
		_por(i, &"terra", 99)
	certo.append(_vem(4.0) < 0.0)
	_fechar()
	return _certo(certo, [sem, com])

func test_a_ficha_e_a_receita() -> bool:
	var certo := [Ficha.tipo(IMA) == "acessorio", Ficha.numeros(IMA).any(func(n: Dictionary) -> bool: return n["valor"] == Drop.RAIO_DO_IMA), Ficha.serve(IMA) != ""]
	var r: Array = Dados.receitas().filter(func(q: Dictionary) -> bool: return q["saida"] == "ima_de_cobre")
	certo.append(r.size() == 1 and r[0]["estacao"] == "workshop")
	# um basta: quem já tem, vestido ou guardado, não vê a receita
	var inv := Inventario.do_jogador()
	certo.append(not Craft.superada(r[0], inv))
	inv.slots[LUGARES[1]] = {"id": IMA, "n": 1}
	certo.append(Craft.superada(r[0], inv))
	return _certo(certo)

func test_na_mochila_os_tres_lugares_se_acham_no_mouse_e_no_dedo() -> bool:
	var certo := []
	for dedo: bool in [false, true]:
		Toque.usando = dedo
		await _abrir()
		j.inventario.adicionar(IMA, 1)
		p.mochila.abrir()
		await _quadros(3)
		p.mochila.slots[0].clicado.emit(false, false)
		p.mochila.slots[LUGARES[2]].clicado.emit(false, false)
		await _quadros(2)
		certo.append(j.inventario.no(LUGARES[2]) == IMA and _desenhos(p.mochila._retrato._boneco) == 1)
		var tela := p.mochila.get_viewport().get_visible_rect()
		var caixas: Array = LUGARES.map(func(i: int) -> Rect2: return p.mochila.slots[i].get_global_rect())
		for k in 3:
			certo.append(p.mochila.slots[LUGARES[k]].is_visible_in_tree() and tela.encloses(caixas[k]))
			for i in LUGARES[0]:
				certo.append(not caixas[k].intersects(p.mochila.slots[i].get_global_rect()))
		_fechar()
		Toque.usando = false
	return _certo(certo)
