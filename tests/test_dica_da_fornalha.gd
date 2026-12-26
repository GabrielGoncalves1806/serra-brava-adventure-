extends RefCounted
# A jornada e a dica ensinam a fornalha de agora (tarefa L36): minério num lugar, fogo no outro, e fio só na elétrica.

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

func _objetivo(id: String) -> Dictionary:
	return Dados.objetivos().filter(func(o: Dictionary) -> bool: return o["id"] == id)[0]

func test_a_jornada_fala_do_fogo_e_do_kit() -> bool:
	var cobre: String = _objetivo("obj_04")["desc"]
	var eletrica: Dictionary = _objetivo("obj_10")
	return cobre.contains("madeira") and cobre.contains("carvão") and (eletrica["desc"] + eletrica["passos"][2]).contains("kit elétrico") \
		and eletrica["condicoes"] == ["fabricou:motor", "construiu:gerador", "fundiu_sozinha"]  # quem já fez não volta atrás

func test_dica_com_minerio_e_fornalha_ate_o_primeiro_lingote() -> bool:
	await _abrir()
	var certo := [d._qual() == ""]
	Jogo.progressao.marcar("extraiu:cobre")
	p.jogador.inventario.adicionar(&"cobre", 4)
	certo.append(d._qual() == "")  # ainda não tem fornalha
	Jogo.progressao.marcar("construiu:fornalha")
	certo.append(d._qual().contains("Fundir") and d._qual().contains("Fogo"))
	Jogo.progressao.marcar("fabricou:lingote_cobre")
	certo.append(d._qual() == "")
	_fechar()
	if certo.has(false):
		print(certo)
	return not certo.has(false)

func test_a_mochila_diz_o_que_queima() -> bool:
	await _abrir()
	var certo := []
	for id: StringName in [&"madeira", &"carvao", &"carvao_pedra"]:
		p.mochila._descrever(id)
		certo.append(p.mochila._dica.text.contains("fornalha") and p.mochila._dica.text.contains("gerador"))
	p.mochila._descrever(&"pedra")
	certo.append(not p.mochila._dica.text.contains("gerador"))
	_fechar()
	if certo.has(false):
		print(certo)
	return not certo.has(false)
