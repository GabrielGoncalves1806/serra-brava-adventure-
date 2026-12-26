extends RefCounted
# As dicas servem pra quem joga no dedo, e a da fumaça só na ilha do ogro (tarefa L67).

func test_descricao_nao_fala_em_clique() -> bool:
	var ruins := Dados.receitas().filter(func(r: Dictionary) -> bool: return String(r["desc"]).to_lower().contains("clique")).map(func(r: Dictionary) -> String: return r["id"])
	if not ruins.is_empty():
		print("   ", ruins)
	return ruins.is_empty()

func test_a_fumaca_e_so_na_ilha_dele() -> bool:
	Jogo.semente = 777
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.covil.set_physics_process(false)
	Jogo.covil.lugar = Vector3(200.5, 50, 128.5)
	var j := p.jogador
	j.inventario.slots[0] = {"id": &"espada_cobre", "n": 1}
	j.selecionar(0)
	var d: Dicas = p.barra.find_children("*", "Dicas", true, false)[0]
	j.corpo.position = Vector3(128.5, 60, 128.5)
	var certo := [d._falta_ver_o_ogro()]
	j.corpo.position = Vector3(330.5, 60, 128.5)
	certo.append(not d._falta_ver_o_ogro())
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)
