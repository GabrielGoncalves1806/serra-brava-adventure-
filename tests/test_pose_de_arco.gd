extends RefCounted
# O corpo puxando o arco (tarefa L110): a mão vai na corda, a flecha passa do lado do rosto, e depois do tiro o braço volta pro lugar.

const DT := 1.0 / 60.0
const ARMADURAS: Array[StringName] = [&"", &"armadura_couro", &"armadura_ferro", &"armadura_ogro", &"armadura_escama"]
const CABECA := AABB(Vector3(-.17, .02, -.16), Vector3(.34, .36, .32))
const TRONCO := AABB(Vector3(-.21, .06, -.12), Vector3(.42, .5, .24))

func _boneco(armadura: StringName, segunda: StringName = &"") -> Boneco:
	var b := Boneco.new()
	b.montar()
	Engine.get_main_loop().root.add_child(b)
	b.equipar(&"arco", segunda)
	if armadura != &"":
		b.vestir({"armadura": armadura})
	b.arco = Arco.new(null)
	return b

func _puxar(b: Boneco, sobe: float, quanto := 1.0, quadros := 80) -> void:
	b.arco._rumo = Vector3(0, sobe, 1).normalized()
	b.arco.flecha = &"flecha"
	for k in quadros:
		b.arco.puxada = minf(quanto, (k + 1) / 54.0)
		b.animar(DT, false, false, 0.0)

func _soltar(b: Boneco) -> void:
	b.arco.puxada = 0.0
	b.arco.solto = 0.0
	b.arco.numero += 1

func _andar(b: Boneco, segundos: float) -> void:
	for k in int(segundos / DT):
		b.arco.solto += DT
		b.animar(DT, false, false, 0.0)

func test_a_mao_vai_na_corda() -> bool:
	var certo := true
	for sobe: float in [0.0, 0.7, -0.6]:
		for quanto: float in [0.3, 1.0]:
			var b := _boneco(&"")
			_puxar(b, sobe, quanto)
			var na_corda := b.corda.global_transform * Corda.no(quanto)
			var longe := na_corda.distance_to(b._maos[0].global_position)
			var no_cabo := (b.corda.global_transform * Corda.no()).distance_to(b.mao.global_position)
			if longe > 0.07 or not b.corda.visible or b.ferramenta.visible or no_cabo > 0.4:
				print("mirando ", sobe, ", força ", quanto, ": a mão ficou a ", longe, " m da corda")
				certo = false
			b.free()
	return certo

# A flecha, da corda à ponta, não atravessa a cabeça nem o peito, com nenhuma armadura.
func test_a_flecha_passa_do_lado_do_rosto() -> bool:
	var certo := true
	for armadura in ARMADURAS:
		for sobe: float in [0.0, 0.7, -0.6]:
			var b := _boneco(armadura)
			_puxar(b, sobe)
			var f: Transform3D = b.corda._flecha.global_transform
			for i in 17:
				var p := f * Vector3(0, i / 16.0 * Flecha.TAMANHO, 0)
				if CABECA.has_point(b.cabeca.global_transform.affine_inverse() * p) or TRONCO.has_point(b.tronco.global_transform.affine_inverse() * p):
					print(armadura, " mirando ", sobe, ": a flecha entra no corpo a ", i / 16.0)
					certo = false
			var pra := f.basis.y.normalized()
			if rad_to_deg(pra.angle_to(b.arco.rumo())) > 9.0:
				print(armadura, " mirando ", sobe, ": a flecha aponta ", rad_to_deg(pra.angle_to(b.arco.rumo())), " graus fora")
				certo = false
			b.free()
	return certo

func test_depois_do_tiro_o_braco_volta() -> bool:
	var b := _boneco(&"")
	_andar(b, 1.0)
	b.arco.solto = INF
	_andar(b, 1.0)
	var era := [b.bracos[0].quaternion, b.bracos[1].quaternion, b.mao.quaternion, b.tronco.quaternion]
	_puxar(b, 0.4)
	_soltar(b)
	_andar(b, 2.0)
	var agora := [b.bracos[0].quaternion, b.bracos[1].quaternion, b.mao.quaternion, b.tronco.quaternion]
	var certo := not b.corda.visible and b.ferramenta.visible
	for i in 4:
		if era[i].angle_to(agora[i]) > 0.05:
			print("a parte ", i, " ficou ", era[i].angle_to(agora[i]), " rad torta")
			certo = false
	b.free()
	return certo

# A tocha some da mão da corda e volta; o escudo fica no braço.
func test_o_que_esta_na_segunda_mao() -> bool:
	var certo := true
	for caso: Array in [[&"tocha", false], [&"escudo_madeira", true]]:
		var b := _boneco(&"", caso[0])
		_puxar(b, 0.0)
		var puxando := b.na_esquerda.visible
		_soltar(b)
		_andar(b, 2.0)
		if puxando != caso[1] or not b.na_esquerda.visible:
			print(caso[0], ": puxando ", puxando, ", depois ", b.na_esquerda.visible)
			certo = false
		b.free()
	return certo

func test_na_primeira_pessoa_as_duas_maos_aparecem_e_somem() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	var j := p.jogador
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.inventario.slots[0] = {"id": &"arco", "n": 1}
	j.inventario.slots[1] = {"id": &"flecha", "n": 3}
	j.selecionar(0)
	for i in 30:
		await Engine.get_main_loop().process_frame
	var certo := [not j.esquerda.visible]
	Input.action_press("quebrar")
	for i in 70:
		await Engine.get_main_loop().process_frame
	var mao: Vector3 = j.esquerda._braco.position * Vector3(-1, 1, 1)
	certo.append_array([j.esquerda.visible, j.de_perto._corda.visible, not j.de_perto._item.visible, mao.distance_to(j.de_perto.no_da_corda()) < 0.06, j.camera_rig.camera.fov < float(Opcoes.pegar("campo_visao"))])
	Input.action_release("quebrar")
	for i in 90:
		await Engine.get_main_loop().process_frame
	certo.append_array([not j.esquerda.visible, not j.de_perto._corda.visible, j.de_perto._item.visible, is_equal_approx(j.camera_rig.camera.fov, float(Opcoes.pegar("campo_visao")))])
	p.free()
	if certo.has(false):
		print(certo)
	return not certo.has(false)
