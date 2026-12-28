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
	var certo := [no_braco.size() == 1, not no_braco.is_empty() and no_braco[0].layers == MaoDePerto.CAMADA]
	j.status.males.limpar()
	for k in 20:
		await (Engine.get_main_loop() as SceneTree).process_frame
	certo.append(_a_vista(j.de_perto).is_empty())
	p.free()
	return _deu(certo)
