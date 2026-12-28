extends RefCounted
# Os troféus (tarefa X5): de quem vêm, onde se penduram, e o que o Diário mostra.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const DAS_DUNGEONS := {"mina": "trofeu_rei_da_mina", "arvore_oca": "trofeu_aranha_rainha", "gelada": "trofeu_dragao"}
const P := Vector3i(128, 45, 128)
var t := Dungeon.new()
var _avisos := []
var p: Principal
var j: Jogador

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)
	for x in range(-3, 4):
		for z in range(-3, 4):
			for y in range(-1, 5):
				Jogo.mundo.definir_bloco(P + Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == -1 or z == -3 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(P) + Vector3(0.5, 0, 2.5))

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)

func test_cada_um_e_item_construcao_e_desenho_e_e_leve() -> bool:
	var ruins := []
	for id: String in Trofeus.todos():
		var item := Dados.item(StringName(id))
		var m := Trofeus.malha(StringName(id))
		var caixa := m.get_aabb()
		var faces := 0
		for s in m.get_surface_count():
			faces += m.surface_get_array_index_len(s) / 3
		var dela: Dictionary = Estrutura.ESTRUTURAS.get(id, {})
		if not item.has("place") or not item.get("serve", "").contains("parede") or not Saque.COR.has(item.get("raridade", "")) or Dados.icone(StringName(id)) == null:
			ruins.append(id + ": item")
		if not dela.has("so_parede") or dela["solta"] != {id: 1}:
			ruins.append(id + ": construção")
		if faces > 2200 or m.get_surface_count() > 3 or maxf(caixa.size.x, caixa.size.y) > 1.4 or caixa.end.z > 1.3 or caixa.position.z < -0.6:
			ruins.append("%s: %d faces, %s" % [id, faces, caixa])
	for id: String in Trofeus.TROFEUS:
		if not Animal.ESPECIES.has(Trofeus.TROFEUS[id]["de"]):
			ruins.append(id + ": de quem?")
	return _certo([ruins.is_empty()], ruins)

func test_quem_da_e_quando() -> bool:
	var certo := [Trofeus.sai("lobo", true, true, 0.99) == &"trofeu_lobo", Trofeus.sai("lobo", false, false, 0.0) == &"",
		Trofeus.sai("ogro", false, false, 0.99) == &"trofeu_ogro", Trofeus.sai("ogro", false, true, 0.99) == &"", Trofeus.sai("ogro", false, true, 0.1) == &"trofeu_ogro",
		Trofeus.sai("bicho_sem_trofeu", true, false, 0.0) == &""]
	for e: String in ["rei_da_mina", "aranha_rainha", "dragao", "slime_rei"]:
		certo.append(Trofeus.sai(e, false, false, 0.99) != &"")
	return _certo(certo)

func test_o_bicho_dourado_solta_e_o_diario_anota() -> bool:
	await _abrir()
	var a := Jogo.fauna.criar("lobo", Vector3(P) + Vector3(0.5, 0, 0.5))
	a.dourar()
	a.apanhar(999.0, Vector3.ZERO)
	var caiu := Jogo.drops.get_children().filter(func(d: Node) -> bool: return d is Drop and d.id == &"trofeu_lobo")
	var certo := [caiu.size() == 1, Trofeus.ganhou("trofeu_lobo"), not Trofeus.ganhou("trofeu_cervo")]
	var c := CadernoDeTrofeus.new()
	c.atualizar()
	var textos := c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	certo.append_array([textos.has("Lobo de ouro"), not textos.has("Cervo de ouro"), textos.any(func(t: String) -> bool: return t.contains("1 de %d" % Trofeus.todos().size()))])
	c.free()
	_fechar()
	return _certo(certo, textos)

func test_o_chefe_deixa_o_dele_ao_cair() -> bool:
	await _abrir()
	var certo := []
	for e: String in ["ogro", "slime_rei"]:
		var a := Jogo.fauna.criar(e, Vector3(P) + Vector3(0.5, 0, 0.5))
		a.apanhar(99999.0, Vector3.ZERO)
		certo.append(Jogo.drops.get_children().any(func(d: Node) -> bool: return d is Drop and d.id == StringName("trofeu_" + e)) and Trofeus.ganhou("trofeu_" + e))
	_fechar()
	return _certo(certo)

func _entrar(qual: String, salvo := {}, jornada := {}) -> void:
	Jogo.progressao = Progressao.new()
	Engine.get_main_loop().root.add_child(Jogo.progressao)
	Jogo.progressao.carregar(jornada)
	_avisos = []
	Eventos.aviso.connect(_ouvir)
	var d := t.montar(5, 0, salvo, qual)
	d.estado.abertas[d.planta.portas_de(Planta.CHEFE)[0]] = true

func _sair() -> void:
	Eventos.aviso.disconnect(_ouvir)
	t.limpar()
	Jogo.progressao.free()
	Jogo.progressao = null

func _ouvir(texto: String) -> void:
	_avisos.append(texto)

# Os troféus que estão no chão.
func _no_chao() -> Array:
	return Jogo.drops.lista().filter(func(d: Drop) -> bool: return Trofeus.tem(d.id) and not d.is_queued_for_deletion())

func _derrubar() -> void:
	t.ir(t.dentro(Planta.CHEFE))
	var a: Animal = t.d.vivas.salas[Planta.CHEFE].bichos[0]
	a.ponto.aberto = true
	a.apanhar(99999.0, t.j.corpo.position)
	t.olhar()

# O chefe que mora na dungeon, vencido no salão dele (tarefa O22): lá a espécie se chama chefe_<dungeon>.
func test_o_chefe_da_dungeon_deixa_o_dele_no_salao() -> bool:
	var certo := []
	for qual: String in DAS_DUNGEONS:
		_entrar(qual)
		_derrubar()
		var caiu := _no_chao()
		certo.append_array([t.d.estado.vitorias == 1, caiu.size() == 1 and caiu[0].id == StringName(DAS_DUNGEONS[qual]) and t.d.sala_em(caiu[0].position) == Planta.CHEFE,
			Trofeus.ganhou(DAS_DUNGEONS[qual]), _avisos.any(func(a: String) -> bool: return a.begins_with("Pra pendurar na parede"))])
		for k in 5:
			t.olhar()
		certo.append(_no_chao().size() == 1)
		_sair()
	return _certo(certo)

# Quem venceu antes de o chefe dar troféu acha o dele no meio do salão, uma vez só, mesmo salvando e abrindo de novo.
func test_quem_ja_venceu_acha_o_dele_uma_vez_so() -> bool:
	var certo := []
	for qual: String in DAS_DUNGEONS:
		_entrar(qual)
		_derrubar()
		var velho := t.salvo()
		_sair()
		_entrar(qual, velho)   # a jornada não sabe de troféu nenhum, e o do chão não veio
		t.olhar()
		certo.append(_no_chao().is_empty())   # da entrada, nada
		t.ir(t.dentro(Planta.CHEFE))
		for k in 5:
			t.olhar()
		var achou := _no_chao()
		certo.append_array([achou.size() == 1 and achou[0].id == StringName(DAS_DUNGEONS[qual]) and t.d.sala_em(achou[0].position) == Planta.CHEFE and not t.mundo.cheio(achou[0].position),
			_avisos.any(func(a: String) -> bool: return a.begins_with("Pra pendurar na parede")), t.d.estado.vitorias == 1])
		var novo := t.salvo()
		var jornada: Dictionary = JSON.parse_string(JSON.stringify(Jogo.progressao.salvar()))
		_sair()
		_entrar(qual, novo, jornada)
		t.ir(t.dentro(Planta.CHEFE))
		certo.append(_no_chao().is_empty())
		_sair()
	return _certo(certo)

# Abrindo a partida, o save se lê aos poucos: enquanto a tela de carregar está na frente, a jornada pode não ter chegado.
func test_com_a_partida_pela_metade_nao_da_outro() -> bool:
	_entrar("mina")
	_derrubar()
	var velho := t.salvo()
	_sair()
	_entrar("mina", velho)
	Carregando.atual = Carregando.new()
	t.ir(t.dentro(Planta.CHEFE))
	var certo := [_no_chao().is_empty()]
	Carregando.atual.free()
	Carregando.atual = null
	t.olhar()
	certo.append(_no_chao().size() == 1)
	_sair()
	return _certo(certo)

# Com o chefe chamado de volta no salão, ninguém ganha um antes da briga; e o Guarda das dungeons de prova, que é um ogro com outro nome, não dá o do Ogro da serra.
func test_nem_antes_da_revanche_nem_do_guarda() -> bool:
	_entrar("mina")
	_derrubar()
	var velho := t.salvo()
	_sair()
	_entrar("mina", velho)
	t.d.estado.chamado = true
	t.d.estado.feitas.erase(Planta.CHEFE)
	t.ir(t.dentro(Planta.CHEFE))
	var certo := [t.d.vivas.salas[Planta.CHEFE].bichos.size() == 1, _no_chao().is_empty()]
	_derrubar()
	t.olhar()
	certo.append_array([t.d.estado.vitorias == 2, _no_chao().size() == 1])
	_sair()
	_entrar("prova")
	_derrubar()
	t.olhar()
	certo.append_array([t.d.estado.vitorias == 1, _no_chao().is_empty()])
	_sair()
	return _certo(certo)

func test_pendura_na_parede_olhando_pra_fora_e_so_nela() -> bool:
	await _abrir()
	var c := Jogo.construcao
	var certo := [c.pode_colocar(&"trofeu_ogro", P, 0) == "Pendure numa parede", c.pode_colocar(&"trofeu_ogro", P, 6) == "Precisa de uma parede"]
	var na_parede := P + Vector3i(0, 1, -2)
	for face: Vector3i in [Vector3i.BACK]:
		var onde := c.encaixe(&"trofeu_ogro", na_parede, 0, j.corpo.position, face)
		certo.append(onde == {"p": na_parede, "dir": 6} and c.pode_colocar(&"trofeu_ogro", onde["p"], onde["dir"]) == "")
	# pelo gesto de verdade: gasta um, conta pra quest
	j.inventario.slots[0] = {"id": &"trofeu_ogro", "n": 1}
	j.selecionar(0)
	j.acoes.colocar({"bloco": na_parede + Vector3i.FORWARD, "normal": Vector3i.BACK, "objeto": null}, j)
	var e := c.em(na_parede)
	certo.append_array([e != null and e.tipo == "trofeu_ogro", j.inventario.contar(&"trofeu_ogro") == 0, Jogo.progressao.feito("pendurou")])
	# nas quatro paredes ele fica de costas pra ela
	for d in 4:
		var t := Estrutura.pose(&"trofeu_ogro", 4 + d)
		certo.append((t.basis * Vector3.BACK).is_equal_approx(-Vector3(Construcao.LADOS[d])) and (t.origin * Vector3(1, 0, 1)).is_equal_approx(Vector3(Construcao.LADOS[d]) * 0.5) and t.basis.y == Vector3.UP)
	# vai no save, e volta pra mão
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	c.carregar(salvo)
	e = c.em(na_parede)
	certo.append(e != null and e.tipo == "trofeu_ogro" and e.giro == 6 and e.texto_acao().begins_with("Pegar"))
	e.interagir(j)
	certo.append_array([c.em(na_parede) == null, j.inventario.contar(&"trofeu_ogro") == 1])
	# a parede caiu: ele cai junto
	j.acoes.colocar({"bloco": na_parede + Vector3i.FORWARD, "normal": Vector3i.BACK, "objeto": null}, j)
	Jogo.mundo.definir_bloco(na_parede + Vector3i.FORWARD, Mundo.Bloco.AR)
	certo.append(c.em(na_parede) == null)
	_fechar()
	return _certo(certo)

func test_a_dica_com_um_na_mao_ate_pendurar() -> bool:
	await _abrir()
	var d: Dicas = p.find_children("*", "Dicas", true, false)[0]
	for passo: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + passo[0])
	var certo := [d._qual() != d._nas_palavras_de(Dicas.TROFEU)]
	j.inventario.slots[0] = {"id": &"peixe_lua", "n": 1}
	j.selecionar(0)
	certo.append(d._qual() == d._nas_palavras_de(Dicas.TROFEU))
	Jogo.progressao.marcar("pendurou")
	certo.append(d._qual() != d._nas_palavras_de(Dicas.TROFEU))
	_fechar()
	return _certo(certo)

func test_a_quest_fica_na_casa() -> bool:
	var n := Caminhos.no("trofeu")
	return n["ramo"] == "casa" and n["condicoes"] == ["pendurou"]
