extends RefCounted
# Quem morre sem nunca ter aparecido na tela (tarefa O23): fora dela a pose não se faz, e a queda começa sem os pés no lugar.

const P := Vector3i(128, 45, 128)

func test_quem_nunca_foi_visto_cai_inteiro() -> bool:
	var arvore := Engine.get_main_loop() as SceneTree
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	arvore.root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(-9, 10):
		for z in range(-9, 10):
			for y in range(-1, 6):
				Jogo.mundo.definir_bloco(P + Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == -1 else Mundo.Bloco.AR)
	var j := p.jogador
	j.set_physics_process(false)
	j._pular_pra(Vector3(P) + Vector3(0.5, 0, 0.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = PI   # de costas pra eles
	await arvore.process_frame
	await arvore.process_frame
	var ruins := []
	var quantos := 0
	for e: String in Animal.ESPECIES.keys() + ["chefe_mina"]:
		if e in ["rei_da_mina", "dragao", "aranha_rainha"]:   # nascem como chefe_<dungeon>; a Rainha e o Dragão têm outra conta, sem `_vivo`
			continue
		var a := Jogo.fauna.criar(e, Vector3(P) + Vector3(0.5, 0, -5.5))
		a.set_physics_process(false)
		for k in 0 if e == "chefe_mina" else 3:   # ele se anima até fora da tela: só sem nenhum quadro é que não tem os pés no lugar
			await arvore.process_frame
		var vivo := a._vivo
		if vivo == null or a._pose_em != Vector3.INF:
			Jogo.fauna.sumir(a)
			continue
		quantos += 1
		if a.ponto != null:
			a.ponto.aberto = true
		a.apanhar(99999.0, j.corpo.position)
		for k in 4:
			await arvore.process_frame
			for i in vivo._g.size():
				var g: Transform3D = vivo._g[i]
				if not g.is_finite() or Vector2(g.origin.x, g.origin.z).length() > (5.0 if e == "chefe_mina" else 3.5):   # o carrinho dele vai na frente
					ruins.append("%s: %s em %s" % [e, vivo.osso.find_key(i), g.origin])
					break
			if not ruins.is_empty() and ruins[-1].begins_with(e + ":"):
				break
		for d in Jogo.drops.lista():
			d.free()
		for b: Animal in Jogo.fauna.bichos.duplicate():
			Jogo.fauna.sumir(b)
	p.free()
	if not ruins.is_empty() or quantos < 19:
		print("de ", quantos, " bichos, caem errado: ", ruins)
	return ruins.is_empty() and quantos >= 19
