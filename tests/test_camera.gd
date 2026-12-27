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

func test_v_alterna_entre_primeira_e_terceira() -> bool:
	var rig := _rig()
	var vistos := []
	for i in 4:
		vistos.append(rig.modo)
		rig.alternar()
	rig.free()
	return vistos == [CameraRig.Modo.PRIMEIRA, CameraRig.Modo.TERCEIRA, CameraRig.Modo.PRIMEIRA, CameraRig.Modo.TERCEIRA]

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

# Em corredor baixo a lente, que fica acima do ponto que ela segue, não entra no teto (tarefa W45): de dentro da pedra se enxergava o céu.
func test_a_lente_nao_entra_no_teto() -> bool:
	const Prova := preload("res://tests/dungeon_de_teste.gd")
	var m := Prova.chato()
	for z in range(20, 60):
		for x in range(40, 43):
			for y in range(10, 13):
				m.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AR)
	var r := CameraRig.new()
	r.mundo = m
	r.usar(CameraRig.Modo.TERCEIRA)
	var certo := []
	for distancia: float in [3.0, 5.0, 8.0, 12.0]:
		for olha: float in [-0.6, -0.25, 0.0, 0.3]:
			r.distancia = distancia
			r._pitch = olha
			r._yaw = 0.0
			r.seguir(Vector3(41.5, 10, 30.5) + Jogador.OLHOS, 1.0)
			var lente := r.position + Basis.from_euler(r.rotation) * Vector3(0, r.camera.v_offset, r.camera.position.z)
			certo.append(not m.solido(Vector3i(lente.floor())))
	# e quem desce é a lente: com o teto baixo ela não chega mais perto do que chegaria sem ele
	r.distancia = 5.0
	r._pitch = -0.2
	r.seguir(Vector3(41.5, 10, 30.5) + Jogador.OLHOS, 1.0)
	certo.append(r.camera.position.z > 4.9 and r.camera.v_offset < CameraRig.ACIMA_DA_CABECA)
	r.free()
	if certo.has(false):
		push_error("%s" % [certo])
	return not certo.has(false)

# Passou uma parede, a câmera chega perto na hora e volta pro lugar com calma: não vai e volta a cada viga (tarefa W45).
func test_a_camera_volta_com_calma() -> bool:
	const Prova := preload("res://tests/dungeon_de_teste.gd")
	var m := Prova.chato()
	for y in range(Prova.CHAO, Prova.CHAO + 6):
		m.definir_bloco(Vector3i(60, y, 63), Mundo.Bloco.PEDRA)
	var r := CameraRig.new()
	r.mundo = m
	r.usar(CameraRig.Modo.TERCEIRA)
	r._yaw = 0.0
	r.seguir(Vector3(62.5, Prova.CHAO, 60.5) + Jogador.OLHOS, 1.0)
	var certo := [r.camera.position.z > 4.9]
	r.seguir(Vector3(60.5, Prova.CHAO, 60.5) + Jogador.OLHOS, 1.0 / 60.0)
	certo.append(r.camera.position.z < 2.6)
	var antes := r.camera.position.z
	var maior := 0.0
	for k in 90:
		r.seguir(Vector3(62.5, Prova.CHAO, 60.5) + Jogador.OLHOS, 1.0 / 60.0)
		maior = maxf(maior, r.camera.position.z - antes)
		antes = r.camera.position.z
	certo.append_array([maior < 0.4, antes > 4.9])
	r.free()
	if certo.has(false):
		push_error("%s" % [certo])
	return not certo.has(false)

# A raiz da parede, a moldura e o cabo da teia não tapam a pessoa: em 3ª pessoa, o material deles sabe a que distância da lente ela está; nas outras visões, nada some.
func test_a_raiz_some_so_na_terceira_pessoa() -> bool:
	const Prova := preload("res://tests/dungeon_de_teste.gd")
	var r := CameraRig.new()
	r.mundo = Prova.chato()
	var certo := []
	for modo: int in [CameraRig.Modo.TERCEIRA, CameraRig.Modo.PRIMEIRA]:
		r.usar(modo)
		r.seguir(Vector3(60.5, Prova.CHAO, 60.5) + Jogador.OLHOS, 1.0)
		var ate: float = Malha.material_que_some().get_shader_parameter("ate_ela")
		certo.append(is_equal_approx(ate, r.camera.position.z) and ate > 2.0 if modo == CameraRig.Modo.TERCEIRA else ate == 0.0)
	r.free()
	# e quem usa este material leva o meio de cada triângulo
	for malha: ArrayMesh in [Mata.arco(3, 3), TeiaDaRainha._malha_do_cabo()]:
		var a := malha.surface_get_arrays(0)
		var pontos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var meio := (pontos[0] + pontos[1] + pontos[2]) / 3.0
		certo.append(malha.surface_get_material(0) == Malha.material_que_some() and Vector3(a[Mesh.ARRAY_TEX_UV][1].x, a[Mesh.ARRAY_TEX_UV][1].y, a[Mesh.ARRAY_TEX_UV2][1].x).distance_to(meio) < 0.01)
	certo.append(Malha.material().get_shader_parameter("ate_ela") == null)   # o resto do jogo não muda
	if certo.has(false):
		push_error("%s" % [certo])
	return not certo.has(false)

# ---------- no jogo (tarefa W46) ----------

func _abrir(dedo: bool) -> Principal:
	Toque.usando = dedo
	Controle.usando = false
	Opcoes.mudar("botoes", {})
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(4)
	return p

func _fechar(p: Principal) -> void:
	Opcoes.mudar("modo_toque", 0)
	Jogo.pausado = false
	p.free()
	Toque.usando = false
	Controle.usando = false

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
		await Engine.get_main_loop().process_frame

func _aperta(e: InputEvent) -> void:
	for apertou: bool in [true, false]:
		e = e.duplicate()
		e.set("pressed", apertou)
		Input.parse_input_event(e)
		await _quadros(3)

# Duas apertadas, e em cada uma a visão em que ficou.
func _duas(p: Principal, e: InputEvent) -> Array:
	var rig := p.jogador.camera_rig
	rig.usar(CameraRig.Modo.PRIMEIRA)
	var vistos := []
	for i in 2:
		await _aperta(e)
		vistos.append(rig.modo)
	return vistos

func test_o_botao_da_camera_alterna_nos_quatro_jeitos() -> bool:
	var certo := []
	var esperado := [CameraRig.Modo.TERCEIRA, CameraRig.Modo.PRIMEIRA]
	var p := await _abrir(false)
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_V
	tecla.physical_keycode = KEY_V
	certo.append(await _duas(p, tecla) == esperado)
	var botao := InputEventJoypadButton.new()
	botao.button_index = JOY_BUTTON_RIGHT_STICK
	certo.append(await _duas(p, botao) == esperado)
	_fechar(p)
	p = await _abrir(true)
	for modo in 2:  # botões na tela, e toque direto
		Opcoes.mudar("modo_toque", modo)
		await _quadros(3)
		var dedo := InputEventScreenTouch.new()
		dedo.position = Engine.get_main_loop().root.get_final_transform() * p.toque.centro("camera")
		certo.append(await _duas(p, dedo) == esperado)
	_fechar(p)
	if certo.has(false):
		push_error("%s" % [certo])
	return not certo.has(false)

# Quem gravou na visão de cima (o número 2, que não existe mais) abre em 3ª, com a inclinação de quem acaba de entrar nela. 0 e 1 continuam valendo o mesmo.
func test_partida_gravada_na_visao_de_cima_abre_em_terceira() -> bool:
	var p := await _abrir(false)
	var j := p.jogador
	var certo := []
	for gravada: int in [0, 1, 2]:
		var d := j.salvar()
		d["camera"] = float(gravada)  # o JSON devolve número quebrado
		d["olhar"] = [0.7, -1.15 if gravada == 2 else -0.4]
		j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
		j.carregar(d)
		var rig := j.camera_rig
		certo.append(rig.modo == mini(gravada, CameraRig.Modo.TERCEIRA))
		certo.append(is_equal_approx(rig._yaw, 0.7))
		certo.append(is_equal_approx(rig._pitch, CameraRig.INCLINA[CameraRig.Modo.TERCEIRA] if gravada == 2 else -0.4))
	_fechar(p)
	if certo.has(false):
		push_error("%s" % [certo])
	return not certo.has(false)

# ---------- o boneco não tapa a tela (tarefa W48) ----------

const PE := Vector3(128.5, 51, 127.5)

func _malhas(j: Jogador) -> Array:
	return j.boneco.find_children("*", "GeometryInstance3D", true, false)

# Todas as peças do boneco só fazem sombra? E nenhuma?
func _todas(j: Jogador, so_sombra: bool) -> bool:
	return _malhas(j).all(func(g: GeometryInstance3D) -> bool: return (g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY) == so_sombra)

func _a(j: Jogador, distancia: float) -> void:
	j.camera_rig.distancia = distancia
	await _quadros(90)   # perto ela chega na hora; pra longe, volta com calma

func test_com_a_lente_colada_o_boneco_vira_so_sombra() -> bool:
	var p := await _abrir(false)
	var j := p.jogador
	Jogo.fauna.set_physics_process(false)
	for x in range(118, 140):
		for z in range(112, 144):
			for y in range(50, 58):
				Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.TERRA if y == 50 else Mundo.Bloco.AR)
	j.inventario.slots[0] = {"id": &"espada_ferro", "n": 1}
	j.inventario.slots[1] = {"id": &"machado3", "n": 1}
	j.inventario.slots[Inventario.CINTURA] = {"id": &"lampiao", "n": 1}
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"armadura_ferro", "n": 1}
	j.selecionar(0)
	Eventos.inventario_mudou.emit()
	j._pular_pra(PE)
	j.camera_rig.usar(CameraRig.Modo.TERCEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = 0.0
	var certo := []
	await _a(j, 5.0)
	var antes := _malhas(j).map(func(g: GeometryInstance3D) -> int: return g.cast_shadow)
	certo.append(j.boneco.visible and _todas(j, false))
	await _a(j, 0.7)
	certo.append(j.boneco.visible and _todas(j, true))   # visível pra luz, e não pra lente
	j.selecionar(1)   # o que ele pega agora também não tapa
	Eventos.inventario_mudou.emit()
	await _quadros(4)
	certo.append(_todas(j, true))
	await _a(j, 1.6)   # na folga: fica como estava
	certo.append(_todas(j, true))
	await _a(j, 5.0)
	certo.append(_todas(j, false))
	await _a(j, 1.6)
	certo.append(_todas(j, false))
	j.selecionar(0)
	Eventos.inventario_mudou.emit()
	await _a(j, 5.0)
	certo.append(_malhas(j).map(func(g: GeometryInstance3D) -> int: return g.cast_shadow) == antes)  # cada peça volta ao que era
	await _a(j, 0.7)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	await _quadros(4)
	certo.append(not j.boneco.visible and _todas(j, false))   # na 1ª nada muda
	_fechar(p)
	if certo.has(false):
		push_error("%s" % [certo])
	return not certo.has(false)
