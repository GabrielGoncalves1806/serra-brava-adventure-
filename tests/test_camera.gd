extends RefCounted

func _rig() -> CameraRig:
	var rig := CameraRig.new()
	Engine.get_main_loop().root.add_child(rig)
	return rig

func test_wasd_segue_a_camera_em_4_angulos() -> bool:
	var rig := _rig()
	var certo := true
	for i in 4:
		rig._yaw = i * PI / 2.0
		rig.seguir(Vector3(64, 40, 64), 1.0)
		var frente := -rig.camera.global_basis.z
		var direita := rig.camera.global_basis.x
		certo = certo and rig.direcao(Vector2(0, -1)).is_equal_approx(frente)
		certo = certo and rig.direcao(Vector2(1, 0)).is_equal_approx(direita)
	rig.free()
	return certo

func test_mouse_pra_direita_olha_pra_direita() -> bool:
	var rig := _rig()
	var direita := rig.direcao(Vector2(1, 0))
	rig.girar(Vector2(100, 0))
	var certo := rig.direcao(Vector2(0, -1)).dot(direita) > 0
	rig.free()
	return certo

func test_segue_o_corpo_e_3a_pessoa_recua() -> bool:
	var rig := _rig()
	var olhos := Vector3(70, 40, 50)
	rig.seguir(olhos, 1.0)
	var certo := rig.camera.global_position.is_equal_approx(olhos)
	rig.alternar()
	rig.seguir(olhos, 1.0)
	certo = certo and absf(rig.camera.global_position.distance_to(olhos) - 5.0) < 0.01
	rig.aproximar(99)
	certo = certo and rig.distancia == 3.0
	rig.aproximar(-99)
	certo = certo and rig.distancia == 12.0
	rig.free()
	return certo

func test_parede_atras_aproxima_a_camera() -> bool:
	var rig := _rig()
	rig.mundo = Mundo.new()
	for y in 64:
		for x in range(50, 80):
			rig.mundo.definir_bloco(Vector3i(x, y, 67), Mundo.Bloco.PEDRA)
	rig.alternar()
	rig.seguir(Vector3(64.5, 30, 64.5), 1.0)
	var certo := rig.camera.global_position.z < 67.0
	rig.mundo.free()
	rig.free()
	return certo

func test_v_passa_pelas_tres_e_volta() -> bool:
	var rig := _rig()
	var vistos := []
	for i in 4:
		vistos.append(rig.modo)
		rig.alternar()
	rig.free()
	return vistos == [CameraRig.Modo.PRIMEIRA, CameraRig.Modo.TERCEIRA, CameraRig.Modo.CIMA, CameraRig.Modo.PRIMEIRA]

func test_de_cima_o_angulo_e_fixo_e_o_zoom_e_proprio() -> bool:
	var rig := _rig()
	var olhos := Vector3(64, 40, 64)
	rig.usar(CameraRig.Modo.CIMA)
	rig.seguir(olhos, 1.0)
	var antes := rig._pitch
	rig.girar(Vector2(80, 300))
	var certo := rig._pitch == antes and rig._yaw != 0.0 and rig.camera.global_position.y > olhos.y + 15.0
	rig.aproximar(99)
	certo = certo and rig._longe() == 12.0
	rig.aproximar(-99)
	certo = certo and rig._longe() == 44.0
	rig.usar(CameraRig.Modo.TERCEIRA)
	certo = certo and rig._longe() == 5.0
	rig.free()
	return certo

# Na 3ª pessoa a mira sai de junto do jogador: árvore atrás dele não pode virar alvo.
func test_mira_da_terceira_nao_pega_o_que_esta_atras() -> bool:
	var rig := _rig()
	var olhos := Vector3(64, 40, 64)
	rig.usar(CameraRig.Modo.TERCEIRA)
	rig._pitch = 0.0
	rig.seguir(olhos, 1.0)
	var raio := rig.raio_mira()
	var certo: bool = (raio["origem"] as Vector3).distance_to(olhos) < 1.0 and (raio["dir"] as Vector3).is_equal_approx(Vector3.FORWARD)
	rig.free()
	return certo
