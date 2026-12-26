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

func test_conta_pelos_acontecimentos() -> bool:
	_nova()
	var certo: bool = Jogo.concluidos.is_empty() and pr.atual()["id"] == "obj_00"
	Eventos.item_fabricado.emit(&"machado1")
	certo = certo and pr.passo_feito("obj_00", 0) and not pr.passo_feito("obj_00", 1)
	Eventos.item_fabricado.emit(&"picareta1")
	certo = certo and Jogo.concluidos == ["obj_00"] and pr.atual()["id"] == "obj_01"
	# fora de ordem também vale: plantou antes de ter fogueira
	Eventos.item_fabricado.emit(&"enxada")
	Eventos.construido.emit(&"canteiro", Vector3i.ZERO)
	certo = certo and not Jogo.concluidos.has("obj_02")
	Eventos.plantou.emit("milho")
	certo = certo and Jogo.concluidos.has("obj_02") and pr.atual()["id"] == "obj_01"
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
