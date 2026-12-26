extends RefCounted
# Objeto do mundo só roda enquanto treme (tarefa L68). Arbusto olha a hora da fruta; construção não muda.

func test_so_roda_quem_tem_o_que_fazer() -> bool:
	Jogo.semente = 777
	Jogo.tempo = 10.0
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	await Engine.get_main_loop().process_frame
	var arvore: ObjetoMundo
	var arbusto: ObjetoMundo
	var rodando := 0
	for o: ObjetoMundo in p.objetos._vivos.values():
		if o.tipo == "arvore":
			arvore = o
		elif o.tipo == "arbusto":
			arbusto = o
		rodando += int(o.is_processing() and o.tipo != "arbusto")
	Jogo.construcao.colocar(&"canteiro", Vector3i(128, 60, 128), 0)
	var certo := [rodando == 0, arbusto.is_processing(), Jogo.construcao.em(Vector3i(128, 60, 128)).is_processing()]
	arbusto.fruta_em = Jogo.tempo + 0.05
	await Engine.get_main_loop().process_frame
	var sem := arbusto._frutas.visible
	arvore._apanhar(0.2)
	await Engine.get_main_loop().process_frame
	await Engine.get_main_loop().process_frame
	certo.append_array([arvore.is_processing(), arvore.rotation != Vector3.ZERO])
	for k in 40:
		await Engine.get_main_loop().process_frame
	certo.append_array([not arvore.is_processing(), arvore.rotation == Vector3.ZERO, not sem, arbusto._frutas.visible])
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		print("   ", certo, " rodando ", rodando)
	return not certo.has(false)
