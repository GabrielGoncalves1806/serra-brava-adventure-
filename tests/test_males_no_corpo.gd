extends RefCounted
# Fogo, gelo, veneno e lama no corpo de quem joga (tarefa L149).

const DT := 1.0 / 60.0

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _boneco(m: Males) -> Boneco:
	var b := Boneco.new()
	b.montar()
	b.males.de = m
	(Engine.get_main_loop() as SceneTree).root.add_child(b)
	return b

func _a_vista(b: Node) -> Array:
	return b.find_children("*", "MultiMeshInstance3D", true, false).filter(func(g: Node) -> bool: return g.get_parent() is MalesNoCorpo and g.visible)

func _animar(b: Boneco, n: int) -> void:
	for k in n:
		b.animar(DT, true, true, 0.0)

func test_um_desenho_por_efeito_e_some_no_fim() -> bool:
	var m := Males.new()
	var b := _boneco(m)
	_animar(b, 5)
	var certo := [_a_vista(b).is_empty()]
	for qual: StringName in [&"fogo", &"gelo", &"veneno"]:
		m.pegar(qual)
		_animar(b, 20)
		certo.append(_a_vista(b).size() == 1)
		m.limpar()
		_animar(b, 20)
		certo.append(_a_vista(b).is_empty())
	for qual: StringName in [&"fogo", &"lama", &"veneno"]:
		m.pegar(qual)
	_animar(b, 20)
	var todos := _a_vista(b)
	certo.append(todos.size() == 3)
	for g: MultiMeshInstance3D in todos:
		certo.append(g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and Aquecimento.jeito(Aquecimento._tintas_de(g)[0]) != "")
	certo.append(b.males.find_children("*", "Light3D", true, false).is_empty())
	b.free()
	return _deu(certo)

func test_o_gelo_anda_com_a_perna_e_a_teia_nao_e_dele() -> bool:
	var m := Males.new()
	var b := _boneco(m)
	m.pegar(&"gelo")
	_animar(b, 20)
	var certo := []
	for k in 30:
		_animar(b, 1)
		for i in 2:
			var bota: Vector3 = b.to_local(b.joelhos[i].to_global(Vector3(0, -.36, 0)))
			certo.append(b.males.postos[&"gelo"].any(func(onde: Transform3D) -> bool: return (onde * Vector3(0, -.36, 0)).distance_to(bota) < 0.05))
	m.pegar(&"teia")
	_animar(b, 20)
	certo.append(_a_vista(b).is_empty())
	b.free()
	return _deu([not certo.has(false)])

func test_na_primeira_pessoa_aparece_no_braco() -> bool:
	Jogo.semente = 12345
	Salvar.caminho = "user://save_males_corpo.json"
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Salvar.automatico = false
	var j := p.jogador
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.status.males.pegar(&"fogo")
	for k in 20:
		await (Engine.get_main_loop() as SceneTree).process_frame
	var no_braco := _a_vista(j.de_perto)
	var certo := [no_braco.size() == 2, no_braco.all(func(g: MultiMeshInstance3D) -> bool: return g.layers == MaoDePerto.CAMADA)]
	# na beira da tela, e nunca no meio dela
	var camera := j.camera_rig.camera
	var tela := camera.get_viewport().get_visible_rect().size
	for qual: StringName in [&"fogo", &"gelo", &"veneno", &"lama", &"teia"]:
		j.status.males.limpar()
		j.status.males.pegar(qual)
		for k in 20:
			await (Engine.get_main_loop() as SceneTree).process_frame
		var a_vista := 0
		for onde: Transform3D in j.de_perto.na_beira.postos[qual]:
			var ponto := camera.unproject_position(j.de_perto.na_beira.to_global(onde.origin)) / tela
			a_vista += int(ponto.x > -0.05 and ponto.x < 1.05 and ponto.y < 1.15)
			certo.append(ponto.y > 0.72 or ponto.x < 0.2 or ponto.x > 0.8)
		certo.append(a_vista >= 5)
	j.status.males.limpar()
	for k in 20:
		await (Engine.get_main_loop() as SceneTree).process_frame
	certo.append(_a_vista(j.de_perto).is_empty())
	p.free()
	return _deu(certo)

func test_a_labareda_sai_por_fora_da_mochila_das_costas() -> bool:
	var m := Males.new()
	var b := _boneco(m)
	m.pegar(&"fogo")
	var fundo := func() -> float: return b.males.postos[&"fogo"].map(func(t: Transform3D) -> float: return t.origin.z).min()
	_animar(b, 30)
	var sem: float = fundo.call()
	b.vestir({"acessorio1": Inventario.DAS_COSTAS})
	_animar(b, 30)
	var com: float = fundo.call()
	b.free()
	return _deu([com < sem - 0.1], "%.2f %.2f" % [sem, com])
