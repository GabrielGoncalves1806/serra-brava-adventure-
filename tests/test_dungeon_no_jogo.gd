extends RefCounted
# A dungeon com o jogo inteiro rodando de verdade, quadro a quadro (tarefa W13): o que só aparece com a física, a memória e os sinais do Godot no meio.

func test_vence_o_chefe_com_o_jogo_andando() -> bool:
	var arvore := Engine.get_main_loop() as SceneTree
	Jogo.semente = 777
	Jogo.tempo = 60.0
	var p := Principal.new()
	arvore.root.add_child(p)
	var j := Jogo.jogador
	var d := Jogo.masmorras.nova("prova", Rect2i(0, 0, 256, 256), func(l: Dictionary) -> float: return -float(l["desce"]))
	var avisos: Array[String] = []
	var ouvir := func(texto: String) -> void: avisos.append(texto)
	Eventos.aviso.connect(ouvir)
	d.estado.abertas[d.planta.portas_de(Planta.CHEFE)[0]] = true
	var m := d.miolo(Planta.CHEFE)
	var chao := Vector3(1, 0, 1) * m.get_center() + Vector3(0, m.position.y, 0)
	j._pular_pra(chao + Vector3(5, 0, 5))
	for i in 40:
		await arvore.physics_frame
	var viva: SalasVivas.Viva = d.vivas.salas[Planta.CHEFE]
	var certo := [viva.presa, viva.bichos.size() == 1]
	for a: Animal in viva.bichos.duplicate():
		a.apanhar(99999.0, j.corpo.position)
	certo.append(viva.bichos.size() == 1)  # fechado
	for a: Animal in viva.bichos.duplicate():
		a.ponto.aberto = true
		a.apanhar(99999.0, j.corpo.position)
	for i in 60:
		await arvore.physics_frame
	certo.append_array([d.estado.vitorias == 1, not viva.presa, not Jogo.mundo.selado(d.porta_de_fora() + Vector3i.DOWN)])
	certo.append(avisos.any(func(a: String) -> bool: return a.contains("selo se desfez")))
	certo.append(d.get_children().any(func(n: Node) -> bool: return n is Selo))
	# e uma sala de luta, com o bando inteiro
	var k: int = range(d.planta.salas.size()).filter(func(s: int) -> bool: return d.planta.salas[s].tipo == "luta")[0]
	d.estado.vitorias = 1
	j._pular_pra(d.miolo(k).get_center() * Vector3(1, 0, 1) + Vector3(0, d.miolo(k).position.y, 0))
	for i in 40:
		await arvore.physics_frame
	var luta: SalasVivas.Viva = d.vivas.salas[k]
	certo.append_array([luta.presa, luta.bichos.size() >= 2])
	while not luta.bichos.is_empty():
		luta.bichos[0].apanhar(9999.0, j.corpo.position)
		for i in 8:
			await arvore.physics_frame
	for i in 20:
		await arvore.physics_frame
	certo.append_array([not luta.presa, d.estado.feitas.has(k)])
	Eventos.aviso.disconnect(ouvir)
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
