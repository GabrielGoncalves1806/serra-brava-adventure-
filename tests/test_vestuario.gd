extends RefCounted
# As quatro armaduras no boneco (tarefas L104 e L138): cada uma inteira, sem cabelo nem pele pelas costas do elmo, e sem furar nada em nenhuma pose.

const TODAS: Array[StringName] = [&"armadura_couro", &"armadura_ferro", &"armadura_ogro", &"armadura_escama"]
const DT := 1.0 / 60.0
const CABECA := AABB(Vector3(-.17, .02, -.16), Vector3(.34, .36, .32))

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _boneco(id: StringName, casaco := false, mao: StringName = &"espada_ferro", segunda: StringName = &"escudo_ferro") -> Boneco:
	var b := Boneco.new()
	b.montar()
	Engine.get_main_loop().root.add_child(b)
	b.equipar(mao, segunda)
	b.agasalhar(casaco)
	b.vestir({"armadura": id, "cintura": &"lampiao"} if id != &"" else {"cintura": &"lampiao"})
	return b

func _malhas(b: Boneco) -> Array:
	return b.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.is_visible_in_tree())

func _pontos(m: Mesh) -> PackedVector3Array:
	return m.get_faces() if m != null else PackedVector3Array()

func test_cada_uma_e_inteira_e_leve() -> bool:
	var nua := _boneco(&"")
	var de := _malhas(nua).size()
	nua.free()
	var certo := []
	for id in TODAS:
		var pecas := Vestuario.pecas(id)
		for junta: String in ["tronco", "cabeca", "ombreira_e", "ombreira_d", "ante_e", "ante_d", "coxa_e", "coxa_d", "canela_e", "canela_d"]:
			certo.append(pecas.has(junta))
		var tri := 0
		for junta: String in pecas:
			tri += _pontos(pecas[junta]["malha"]).size() / 3
		var b := _boneco(id)
		var desenhos: int = _malhas(b).reduce(func(n: int, m: MeshInstance3D) -> int: return n + m.mesh.get_surface_count(), 0)
		certo.append_array([tri < 3000, _malhas(b).size() == de + 2, desenhos <= de + 14])  # só as ombreiras são malha a mais; o metal brilha à parte
		b.free()
	return _certo(certo)

func test_volta_a_ser_o_de_antes() -> bool:
	var b := _boneco(&"")
	var era := _malhas(b).map(func(m: MeshInstance3D) -> PackedVector3Array: return m.mesh.get_faces())
	b.vestir({"armadura": &"armadura_ogro", "cintura": &"lampiao"})
	var mudou := _malhas(b).map(func(m: MeshInstance3D) -> PackedVector3Array: return m.mesh.get_faces()) != era
	b.vestir({"cintura": &"lampiao"})
	var voltou := _malhas(b).map(func(m: MeshInstance3D) -> PackedVector3Array: return m.mesh.get_faces()) == era
	b.free()
	return _certo([mudou, voltou])

# A cor do que se vê primeiro, olhando de `de` pra `dir`.
func _ve(m: ArrayMesh, de: Vector3, dir: Vector3) -> Variant:
	var perto := INF
	var cor: Variant = null
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p: Variant = Geometry3D.ray_intersects_triangle(de, dir, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
			if p != null and de.distance_to(p) < perto:
				perto = de.distance_to(p)
				cor = a[Mesh.ARRAY_COLOR][idx[t]]
	return cor

func test_de_costas_e_dos_lados_o_elmo_fecha() -> bool:
	var certo := []
	for id in TODAS:
		var b := _boneco(id)
		var m: ArrayMesh = (b.cabeca.get_child(0) as MeshInstance3D).mesh
		var gente := [Boneco.PELE, Boneco.SOMBRA, Boneco.CABELO].map(func(c: String) -> Color: return Color(c))
		for y: float in [.09, .15, .22, .29, .36]:
			for k: float in [-.15, -.09, -.03, .03, .09, .15]:
				for caso: Array in [[Vector3(k, y, -2), Vector3(0, 0, 1)], [Vector3(2, y, -absf(k)), Vector3(-1, 0, 0)], [Vector3(-2, y, -absf(k)), Vector3(1, 0, 0)]]:
					var cor: Variant = _ve(m, caso[0], caso[1])
					if cor != null and gente.any(func(g: Color) -> bool: return g.is_equal_approx(cor)):
						print("   ", id, ": aparece gente em ", caso[0])
						certo.append(false)
		# e de frente se vê o rosto
		certo.append((_ve(m, Vector3(.13, .1, 2), Vector3(0, 0, -1)) as Color).is_equal_approx(Color(Boneco.PELE)))
		b.free()
	return _certo(certo)

# Passa por todas as poses e chama `olha` em cada quadro.
func _posar(b: Boneco, olha: Callable) -> void:
	b.luta = Golpe.new(null)
	b.rola = Rolamento.new(null)
	b.defende = Escudo.new(null)
	for k in 220:
		b.animar(DT, k > 40, k > 100, 0.0, k > 170 and k < 200)
		olha.call("anda")
	for k in 40:
		b.animar(DT, false, false, 1.0 - fposmod(k / 20.0, 1.0))
		olha.call("cava")
	for jeito in Golpe.Jeito.size():
		b.luta.jeito = jeito as Golpe.Jeito
		b.luta.numero += 1
		for k in 28:
			b.luta.p = minf(1.0, k / 26.0)
			b.animar(DT, false, false, 0.0)
			olha.call("golpe %d" % jeito)
	b.defende.erguido = true
	for k in 50:
		b.animar(DT, k > 25, false, 0.0)
		olha.call("defende")
	b.defende.erguido = false
	b.defesa.abre = 1.0
	for k in 20:
		b.animar(DT / 10.0, false, false, 0.0)
		olha.call("abre a guarda")
	# puxa e solta o arco: pra frente, pro alto e pro chão (tarefa L110)
	b.arco = Arco.new(null)
	for sobe: float in [0.0, 0.7, -0.6]:
		b.arco._rumo = Vector3(0, sobe, 1).normalized()
		b.arco.flecha = &"flecha"
		for k in 70:
			b.arco.puxada = minf(1.0, (k + 1) / 54.0)
			b.animar(DT, false, false, 0.0)
			olha.call("puxa o arco")
		b.arco.puxada = 0.0
		b.arco.solto = 0.0
		b.arco.numero += 1
		for k in 40:
			b.arco.solto += DT
			b.animar(DT, k > 30, false, 0.0)
			olha.call("solta o arco")
	b.arco = null
	b.rola.numero += 1
	for k in 40:
		b.animar(DT, true, false, 0.0)
		olha.call("rola")

func test_ombreira_nao_entra_na_cabeca() -> bool:
	var ruins := {}
	for id in TODAS:
		for arma: StringName in [&"espada_ferro", &"lanca", &"machado4"]:
			var b := _boneco(id, false, arma)
			_posar(b, func(pose: String) -> void:
				if pose == "rola":  # encolhido, o queixo afunda no pelo do ombro
					return
				var na_cabeca := b.cabeca.transform.affine_inverse()
				for m: MeshInstance3D in b.vestes._ombreiras:
					var onde := na_cabeca * m.transform
					for p in _pontos(m.mesh):
						var q := onde * p
						if CABECA.has_point(q):
							var fundo := minf(minf(CABECA.end.x - absf(q.x), q.y - CABECA.position.y), CABECA.end.z - absf(q.z))
							if fundo > .01:  # menos que isso fica dentro da chapa do elmo
								ruins["%s %s %s" % [id, arma, pose]] = snappedf(fundo, .001))
			b.free()
	return _certo([ruins.is_empty()], ruins)

# A braçadeira e o punho do casaco ficam atrás da chapa do escudo, erguido ou no braço.
func test_braco_nao_fura_o_escudo() -> bool:
	var ruins := {}
	for id in TODAS:
		for escudo: StringName in [&"escudo_madeira", &"escudo_ferro"]:
			var b := _boneco(id, false, &"espada_ferro", escudo)
			var frente := b.na_esquerda.mesh.get_aabb().end.z
			var pecas: PackedVector3Array = _pontos(Vestuario.pecas(id)["ante_e"]["malha"])
			_posar(b, func(pose: String) -> void:
				var no_escudo := b.na_esquerda.global_transform.affine_inverse() * b.cotovelos[0].global_transform
				for p in pecas:
					var q := no_escudo * p
					if q.z > frente * .6 and absf(q.x) < .2 and q.y > .1 and q.y < .6:
						ruins["%s %s %s" % [id, escudo, pose]] = snappedf(q.z - frente, .001))
			b.free()
	return _certo([ruins.is_empty()], ruins)

# O lampião da cintura, de armadura, não entra na aba da coxa nem na couraça.
func test_lampiao_por_fora_da_armadura() -> bool:
	var ruins := {}
	for id in TODAS:
		var b := _boneco(id, true)
		_posar(b, func(pose: String) -> void:
			var meio := b.cinto._coisa.global_transform * Vector3(0, .2, 0)
			for caso: Array in [[b.pernas[0], AABB(Vector3(-.085, -.3, -.13), Vector3(.2, .32, .26))], [b.tronco, AABB(Vector3(-.262, .015, -.19), Vector3(.524, .5, .38))]]:
				if pose != "rola" and (caso[1] as AABB).has_point((caso[0] as Node3D).global_transform.affine_inverse() * meio):
					ruins["%s %s em %s" % [id, pose, "coxa" if caso[0] == b.pernas[0] else "tronco"]] = true
			if (b.cinto._coisa.global_transform * Vector3(0, 0, 0)).y < 0.0:
				ruins["%s %s no chão" % [id, pose]] = true)
		b.free()
	return _certo([ruins.is_empty()], ruins.keys())

func test_na_cama_ela_sai_e_volta() -> bool:
	var b := _boneco(&"armadura_ferro", true)
	b.animar(DT, false, false, 0.0)
	var vestido := (b.cabeca.get_child(0) as MeshInstance3D).mesh
	b.deitado = true
	b.animar(DT, false, false, 0.0)
	var certo := [(b.cabeca.get_child(0) as MeshInstance3D).mesh != vestido, b.vestes._ombreiras.all(func(m: MeshInstance3D) -> bool: return m.mesh == null), not b.agasalho.visible]
	b.vestir({"armadura": &"armadura_ogro"})  # mexeu na mochila deitado
	certo.append(b.vestes._ombreiras[0].mesh == null)
	b.deitado = false
	b.animar(DT, false, false, 0.0)
	b.vestir({"armadura": &"armadura_ferro"})
	certo.append_array([(b.cabeca.get_child(0) as MeshInstance3D).mesh == vestido, b.vestes._ombreiras[0].mesh != null, b.agasalho.visible])
	b.free()
	return _certo(certo)

func test_no_jogo_no_retrato_e_no_corpo_de_quem_desmaiou() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	var j := p.jogador
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"armadura_ogro", "n": 1}
	j.inventario.slots[3] = {"id": &"madeira", "n": 10}
	Eventos.inventario_mudou.emit()
	p.mochila.abrir()
	var certo := [j.boneco.vestes.id == &"armadura_ogro", p.mochila._retrato._boneco.vestes.id == &"armadura_ogro"]
	p.mochila.fechar()
	j.renascer()
	certo.append(Jogo.caidos.lista[0]._boneco.vestes.id == &"colete_ogro" and j.boneco.vestes.id == &"colete_ogro")  # fechou a mochila: a inteira de antes virou as três
	Jogo.caidos.carregar(JSON.parse_string(JSON.stringify(Jogo.caidos.salvar())))
	certo.append(Jogo.caidos.lista[0]._boneco.vestes.id == &"colete_ogro")
	j.inventario.slots[Inventario.ARMADURA] = null
	Eventos.inventario_mudou.emit()
	certo.append(j.boneco.vestes.id == &"")
	j.boneco.vestir({"armadura": &"armadura_de_outro_jogo"})
	certo.append(j.boneco.vestes.id == &"")
	p.free()
	Jogo.pausar(false)
	return _certo(certo)

# Na 1ª pessoa se vê a braçadeira, nas duas mãos, com a manga de sempre atrás dela (tarefa L106).
func test_na_primeira_pessoa_aparece_a_bracadeira() -> bool:
	var certo := []
	for casaco: bool in [false, true]:
		var m := MaoDePerto.new()
		m.agasalhar(casaco)
		certo.append(m._chapa.mesh == null and m._mao.a_vista("gola") == casaco)
		for id in TODAS:
			m.vestir(id)
			certo.append_array([m._chapa.mesh == Vestuario.pecas(id)["ante_d"]["malha"], not m._mao.a_vista("gola"), m._mao.a_vista("casaco") == casaco, m._mao.a_vista("manga") != casaco, m._chapa.get_parent() == m._mao.ante])
			# nem passa da mão, nem deixa buraco até a manga
			var onde := Transform3D(Basis.IDENTITY, MaoDePerto.ONDE_O_PULSO) * m._chapa.transform * m._chapa.mesh.get_aabb()
			certo.append(onde.position.z > .05 and onde.end.z > .26 and onde.end.z < .5)
		certo.append(m._chapa.layers == MaoDePerto.CAMADA and m._chapa.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		m.vestir(&"")
		certo.append(m._chapa.mesh == null and m._mao.a_vista("gola") == casaco)
		m.free()
	return _certo(certo)
