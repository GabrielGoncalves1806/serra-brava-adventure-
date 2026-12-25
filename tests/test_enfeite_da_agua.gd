extends RefCounted
# Som e mato em volta da corrente (tarefa G4). Rio em x = 50, terra dos dois lados e no fundo.

const N := Mundo.NIVEL_AGUA

func _mundo() -> Mundo:
	var m := Mundo.new()
	for x in range(32, 80):
		for z in range(32, 80):
			for y in range(10, N):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AGUA if x == 50 else Mundo.Bloco.TERRA
	return m

func test_ouve_a_queda_no_fundo_da_terra() -> bool:
	var m := _mundo()
	Jogo.mundo = m
	var s := Sons.new()
	var ouvinte := Vector3(70.5, 12, 70.5)  # longe do rio e fundo
	s._achar_agua(ouvinte)
	var certo := not s._tem_agua
	m.por_agua(Vector3i(66, 12, 70), Mundo.CAINDO)
	m.por_agua(Vector3i(60, 12, 70), 3)
	s._achar_agua(ouvinte)
	certo = certo and s._tem_agua and s._agua.position.distance_to(Vector3(66.5, 12.5, 70.5)) < 0.1
	if not certo:
		print("ouve: ", s._tem_agua, " em ", s._agua.position)
	# na margem, continua sendo o rio
	s._agua.volume_db = Sons.MUDO
	s._achar_agua(Vector3(52.5, N + 1, 40.5))
	if not s._tem_agua or absf(s._agua.position.x - 50.5) > 0.1:
		print("na margem ouve em ", s._agua.position)
		certo = false
	s.free()
	m.free()
	Jogo.mundo = null
	return certo

func _conta(r: Relva, qual: int) -> int:
	return r._tufos[Vector2i(3, 3)][qual].multimesh.instance_count

func test_mato_sai_da_agua_e_volta_quando_seca() -> bool:
	var m := _mundo()
	Jogo.mundo = m
	var r := Relva.new()
	r.montar(m, 12345)
	var juncos := _conta(r, Relva.JUNCO)
	for z in range(48, 64):
		for x in range(56, 60):
			m.definir_bloco(Vector3i(x, N, z), Mundo.Bloco.AR)
	r._process(0.0)
	var seco := _conta(r, Relva.CAPIM)
	for z in range(48, 64):
		for x in range(56, 60):
			m.por_agua(Vector3i(x, N, z), 4)
	r._process(0.0)
	var molhado := _conta(r, Relva.CAPIM)
	var certo := molhado < seco and _conta(r, Relva.JUNCO) == juncos and juncos > 0
	for z in range(48, 64):
		for x in range(56, 60):
			m.por_agua(Vector3i(x, N, z), 0)
	r._process(0.0)
	certo = certo and _conta(r, Relva.CAPIM) == seco
	if not certo:
		print("capim ", seco, " > ", molhado, " > ", _conta(r, Relva.CAPIM), "; junco ", juncos, " e ", _conta(r, Relva.JUNCO))
	r.free()
	m.free()
	Jogo.mundo = null
	return certo
