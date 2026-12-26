extends RefCounted
# W6: na visão de cima, a casa de bloco em que se está se abre: o que fica acima da cabeça some, a câmera não desce e a mira passa.

const Q := Vector3i(70, 45, 70)

func _certo(nome: String, vale: bool, extra: Variant = "") -> bool:
	if not vale:
		print("   ", nome, " ", extra)
	return vale

func _alto(v: VisaoMundo) -> float:
	var maior := 0.0
	var c := Mundo.pedaco(Q.x + 3, Q.z + 3)
	for q: Vector3 in v._chao[Vector3i(c.x, 0, c.y)].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if q.x > Q.x - 1 and q.x < Q.x + 8 and q.z > Q.z - 1 and q.z < Q.z + 8:
			maior = maxf(maior, q.y)
	return maior

func test_a_casa_se_abre_e_fecha() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var m := Jogo.mundo
	for x in range(-2, 10):
		for z in range(-2, 10):
			for y in range(0, 12):
				m.definir_bloco(Q + Vector3i(x, y, z), Mundo.Bloco.AR)
			m.definir_bloco(Q + Vector3i(x, -1, z), Mundo.Bloco.TERRA)
	for x in 7:
		for z in 7:
			for y in 4:
				if x in [0, 6] or z in [0, 6]:
					m.definir_bloco(Q + Vector3i(x, y, z), Mundo.Bloco.TABUA)
			m.definir_bloco(Q + Vector3i(x, 4, z), Formas.TELHA)
	var j := p.jogador
	p.visao.terminar()
	j._pular_pra(Vector3(Q) + Vector3(3.5, 0, 3.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	for i in 14:
		await Engine.get_main_loop().process_frame
	var certo := _certo("na 1ª pessoa ela fica inteira", _alto(p.visao) > Q.y + 5.0, _alto(p.visao) - Q.y)
	j.camera_rig.usar(CameraRig.Modo.CIMA)
	for i in 14:
		await Engine.get_main_loop().process_frame
	certo = _certo("de cima some da cabeça pra cima", absf(_alto(p.visao) - (Q.y + 2.0)) < 0.01, _alto(p.visao) - Q.y) and certo
	certo = _certo("o mundo não mudou", m.bloco(Q + Vector3i(3, 4, 3)) == Formas.TELHA) and certo
	j.camera_rig.rotation = Vector3(-1.2, 0, 0)
	j.camera_rig.position = j.corpo.position + Jogador.OLHOS
	certo = _certo("a câmera sobe", j.camera_rig._recuo() > 6.0, j.camera_rig._recuo()) and certo
	var mira := Mira.new()
	mira.mundo = m
	mira.teto = Jogo.construcao.casario.teto
	var chao := mira.raio(Vector3(Q) + Vector3(3.5, 9, 3.5), Vector3.DOWN, 20.0)
	certo = _certo("a mira chega no chão", chao.get("bloco") == Q + Vector3i(3, -1, 3), chao) and certo
	j._pular_pra(Vector3(Q) + Vector3(8.5, 0, 8.5))
	for i in 14:
		await Engine.get_main_loop().process_frame
	certo = _certo("saiu, fecha", _alto(p.visao) > Q.y + 5.0, _alto(p.visao) - Q.y) and certo
	p.free()
	return certo
