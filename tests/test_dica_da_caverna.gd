extends RefCounted
# Minério só existe em caverna (tarefa L20): a jornada e a dica têm que dizer isso.

var p: Principal
var d: Dicas

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	for i in 3:
		await Engine.get_main_loop().process_frame
	Jogo.fauna.set_physics_process(false)
	Jogo.tempo = 60.0
	d = p.barra.find_children("*", "Dicas", true, false)[0]
	for passo: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + passo[0])

func _fechar() -> void:
	p.free()
	Jogo.concluidos = []
	Jogo.tempo = 0.0

func test_os_nos_de_minerio_falam_da_caverna() -> bool:
	var certo := true
	for o: Dictionary in Dados.objetivos():
		var tira: bool = o["condicoes"].any(func(c: String) -> bool: return c in ["extraiu:cobre", "extraiu:estanho", "extraiu:ferro"])
		if tira and not (o["desc"] + o["como"]).contains("caverna"):
			print(o["id"], ": ", o["desc"])
			certo = false
	return certo

func test_dica_aparece_com_a_picareta_de_pedra_e_some_na_caverna() -> bool:
	await _abrir()
	var certo := [d._qual() == ""]
	Jogo.progressao.marcar("fabricou:picareta2")
	certo.append(d._qual().contains("caverna") and d._qual().contains("tocha"))
	p.jogador._pular_pra(Terreno.da(Jogo.semente).cavernas.salas[0][0]["pos"])
	certo.append(d._qual() == "")
	p.jogador._pular_pra(Jogo.mundo.comeco())
	certo.append(d._qual() == "")  # aprendeu, não volta
	_fechar()
	if certo.has(false):
		print(certo)
	return not certo.has(false)

func test_quem_ja_tirou_minerio_nao_ve() -> bool:
	await _abrir()
	Jogo.progressao.marcar("fabricou:picareta2")
	Jogo.progressao.marcar("extraiu:cobre")
	var certo := d._qual() == ""
	_fechar()
	return certo

func test_a_fumaca_da_serra_nao_aparece_embaixo_da_terra() -> bool:
	await _abrir()
	Jogo.covil.set_physics_process(false)
	Jogo.covil.lugar = Vector3(60.5, 50, 60.5)
	p.jogador.inventario.slots[0] = {"id": &"espada_cobre", "n": 1}
	p.jogador.selecionar(0)
	var certo := [d._qual().contains("fumaça")]
	p.jogador._pular_pra(Terreno.da(Jogo.semente).cavernas.salas[0][0]["pos"])
	certo.append(d._qual() == "")
	_fechar()
	if certo.has(false):
		print(certo)
	return not certo.has(false)
