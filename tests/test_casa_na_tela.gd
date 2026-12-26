extends RefCounted
# A casa desenhada (L22): poucas malhas, câmera que não atravessa parede, um aperto por peça.

const Q := Vector3i(66, 45, 66)
var p: Principal

func _montar() -> Construcao:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	Jogo.fauna.set_physics_process(false)
	for x in range(58, 86):
		for z in range(58, 86):
			for y in range(Q.y, 64):
				Jogo.mundo.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
				var o: ObjetoMundo = Jogo.mundo.ocupados.get(Vector3i(x, y, z))
				if o != null:
					o.destruido.emit(o)
					o.arrancar()
			Jogo.mundo.blocos[Mundo.indice(Vector3i(x, Q.y - 1, z))] = Mundo.Bloco.TERRA
	return Jogo.construcao

func _ve(nome: String, certo: bool) -> bool:
	if not certo:
		print("   não: ", nome)
	return certo

func _casa(c: Construcao) -> void:
	for x in 2:
		c.colocar(&"fundacao", Q + Vector3i(1 + x * 4, 0, 1), 0)
		c.colocar(&"parede", Q + Vector3i(1 + x * 4, 1, 0), 0)
		c.colocar(&"parede_porta" if x == 0 else &"parede_janela", Q + Vector3i(1 + x * 4, 1, 4), 0)
		c.colocar(&"parede", Q + Vector3i(x * 8, 1, 1), 1)
		c.colocar(&"telhado", Q + Vector3i(1 + x * 4, 4, 1), 0)

func test_poucas_malhas_e_nada_sobra() -> bool:
	var c := await _montar()
	_casa(c)
	c.casario.terminar()
	var malhas := c.casario.find_children("*", "MeshInstance3D", true, false).size()
	var certo := _ve("casa de 10 peças em %d malhas" % malhas, malhas >= 2 and malhas <= 4)
	var folhas := c.pecas.filter(func(e: Peca) -> bool: return e.folha != null)
	certo = _ve("uma folha de porta", folhas.size() == 1) and certo
	folhas[0].interagir()
	for i in 60:
		folhas[0]._process(1.0 / 60.0)
	certo = _ve("a folha girou", absf(folhas[0].folha.rotation.y) > 1.5) and certo
	for e: Peca in c.pecas.duplicate():
		c.quebrar(e.celulas()[0] if e.tipo != "telhado" else e.celula + Vector3i(1, 1, 1))
	c.casario.terminar()
	certo = _ve("quebrou tudo, não sobrou desenho", c.pecas.is_empty() and c.casario.find_children("*", "MeshInstance3D", true, false).all(func(n: Node) -> bool: return n.is_queued_for_deletion())) and certo
	p.free()
	return certo

func test_camera_dentro_de_casa() -> bool:
	var c := await _montar()
	_casa(c)
	var cam := p.jogador.camera_rig
	p.jogador._pular_pra(Vector3(Q) + Vector3(2.5, 1, 2.5))
	cam.usar(CameraRig.Modo.TERCEIRA)
	cam._yaw = 0.0  # olha pra -z: a câmera fica do lado da porta
	cam._pitch = 0.0
	cam.seguir(p.jogador.corpo.position + Jogador.OLHOS, 1.0)
	var certo := _ve("parede segura a câmera: %f" % cam.camera.position.z, cam.camera.position.z < 1.7)
	cam.usar(CameraRig.Modo.CIMA)
	cam.seguir(p.jogador.corpo.position + Jogador.OLHOS, 1.0)
	c.casario._process(0.1)
	certo = _ve("de cima ela fica no alto", cam.camera.position.z > 11.0) and certo
	certo = _ve("e o telhado some", c.casario.teto <= Q.y + 4 and c.casario.teto > Q.y) and certo
	p.jogador._pular_pra(Vector3(Q) + Vector3(2.5, 0, 9.5))
	c.casario._process(0.1)
	certo = _ve("fora de casa ele volta", c.casario.teto == INF) and certo
	p.free()
	return certo

func test_um_aperto_uma_peca() -> bool:
	var c := await _montar()
	c.colocar(&"fundacao", Q + Vector3i(1, 0, 1), 0)
	var j := p.jogador
	j.inventario.slots[0] = {"id": &"parede", "n": 4}
	j.selecionar(0)
	j._pular_pra(Vector3(Q) + Vector3(2.5, 1, 2.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	Input.action_press("colocar")
	for i in 90:
		await Engine.get_main_loop().physics_frame
	var uma := c.pecas.size()
	Input.action_release("colocar")
	for i in 3:
		await Engine.get_main_loop().physics_frame
	Input.action_press("colocar")
	for i in 5:
		await Engine.get_main_loop().physics_frame
	Input.action_release("colocar")
	var certo := _ve("segurou, pôs %d" % (uma - 1), uma == 2) and _ve("apertou de novo, pôs outra", c.pecas.size() == 3)
	p.free()
	return certo

func test_bicho_nao_nasce_em_casa() -> bool:
	var c := await _montar()
	for x in 3:
		for z in 3:
			c.colocar(&"fundacao", Q + Vector3i(1 + x * 4, 0, 1 + z * 4), 0)
	c.colocar(&"parede", Q + Vector3i(5, 1, 4), 0)
	for x in 3:
		for z in 3:
			c.colocar(&"telhado", Q + Vector3i(1 + x * 4, 4, 1 + z * 4), 0)
	var certo := true
	for i in 30:
		var onde: Variant = Jogo.fauna.lugar(Vector3(Q) + Vector3(6.5, 1, 6.5), 0.0, 5.0, 0.0)
		certo = _ve("nasceu em %s" % [onde], onde == null or not Jogo.mundo.coberto(onde)) and certo
	p.free()
	return certo
