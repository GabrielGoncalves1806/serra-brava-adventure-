extends RefCounted
# O kit elétrico (tarefa L33): se fabrica, se põe na fornalha que já está no chão, e é pra sempre.

const Y := 45
const ONDE := Vector3i(64, Y, 62)

var p: Principal

func _abrir() -> Estrutura:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	Jogo.fauna.set_physics_process(false)
	for x in range(56, 74):
		for z in range(56, 72):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
	p.jogador._pular_pra(Vector3(64.5, Y, 64.5))
	Jogo.construcao.colocar(&"fornalha", ONDE, 2)
	return Jogo.construcao.em(ONDE)

func _fechar() -> void:
	Jogo.pausar(false)
	p.free()

func _diz(certo: bool, o_que: Variant) -> bool:
	if not certo:
		print(o_que)
	return certo

func test_se_fabrica_na_oficina() -> bool:
	var r: Dictionary = Dados.receitas().filter(func(x: Dictionary) -> bool: return x["id"] == "kit_eletrico")[0]
	var inv := Inventario.new()
	for id: String in r["custo"]:
		inv.adicionar(StringName(id), int(r["custo"][id]))
	return r["estacao"] == "workshop" and Craft.visiveis(["obj_07"], &"").has("kit_eletrico") and not Craft.visiveis(["obj_06"], &"").has("kit_eletrico") \
		and Craft.fabricar(r, inv, [&"workshop"]) and inv.contar(&"kit_eletrico") == 1 and not r["custo"].has("fornalha")

func test_kit_na_mao_e_e() -> bool:
	var e: Estrutura = await _abrir()
	var j := p.jogador
	var m: Maquina = Jogo.fabrica.peca(e)
	m.inserir(&"cobre", 8)
	m.inserir(&"madeira", 3)
	m.inserir(&"carvao", 2)
	m.saida = {&"lingote_cobre": 5}
	var certo := e.texto_acao() == "Abrir fornalha"
	j.inventario.slots[0] = {"id": &"kit_eletrico", "n": 2}
	j.selecionar(0)
	certo = certo and e.texto_acao().contains("kit elétrico")
	e.interagir(j)
	# o que ia queimar volta pra mochila; o resto fica onde estava
	certo = _diz(certo and e == Jogo.construcao.em(ONDE) and e.tipo == "fornalha_eletrica" and e.giro == 2 and Jogo.fabrica.peca(e) == m \
		and j.inventario.contar(&"kit_eletrico") == 1 and j.inventario.contar(&"madeira") == 3 and j.inventario.contar(&"carvao") == 2 \
		and m.conteudo() == {&"cobre": 8, &"lingote_cobre": 5} and not p.tela_maquina.visible, [e.tipo, m.salvar(), j.inventario.slots])
	# uma vez só: com outro kit na mão, abre a tela
	certo = certo and e.texto_acao() == "Abrir fornalha elétrica"
	e.interagir(j)
	certo = _diz(certo and p.tela_maquina.visible and j.inventario.contar(&"kit_eletrico") == 1 and j.interacao.melhorar(e) != "", "segunda vez")
	p.tela_maquina.fechar()
	# agora aceita fio e trabalha com ele
	Jogo.construcao.colocar(&"gerador", Vector3i(68, Y, 60), 0)
	var g := Jogo.construcao.em(Vector3i(68, Y, 60))
	Jogo.fabrica.peca(g).inserir(&"madeira", 1)
	certo = certo and Jogo.fabrica.energia.pode_ligar(g, e) == ""
	Jogo.fabrica.ligar(g, e)
	for i in 100:
		Jogo.fabrica.passo(0.05)
	certo = _diz(certo and m.saida[&"lingote_cobre"] >= 7, m.salvar())
	_fechar()
	return certo

func test_pelo_botao_da_tela() -> bool:
	var e: Estrutura = await _abrir()
	var j := p.jogador
	Jogo.concluidos = []
	e.interagir(j)
	var certo := not p.tela_maquina.virar.visible  # antes de existir eletricidade, nem fala nisso
	p.tela_maquina.fechar()
	Jogo.concluidos = ["obj_07"]
	e.interagir(j)
	certo = certo and p.tela_maquina.virar.visible
	p.tela_maquina.virar.pressed.emit()
	certo = _diz(certo and e.tipo == "fornalha", "virou sem kit")
	j.inventario.adicionar(&"kit_eletrico", 1)
	p.tela_maquina.virar.pressed.emit()
	certo = _diz(certo and e.tipo == "fornalha_eletrica" and p.tela_maquina.visible and not p.tela_maquina.virar.visible \
		and p.tela_maquina.painel.lugares[&"fogo"].is_empty() and j.inventario.contar(&"kit_eletrico") == 0, [e.tipo, j.inventario.slots])
	p.tela_maquina.fechar()
	Jogo.concluidos = []
	_fechar()
	return certo

func test_fica_no_save_e_de_longe_nao_vale() -> bool:
	var e: Estrutura = await _abrir()
	var j := p.jogador
	j.inventario.adicionar(&"kit_eletrico", 1)
	j._pular_pra(Vector3(72.5, Y, 70.5))
	var certo := j.interacao.melhorar(e) != "" and e.tipo == "fornalha" and j.inventario.contar(&"kit_eletrico") == 1
	j._pular_pra(Vector3(64.5, Y, 64.5))
	certo = certo and j.interacao.melhorar(e) == ""
	Jogo.fabrica.peca(e).inserir(&"ferro", 3)
	var obras: Dictionary = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(Jogo.fabrica.salvar()))
	Jogo.construcao.carregar(obras)
	Jogo.fabrica.carregar(dentro)
	e = Jogo.construcao.em(ONDE)
	certo = _diz(certo and e.tipo == "fornalha_eletrica" and Jogo.fabrica.peca(e).tipo == "fornalha_eletrica" and Jogo.fabrica.peca(e).conteudo() == {&"ferro": 3}, obras)
	_fechar()
	return certo

# Mochila cheia: a madeira que volta cai no chão, na frente dela.
func test_mochila_cheia_nao_perde_a_lenha() -> bool:
	var e: Estrutura = await _abrir()
	var j := p.jogador
	Jogo.fabrica.peca(e).inserir(&"carvao", 4)
	for i in Inventario.TAMANHO:
		j.inventario.slots[i] = {"id": &"terra", "n": 99}
	j.inventario.slots[3] = {"id": &"kit_eletrico", "n": 2}
	var antes := Jogo.drops.lista().size()
	var certo := j.interacao.melhorar(e) == ""
	var caiu := Jogo.drops.lista().slice(antes)
	certo = _diz(certo and caiu.size() == 1 and caiu[0].id == &"carvao" and caiu[0].n == 4, caiu)
	_fechar()
	return certo
