extends RefCounted
# Regras da jornada (tarefa P1).

var pr: Progressao

func _nova() -> void:
	Jogo.concluidos = []
	pr = Progressao.new()
	Engine.get_main_loop().root.add_child(pr)

func _limpar() -> void:
	pr.free()
	Jogo.concluidos = []

func test_todo_passo_tem_condicao() -> bool:
	return Dados.objetivos().all(func(o: Dictionary) -> bool: return o["condicoes"].size() == o["passos"].size() and o["passos"].size() > 0)

func test_conta_pelos_acontecimentos_e_libera_receita() -> bool:
	_nova()
	var certo: bool = Jogo.concluidos.is_empty() and pr.atual()["id"] == "obj_00"
	Eventos.item_fabricado.emit(&"machado1")
	certo = certo and pr.passo_feito("obj_00", 0) and not pr.passo_feito("obj_00", 1)
	Eventos.item_fabricado.emit(&"picareta1")
	certo = certo and Jogo.concluidos == ["obj_00"] and pr.atual()["id"] == "obj_01"
	# fora de ordem também vale: plantou antes de ter fogueira
	Eventos.item_fabricado.emit(&"enxada")
	Eventos.construido.emit(&"canteiro", Vector3i.ZERO)
	certo = certo and not Craft.visiveis(Jogo.concluidos, &"").has("fornalha")
	Eventos.plantou.emit("milho")
	certo = certo and Jogo.concluidos.has("obj_02") and pr.atual()["id"] == "obj_01"
	certo = certo and Craft.visiveis(Jogo.concluidos, &"").has("fornalha") and Progressao.libera("obj_02").has("picareta2")
	_limpar()
	return certo

func test_alternativa_e_em_breve() -> bool:
	_nova()
	for c: String in ["extraiu:cobre", "fabricou:lingote_cobre", "fabricou:picareta3"]:
		pr.marcar(c)
	var certo: bool = Jogo.concluidos == ["obj_04"]  # machado ou picareta, tanto faz
	for o: Dictionary in Dados.objetivos():
		if not o.get("em_breve", false):
			for c: String in o["condicoes"]:
				pr.marcar(c.get_slice("|", 0))
	certo = certo and pr.atual().is_empty() and Jogo.concluidos.size() == Dados.objetivos().size()
	_limpar()
	return certo

func test_avisa_uma_vez_e_carregar_nao_avisa() -> bool:
	_nova()
	var avisos := []
	var ouvir := func(id: String) -> void: avisos.append(id)
	Eventos.objetivo_concluido.connect(ouvir)
	for i in 3:
		Eventos.item_fabricado.emit(&"machado1")
		Eventos.item_fabricado.emit(&"picareta1")
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(pr.salvar()))
	pr.carregar({"feitos": []})
	var certo: bool = Jogo.concluidos.is_empty()
	pr.carregar(salvo)
	certo = certo and avisos == ["obj_00"] and Jogo.concluidos == ["obj_00"]
	Eventos.objetivo_concluido.disconnect(ouvir)
	_limpar()
	return certo

# Save de antes do M6 não tem progressão: ninguém pode perder o que já usava.
func test_save_antigo_deduz_pelo_que_tem() -> bool:
	_nova()
	var m := Mundo.new()
	m.definir_bloco(Vector3i(60, 0, 60), Mundo.Bloco.TERRA)
	m.definir_bloco(Vector3i(62, 0, 60), Mundo.Bloco.TERRA)
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.inventario = Inventario.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	pr.carregar({})
	var certo: bool = Jogo.concluidos.is_empty() and pr.atual()["id"] == "obj_00"
	Jogo.inventario.adicionar(&"picareta3", 1)  # pra ter esta, já passou pelo obj_03
	Jogo.inventario.adicionar(&"estanho", 4)
	Jogo.construcao.carregar({"lista": [["fogueira", 60, 1, 60, 0], ["oficina", 62, 1, 60, 0]]})
	pr.carregar({})
	for id: String in ["obj_00", "obj_01", "obj_02", "obj_03", "obj_04"]:
		if not Jogo.concluidos.has(id):
			print("save antigo perdeu ", id, ": ", Jogo.concluidos)
			certo = false
	certo = certo and pr.passo_feito("obj_05", 0) and pr.passo_feito("obj_05", 2) and not pr.passo_feito("obj_05", 1) and pr.atual()["id"] == "obj_05"
	Jogo.construcao.free()
	m.free()
	_limpar()
	return certo
