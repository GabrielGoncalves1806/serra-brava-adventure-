extends RefCounted
# Fechada a partida, nenhum nó fica solto na memória (tarefa O24). No PC e no celular, que montam telas diferentes.

func test_fechar_a_partida_nao_deixa_no_solto() -> bool:
	var arvore := Engine.get_main_loop() as SceneTree
	var era := Toque.usando
	var soltos := []
	for dedo: bool in [false, true]:
		Toque.usando = dedo
		var antes := Node.get_orphan_node_ids()
		var p: Principal = load("res://scenes/principal.tscn").instantiate()
		arvore.root.add_child(p)
		for k in 3:
			await arvore.process_frame
		p.free()
		for k in 3:
			await arvore.process_frame
		for id in Node.get_orphan_node_ids():
			if not id in antes:
				soltos.append("%s: %s" % ["celular" if dedo else "PC", instance_from_id(id)])
	Toque.usando = era
	if not soltos.is_empty():
		print("soltos: ", soltos)
	return soltos.is_empty()
