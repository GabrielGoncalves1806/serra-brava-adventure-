extends RefCounted
# Na visão de cima, a sala da dungeon se abre (tarefa W16): some da tela o que está acima da parede, a câmera sobe e a mira passa. O mundo não muda, e na rua tudo volta.

func _alto(p: Principal, onde: Vector3) -> float:
	var c := Mundo.pedaco(floori(onde.x), floori(onde.z))
	var maior := 0.0
	for nos: Dictionary in [p.visao._chao, p.visao._fundo]:
		var malha: ArrayMesh = nos[Vector3i(c.x, 0, c.y)].mesh
		if malha != null and malha.get_surface_count() > 0:
			for q: Vector3 in malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				maior = maxf(maior, q.y)
	return maior

func test_a_sala_se_abre_de_cima() -> bool:
	var arvore := Engine.get_main_loop() as SceneTree
	Jogo.semente = 777
	var p := Principal.new()
	arvore.root.add_child(p)
	var j := Jogo.jogador
	Jogo.fauna.set_physics_process(false)
	var d := Jogo.masmorras.nova("prova", Rect2i(0, 0, 256, 256), func(l: Dictionary) -> float: return -float(l["desce"]))
	var m := d.miolo(Planta.CENTRO)
	var meio := m.get_center() * Vector3(1, 0, 1) + Vector3(0, m.position.y, 0)
	var antes := Jogo.mundo.blocos.duplicate()
	j._pular_pra(meio)
	j.camera_rig.usar(CameraRig.Modo.TERCEIRA)
	p.visao.terminar_perto()
	for i in 6:
		await arvore.process_frame
	var certo := [Jogo.mundo.corte == INF, _alto(p, meio) > m.end.y + 5.0]
	j.camera_rig.usar(CameraRig.Modo.CIMA)
	for i in 40:
		await arvore.process_frame
	var corte := float(d.canto.y + Masmorras.PAREDE)
	certo.append_array([Jogo.mundo.corte == corte, _alto(p, meio) <= corte + 0.01, _alto(p, meio + Vector3(16, 0, 0)) <= corte + 0.01, Jogo.mundo.blocos == antes])
	var camera := j.camera_rig.camera.global_position
	certo.append_array([camera.y > corte + 3.0, camera.y <= corte + Masmorras.CAMERA_ATE + 0.5])
	var mira := Mira.new()
	mira.mundo = Jogo.mundo
	var bateu := mira.raio(camera, (meio + Vector3(2, 0, 2) - camera).normalized(), 40.0)
	certo.append(not bateu.is_empty() and bateu["bloco"].y == d.canto.y - 1)
	j._pular_pra(Trilha.meio(d.porta_de_fora()))
	for i in 60:
		await arvore.process_frame
	certo.append_array([Jogo.mundo.corte == INF, _alto(p, meio) > m.end.y + 5.0])
	p.free()
	Jogo.semente = 0
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
