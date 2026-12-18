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
	certo = certo and absf(rig.camera.global_position.distance_to(olhos) - 10.0) < 0.01
	rig.aproximar(99)
	certo = certo and rig.distancia == 6.0
	rig.aproximar(-99)
	certo = certo and rig.distancia == 24.0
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
