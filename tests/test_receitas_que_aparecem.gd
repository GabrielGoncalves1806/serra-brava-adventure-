extends RefCounted
# Objetivo não trava receita: ela aparece quando a pessoa já teve tudo de que a coisa é feita (tarefa L79).

const PRONTAS := ["fundacao", "piso", "piso_escada", "parede", "parede_porta", "parede_janela", "telhado"]

var d: Descobertas
var pr: Progressao
var avisos: Array = []

func _novo() -> void:
	Jogo.concluidos = []
	Jogo.inventario = Inventario.do_jogador()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(Mundo.new())
	Jogo.fabrica = Fabrica.new()
	Jogo.fabrica.montar(Jogo.construcao)
	pr = Progressao.new()
	Engine.get_main_loop().root.add_child(pr)
	Jogo.progressao = pr
	d = Descobertas.new()
	Engine.get_main_loop().root.add_child(d)
	avisos = []
	Eventos.aviso.connect(_ouvir)

func _ouvir(texto: String) -> void:
	avisos.append(texto)

func _limpar() -> void:
	Eventos.aviso.disconnect(_ouvir)
	d.free()
	pr.free()
	Jogo.fabrica.free()
	var m := Jogo.construcao.mundo()
	Jogo.construcao.free()
	m.free()
	Jogo.progressao = null
	Jogo.construcao = null
	Jogo.fabrica = null
	Jogo.concluidos = []
	Jogo.receitas = {}

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _pega(id: StringName, n := 1) -> void:
	Jogo.inventario.adicionar(id, n)

func _sabe() -> Array:
	var ids := Craft.visiveis(Jogo.receitas, &"")
	ids.sort()
	return ids

func test_nenhuma_receita_pede_objetivo() -> bool:
	return Dados.receitas().all(func(r: Dictionary) -> bool: return not r.has("requer_objetivo") and (r["estacao"] == "" or Descobertas.MESAS.has(r["estacao"])))

func test_a_lista_cresce_com_o_que_ele_pega() -> bool:
	_novo()
	var certo := [_sabe().is_empty()]
	_pega(&"graveto")
	_pega(&"cipo")
	certo.append(_sabe() == ["tocha", "vara_pesca"])
	_pega(&"pedra")
	certo.append(_sabe() == ["enxada", "flecha", "fornalha", "lanca", "machado1", "picareta1", "tocha", "vara_pesca"])
	_pega(&"madeira")
	var com_madeira := _sabe()
	certo.append(com_madeira.has("fogueira") and com_madeira.has("mesa_pedreiro") and com_madeira.has("picareta2") and com_madeira.has("arco") and com_madeira.has("escada_corda") and com_madeira.size() <= 18)
	certo.append(not com_madeira.has("parede") and not com_madeira.has("machado3") and not com_madeira.has("casaco"))
	_pega(&"mesa_pedreiro")
	certo.append(_sabe().has("bloco_tabua") and _sabe().has("telha") and _sabe().has("porta") and not _sabe().has("escada_tabua"))  # o corte aparece com o bloco na mão
	Jogo.inventario.remover(&"madeira", 1)  # gastou tudo: o que se aprendeu não se esquece
	Jogo.inventario.remover(&"pedra", 1)
	certo.append(_sabe().has("fogueira") and _sabe().has("machado1"))
	_pega(&"lingote_cobre")
	certo.append(_sabe().has("machado3") and _sabe().has("oficina") and not _sabe().has("tabua"))
	Eventos.estacao_aberta.emit(&"workshop")  # a oficina que já estava lá
	certo.append(_sabe().has("tabua"))
	_limpar()
	return _certo(certo, com_madeira)

func test_avisa_curto_uma_vez_e_depois_do_mais_tres() -> bool:
	_novo()
	_pega(&"graveto")
	_pega(&"cipo")
	_pega(&"pedra")
	Eventos.aviso.emit("+1 Pedra")
	await Engine.get_main_loop().process_frame
	var certo := [avisos.size() == 2 and avisos[0] == "+1 Pedra" and avisos[-1].begins_with("Receitas novas: ") and avisos[-1].ends_with(" e mais 6")]
	_pega(&"pedra", 5)
	await Engine.get_main_loop().process_frame
	certo.append(avisos.size() == 2)
	certo.append(Descobertas.frase(["fogueira"]) == "Receita nova: Fogueira")
	certo.append(Descobertas.frase(["fogueira", "barco"]) == "Receitas novas: Fogueira e Barco")
	certo.append(Descobertas.frase(["tocha_carvao", "tocha_carvao_pedra"]) == "Receita nova: Tocha")  # duas receitas da mesma coisa
	_limpar()
	return _certo(certo, avisos)

func test_vai_e_volta_no_save_sem_avisar_de_novo() -> bool:
	_novo()
	for id: StringName in [&"graveto", &"cipo", &"pedra", &"madeira", &"cobre"]:
		_pega(id)
	await Engine.get_main_loop().process_frame
	var antes := _sabe()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(d.salvar()))
	Jogo.inventario = Inventario.do_jogador()
	avisos.clear()
	d.carregar(salvo)
	await Engine.get_main_loop().process_frame
	var certo := [_sabe() == antes, avisos.is_empty(), d.visto(&"cobre")]
	_pega(&"fornalha")  # o cobre visto antes de salvar conta
	certo.append(_sabe().has("lingote_cobre"))
	_limpar()
	return _certo(certo)

# A partida dele: o que o jogo antigo mostrava, com a conta antiga, continua à vista em qualquer ponto da fila, até com a mochila vazia.
func test_partida_antiga_nao_perde_receita() -> bool:
	_novo()
	var antiga: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/jornada_antiga.json"))
	var certo := [antiga["sempre"].size() == 29, antiga["objetivos"].size() == 11]
	var todas := {}
	for id: String in antiga["sempre"]:
		todas[id] = true
	for o: Dictionary in antiga["objetivos"]:
		for id: String in o["libera"]:
			todas[id] = true
	for id: String in PRONTAS:  # saíram da lista de todo mundo (W7)
		certo.append(todas.erase(id))
	certo.append(todas.size() == 56 and todas.keys().all(func(id: String) -> bool: return Dados.receitas().any(func(r: Dictionary) -> bool: return r["id"] == id)))
	for ate in 12:
		var feitos := []
		var via: Array = antiga["sempre"].duplicate()
		for o: Dictionary in antiga["objetivos"].slice(0, ate):
			feitos.append_array(o["condicoes"].map(func(c: String) -> String: return c.get_slice("|", 0)))
			via.append_array(o["libera"])
		pr.carregar({"feitos": feitos})
		d.carregar({})
		var sabe := _sabe()
		var sumiu := via.filter(func(id: String) -> bool: return not sabe.has(id) and id not in PRONTAS)
		certo.append(sumiu.is_empty())
		if not sumiu.is_empty():
			print("   até o objetivo ", ate, " sumiu ", sumiu)
	# quem jogou fora de ordem: só o segundo da metalurgia
	pr.carregar({"feitos": ["extraiu:cobre", "fabricou:lingote_cobre", "fabricou:picareta3"]})
	d.carregar({})
	certo.append(_sabe().has("oficina") and _sabe().has("lingote_ferro") and not _sabe().has("gerador"))
	certo.append(avisos.is_empty())
	_limpar()
	return _certo(certo)

# O que está no baú, na máquina, no chão da casa ou já foi gasto numa coisa pronta também foi visto.
func test_partida_antiga_lembra_do_que_ele_ja_teve() -> bool:
	_novo()
	var m := Jogo.construcao.mundo()
	for x: int in [60, 62, 64]:
		m.definir_bloco(Vector3i(x, 0, 60), Mundo.Bloco.TERRA)
	Jogo.construcao.carregar({"lista": [["bau", 60, 1, 60, 0], ["oficina", 62, 1, 60, 0]]})
	Jogo.fabrica.peca(Jogo.construcao.em(Vector3i(60, 1, 60))).inserir(&"cristal", 2)
	pr.carregar({"feitos": ["fabricou:espada_bronze", "extraiu:ferro"]})
	Jogo.inventario.adicionar(&"flor_brejo", 1)
	d.carregar({})
	var certo := ["cristal", "oficina", "pele", "bronze", "ferro", "flor_brejo"].map(func(id: String) -> bool: return d.visto(StringName(id)))
	_limpar()
	return _certo(certo)

# Receita que nasceu depois não prova nada do que ele teve: quem fez tocha e remédio naquela época não viu gosma (tarefa L121).
func test_partida_antiga_nao_conta_receita_que_veio_depois() -> bool:
	_novo()
	pr.carregar({"feitos": ["fabricou:tocha", "fabricou:remedio", "fabricou:espada_bronze"]})
	d.carregar({})
	var certo := [not d.visto(&"gosma"), not _sabe().has("remedio_gosma"), not _sabe().has("tocha_gosma")]
	certo.append_array(["graveto", "cipo", "carvao", "carvao_pedra", "flor_brejo", "bronze", "pele"].map(func(id: String) -> bool: return d.visto(StringName(id))))
	Dados.receitas_arr.append({"id": "tocha_de_teste", "saida": "tocha", "qtd": 1, "custo": {"cristal": 1}, "estacao": "", "exige": null, "desc": ""})
	d.carregar({})
	certo.append(not d.visto(&"cristal") and not Jogo.receitas.has("tocha_de_teste"))  # nem com material que já existia
	Dados.receitas_arr.pop_back()
	d.carregar({})
	_pega(&"gosma")
	certo.append(_sabe().has("remedio_gosma") and _sabe().has("tocha_gosma"))  # achou uma de verdade: aí sim
	_limpar()
	return _certo(certo)

# Fabricando com a tela aberta, a receita nova entra no fim: nada troca de lugar embaixo do dedo.
func test_receita_nova_entra_no_fim_da_lista_aberta() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var inv := p.jogador.inventario
	for par: Array in [[&"graveto", 9], [&"cipo", 9], [&"pedra", 20], [&"madeira", 20]]:
		inv.adicionar(par[0], par[1])
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1
	var antes := p.mochila.cartoes.map(func(c: CartaoReceita) -> String: return c.receita["id"])
	var faltam: String = p.mochila.oficina.faltam.text
	for c in p.mochila.cartoes:
		if c.receita["id"] == "mesa_pedreiro":
			c.botao.pressed.emit()
	var depois := p.mochila.cartoes.map(func(c: CartaoReceita) -> String: return c.receita["id"])
	var certo := [antes.size() > 10, depois.slice(0, antes.size()) == antes, depois.has("telha"), not antes.has("telha"),
		faltam.contains(str(Dados.receitas().size() - Jogo.receitas.size() + depois.size() - antes.size())), p.mochila.oficina.faltam.text != faltam]
	p.free()
	Jogo.pausar(false)
	return _certo(certo, [antes, depois, faltam])

# Pela tela, e não pelo pedido: toda receita que ele conhece tem o cartão dela na Oficina, e o do barco faz um barco (tarefa L158).
func test_a_oficina_nao_esconde_receita_conhecida() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	Jogo.receitas = Descobertas.todas()
	p.jogador.inventario.adicionar(&"madeira", 10)
	p.jogador.inventario.adicionar(&"cipo", 4)
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1
	var na_tela := p.mochila.cartoes.map(func(c: CartaoReceita) -> String: return c.receita["id"])
	var escondidas := Descobertas.todas().keys().filter(func(id: String) -> bool: return not na_tela.has(id))
	for c in p.mochila.cartoes.duplicate():
		if c.receita["id"] == "barco" and c.visible:
			c.botao.pressed.emit()
	var certo := [escondidas.is_empty(), p.jogador.inventario.contar(&"barco") == 1]
	p.free()
	Jogo.pausar(false)
	return _certo(certo, escondidas)
