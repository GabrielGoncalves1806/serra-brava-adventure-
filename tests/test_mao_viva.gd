extends RefCounted
# A mão da 1ª pessoa (tarefa O5): fecha no que segura, apoia o que não tem cabo, não solta do braço, e é um desenho só.

const DT := 1.0 / 60.0
const COM_CABO: Array[StringName] = [&"machado1", &"machado4", &"picareta1", &"picareta4", &"enxada", &"lanca", &"tocha", &"arco", &"espada_cobre", &"espada_bronze", &"espada_ferro"]
const SEM_CABO: Array[StringName] = [&"assada", &"tabua", &"barco", &"terra", &"semente_milho"]

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _mao(id: StringName, quadros := 90) -> MaoDePerto:
	var m := MaoDePerto.new()
	Engine.get_main_loop().root.add_child(m)
	m.equipar(id)
	_passa(m, quadros)
	return m

func _passa(m: MaoDePerto, quadros: int, golpe := 0.0) -> void:
	for k in quadros:
		m.animar(DT, false, false, golpe, Vector2.ZERO, 60.0)

# Um osso da mão, na câmera sem o encolhido.
func _onde(m: MaoDePerto, osso: String, ponto := Vector3.ZERO) -> Vector3:
	return m._braco.transform * m._mao.transform * m._mao._osso.agora(osso) * ponto

func test_os_dedos_dao_a_volta_no_cabo() -> bool:
	var certo := []
	var medidas := []
	for id in COM_CABO:
		var m := _mao(id)
		var onde := m._braco.transform * m._pulso.transform * m._item.transform
		var cabo := onde.basis.y.normalized()
		var centro := m._braco.transform * m._pulso.transform * Vector3.ZERO
		for d: String in MaoViva.DEDOS:
			var pra: Array[Vector3] = []
			for k in 3:
				var fora := _onde(m, d + str(k)) - centro
				pra.append(fora - cabo * fora.dot(cabo))
				medidas.append(snappedf(pra[-1].length(), 0.001))
				certo.append(pra[-1].length() < 0.045 + m._grosso)
			certo.append(pra[1].length() > m._grosso * 0.82 and pra[0].angle_to(pra[2]) > 1.2)  # por fora do cabo, e dando a volta
		m.free()
	return _certo(certo, medidas)

# Quadro a quadro na troca: nenhuma junta entra no cabo, e o pulso não dá pulo.
func test_na_troca_nenhum_dedo_atravessa_o_cabo() -> bool:
	var certo := []
	var piores := []
	for id in COM_CABO:
		var m := _mao(&"assada")
		m.equipar(id)
		var perto := INF
		var pulo := 0.0
		var antes := Quaternion.IDENTITY
		for k in 45:
			_passa(m, 1)
			var onde := m._braco.transform * m._pulso.transform * m._item.transform
			var cabo := onde.basis.y.normalized()
			var centro := m._braco.transform * m._pulso.transform * Vector3.ZERO
			for d: String in MaoViva.DEDOS:
				for junta in [1, 2]:
					var fora := _onde(m, d + str(junta)) - centro
					perto = minf(perto, (fora - cabo * fora.dot(cabo)).length() / 0.82 - m._grosso)
			var agora := m._mao._osso.agora("palma").basis.get_rotation_quaternion()
			if k > 0:
				pulo = maxf(pulo, antes.angle_to(agora))
			antes = agora
		piores.append([id, snappedf(perto, 0.001), snappedf(pulo, 0.01)])
		certo.append(perto > 0.004 and pulo < 0.25)
		m.free()
	return _certo(certo, piores)

func test_o_que_nao_tem_cabo_vai_na_palma_aberta() -> bool:
	var certo := []
	for id in SEM_CABO:
		var m := _mao(id)
		var palma := (m._braco.transform.basis * m._mao.transform.basis * m._mao._osso.agora("palma").basis * Vector3.LEFT).normalized()
		var caixa := m._braco.transform * m._pulso.transform * m._item.transform * m._item.mesh.get_aabb()
		var na_palma := _onde(m, "palma", Vector3(.02, 0, .02))
		certo.append_array([palma.y > 0.9, absf(caixa.position.y - na_palma.y) < 0.05, caixa.grow(0.07).has_point(Vector3(na_palma.x, caixa.position.y, na_palma.z))])
		m.free()
	return _certo(certo)

# O9: peça larga se pega pela beirada: o polegar sobe por fora dela, à vista de quem joga.
func test_peca_larga_se_segura_pela_beirada() -> bool:
	var certo := []
	for id: StringName in [&"fundacao", &"piso", &"terra", &"bau"]:
		var m := _mao(id)
		var caixa := m._braco.transform * m._pulso.transform * m._item.transform * m._item.mesh.get_aabb()
		var ponta := _onde(m, "pol2", Vector3(-.01, .006, -.03))
		certo.append_array([m._mao.desvio != Vector3.ZERO, ponta.y > caixa.position.y + 0.01, ponta.x > caixa.get_center().x + 0.04])
		m.equipar(&"espada_ferro")
		_passa(m, 60)
		certo.append(m._mao.desvio == Vector3.ZERO)
		m.free()
	return _certo(certo)

# O9: no escuro, sem luz na mão, a tocha da parede clareia a mão; de dia, e longe dela, não.
func test_a_tocha_da_parede_clareia_a_mao_no_escuro() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var j := Jogo.jogador
	for k: int in [0, Inventario.SEGUNDA, Inventario.CINTURA]:
		j.inventario.slots[k] = null
	j.selecionar(0)
	j.set_process(false)
	j.de_perto.na_cintura = false
	var certo := []
	var c := Vector3i(j.camera_rig.camera.global_position.floor())
	for caso: Array in [[190.0, false, false], [190.0, true, true], [60.0, true, false]]:
		Jogo.tempo = caso[0]
		if caso[1] and Jogo.construcao.em(c + Vector3i(2, 0, 0)) == null:
			Jogo.mundo.definir_bloco(c + Vector3i(2, -1, 0), Mundo.Bloco.PEDRA)
			Jogo.construcao.colocar(&"tocha", c + Vector3i(2, 0, 0), 0)
		j.de_perto._clareou = 0.0
		j.de_perto._olha_em = 0.0
		for k in 60:
			j.de_perto.animar(DT, false, false, 0.0, Vector2.ZERO, 60.0)
		certo.append(j.de_perto._luz.visible == caso[2])
	p.free()
	return _certo(certo)

# O13: cristal e cogumelo também, com luz fria; a luz de cristal apagada, não.
func test_o_cristal_clareia_a_mao_no_escuro() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var j := Jogo.jogador
	for k: int in [0, Inventario.SEGUNDA, Inventario.CINTURA]:
		j.inventario.slots[k] = null
	j.selecionar(0)
	j.set_process(false)
	j.de_perto.na_cintura = false
	Jogo.tempo = 190.0
	var certo := []
	var cristal := ObjetoMundo.new()
	cristal.configurar("cristal_luz", Vector3i(j.camera_rig.camera.global_position.floor()) + Vector3i(2, -1, 0))
	p.add_child(cristal)
	var gruta := Grutas.new()
	var cogumelo := gruta._luz(Vector3.ZERO)
	certo.append(cogumelo.is_in_group("clareia"))
	cogumelo.free()
	gruta.free()
	for acesa: bool in [true, false]:
		cristal.visible = acesa
		j.de_perto._clareou = 0.0
		j.de_perto._olha_em = 0.0
		for k in 60:
			j.de_perto.animar(DT, false, false, 0.0, Vector2.ZERO, 60.0)
		certo.append(j.de_perto._luz.visible == acesa and (not acesa or j.de_perto._luz.light_color == MaoDePerto.LUZ_FRIA))
	p.free()
	return _certo(certo)

# Em todo golpe, a ponta de trás do braço fica fora da tela: braço cortado aparecendo é o pior que pode acontecer.
func test_o_cotovelo_nunca_aparece() -> bool:
	var certo := []
	var piores := []
	for jeito: int in Golpe.Jeito.values():
		var m := _mao(&"" if jeito == Golpe.Jeito.SOCO else &"espada_ferro", 30)
		m.luta = Golpe.new(null)
		m.luta.jeito = jeito as Golpe.Jeito
		m.luta.numero = 1
		var perto := INF
		for k in 26:
			m.luta.p = k / 26.0
			_passa(m, 1)
			perto = minf(perto, _de_fora(_onde(m, "ante", Vector3(0, 0, .86))))
		piores.append(snappedf(perto, 0.01))
		certo.append(perto > 1.0)
		m.free()
	for id: StringName in [&"machado1", &"picareta1", &"lanca", &"lampiao", &"assada"]:
		var m := _mao(id, 30)
		var perto := INF
		for k in 12:
			_passa(m, 1, 1.0 - k / 12.0)
			perto = minf(perto, _de_fora(_onde(m, "ante", Vector3(0, 0, .86))))
		piores.append(snappedf(perto, 0.01))
		certo.append(perto > 1.0)
		m.free()
	return _certo(certo, piores)

# Quanto um ponto está pra fora da vista: 1 = na beirada (lente de 60, tela de 16 por 9).
func _de_fora(p: Vector3) -> float:
	if p.z > -0.05:
		return INF
	var t := tan(deg_to_rad(30.0)) * -p.z
	return maxf(absf(p.x) / (t * 16.0 / 9.0), absf(p.y) / t)

func test_o_antebraco_sai_do_pulso_em_toda_pose() -> bool:
	var certo := []
	var viva := MaoViva.new()
	for pose: String in MaoViva.POSES:
		for vira: Quaternion in [Quaternion.IDENTITY, Quaternion(Vector3.RIGHT, 1.4), Quaternion(Vector3.UP, -1.2)]:
			viva.saltar(pose, vira)
			var palma := viva._osso.agora("palma")
			var ante := viva._osso.agora("ante")
			certo.append((palma * viva._osso.casa("ante")).distance_to(ante.origin) < 0.001)
			certo.append((ante.basis * Vector3.BACK).angle_to(MaoViva.COTOVELO - ante.origin) < 0.01)
	viva.free()
	return _certo(certo)

func test_um_desenho_por_mao_e_parada_nao_faz_conta() -> bool:
	var certo := []
	for casaco: bool in [false, true]:
		for calca: StringName in [&"", &"garra_de_escalada", &"luva_de_arqueiro", &"ima_de_cobre"]:
			var m := _mao(&"machado1", 1)
			m.agasalhar(casaco)
			m.calcar(calca)
			_passa(m, 120)
			var pecas := m._mao.find_children("*", "MeshInstance3D", true, false).filter(func(q: MeshInstance3D) -> bool: return q.mesh != null and q.is_visible_in_tree())
			certo.append(pecas.size() == 1 and pecas[0].layers == MaoDePerto.CAMADA and pecas[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			certo.append(m._mao.a_vista("manga") != casaco and m._mao.a_vista("casaco") == casaco)
			m._mao._osso._linhas[0] = Vector4(9, 9, 9, 9)
			_passa(m, 30)
			certo.append(m._mao._osso._linhas[0] == Vector4(9, 9, 9, 9))
			m.free()
	return _certo(certo)

func test_trocar_de_item_abre_e_fecha_os_dedos() -> bool:
	var m := _mao(&"espada_ferro")
	var fechado := m._mao._agora[1]
	m.equipar(&"assada")
	_passa(m, 60)
	var aberto := m._mao._agora[1]
	m.equipar(&"machado1")
	_passa(m, 1)
	var logo := m._mao._agora[1]
	_passa(m, 60)
	var certo := [aberto < fechado * 0.4, logo < fechado * 0.5, absf(m._mao._agora[1] - fechado) < 0.35]
	m.free()
	return _certo(certo, [fechado, aberto, logo])
