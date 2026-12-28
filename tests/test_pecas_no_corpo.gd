extends RefCounted
# Capacete, colete e calça de armaduras diferentes no mesmo corpo (tarefa L153): cada junta veste a peça dela, sem tira de pano na cintura nem elmo dentro da mochila; e a peça solta.

const DT := 1.0 / 60.0
const JUNTAS := {"capacete": ["cabeca"], "armadura": ["tronco", "ante_e", "ante_d"], "calca": ["coxa_e", "coxa_d", "canela_e", "canela_d"]}
const NADA := ""

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _roupa(capacete: String, colete: String, calca: String) -> Dictionary:
	var d := {}
	for par: Array in [["capacete", "capacete_", capacete], ["armadura", "colete_", colete], ["calca", "calca_", calca]]:
		if par[2] != NADA:
			d[par[0]] = StringName(par[1] + par[2])
	return d

func _boneco() -> Boneco:
	var b := Boneco.new()
	b.montar()
	Engine.get_main_loop().root.add_child(b)
	b.animar(DT, false, false, 0.0)
	return b

func _malha(b: Boneco, junta: String) -> ArrayMesh:
	return ((b.vestes._juntas[junta] as Node3D).get_child(0) as MeshInstance3D).mesh

# As 64: cada junta é a mesma malha do conjunto inteiro dela, que test_vestuario já olhou em toda pose.
func test_cada_junta_veste_a_peca_dela() -> bool:
	var b := _boneco()
	var inteira := {}
	for qual: String in Armadura.CONJUNTOS:
		b.vestir({"armadura": StringName("armadura_" + qual)})
		inteira[qual] = {"ombreira": b.vestes._ombreiras[0].mesh.get_faces()}
		for junta: String in b.vestes._juntas:
			inteira[qual][junta] = _malha(b, junta).get_faces()
	var ruins := []
	for c: String in Armadura.CONJUNTOS:
		for t: String in Armadura.CONJUNTOS:
			for k: String in Armadura.CONJUNTOS:
				b.vestir(_roupa(c, t, k))
				for par: Array in [["capacete", c], ["armadura", t], ["calca", k]]:
					for junta: String in JUNTAS[par[0]]:
						if _malha(b, junta).get_faces() != inteira[par[1]][junta]:
							ruins.append([c, t, k, junta])
				if b.vestes._ombreiras[0].mesh.get_faces() != inteira[t]["ombreira"] or b.vestes.id != StringName("colete_" + t):
					ruins.append([c, t, k, "ombreira"])
	b.free()
	return _certo([ruins.is_empty()], ruins.slice(0, 5))

# A cor do que se vê primeiro, de `de` pra `dir`, em todas as malhas do corpo.
func _ve(b: Boneco, de: Vector3, dir: Vector3) -> Variant:
	var perto := INF
	var cor: Variant = null
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var volta := m.global_transform.affine_inverse()
		var o := volta * de
		var d := volta.basis * dir
		if not m.get_aabb().grow(.001).intersects_ray(o, d):
			continue
		for s in m.mesh.get_surface_count():
			var a := (m.mesh as ArrayMesh).surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				var p: Variant = Geometry3D.ray_intersects_triangle(o, d, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
				if p != null and o.distance_to(p) < perto:
					perto = o.distance_to(p)
					cor = a[Mesh.ARRAY_COLOR][idx[t]]
	return cor

# Entre o cinto e a saia não aparece a calça de pano, com colete de qualquer armadura ou sem nenhum, com casaco e sem.
func test_a_cintura_fecha() -> bool:
	var ruins := []
	var pano := [Boneco.CALCA, Boneco.CALCA2].map(func(c: String) -> Color: return Color(c))
	var b := _boneco()
	for casaco: bool in [false, true]:
		for t: String in Armadura.CONJUNTOS + [NADA]:
			for k: String in Armadura.CONJUNTOS:
				b.agasalhar(casaco)
				b.vestir(_roupa(NADA, t, k))
				for y: float in [.84, .865, .885, .91, .94]:
					for x: float in [-.17, -.11, .11, .17]:
						for lado: float in [2.0, -2.0]:
							var cor: Variant = _ve(b, Vector3(x, y, lado), Vector3(0, 0, -signf(lado)))
							if cor != null and pano.any(func(q: Color) -> bool: return q.is_equal_approx(cor)):
								ruins.append([casaco, t, k, x, y, lado])
	b.free()
	return _certo([ruins.is_empty()], ruins.slice(0, 5))

# Sem colete, ou com o de outra, o elmo não entra no rolo da mochilinha mais que no conjunto dele, que ele aprovou.
func test_o_elmo_nao_entra_na_mochila() -> bool:
	var ruins := {}
	var b := _boneco()
	for c: String in Armadura.CONJUNTOS:
		var no_dele := 0.0
		for t: String in [c] + Armadura.CONJUNTOS + [NADA]:
			b.vestir(_roupa(c, t, NADA))
			var rolo := AABB(Vector3(-.22, .555, -.255), Vector3(.44, .11, .13))
			rolo.position.z -= Vestuario.RECUO
			var visto := false
			for v in _malha(b, "tronco").get_faces():
				visto = visto or absf(v.z - rolo.position.z) < .001 and v.y > .56
			if not visto:
				ruins["%s %s: o rolo não recuou" % [c, t]] = true
			var onde := b.tronco.global_transform.affine_inverse() * b.cabeca.global_transform
			var fundo := 0.0
			for v in _malha(b, "cabeca").get_faces():
				var q := onde * v
				if rolo.has_point(q):
					fundo = maxf(fundo, minf(rolo.end.z - q.z, rolo.end.y - q.y))
			no_dele = fundo if no_dele == 0.0 else no_dele
			if fundo > no_dele + .001 or fundo > .035:
				ruins["%s %s" % [c, t]] = snappedf(fundo, .001)
	b.free()
	return _certo([ruins.is_empty()], ruins)

func test_a_peca_solta_tem_desenho_e_icone() -> bool:
	var ruins := []
	for qual: String in Armadura.CONJUNTOS:
		for id in Armadura.as_tres(qual):
			var m := Modelos.item(id)
			var caixa := m.get_aabb()
			if absf(caixa.position.y) > .001 or caixa.size.y < .2 or caixa.size.y > 1.1 or m.get_faces().size() / 3 > 2500 or m != Modelos.item(id):
				ruins.append([id, caixa, m.get_faces().size() / 3])
			if Dados.icone(id) == null:
				ruins.append([id, "sem ícone"])
	return _certo([ruins.is_empty()], ruins)

# As três peças viajam pro outro aparelho, e o amigo aparece com as mesmas.
func test_o_amigo_aparece_com_as_mesmas() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	var j := p.jogador
	for par: Array in [[Inventario.CABECA, &"capacete_ogro"], [Inventario.ARMADURA, &"colete_ferro"], [Inventario.CALCA, &"calca_couro"]]:
		j.inventario.slots[par[0]] = {"id": par[1], "n": 1}
	Eventos.inventario_mudou.emit()
	var a := Amigo.new()
	a.montar(Jogo.mundo)
	p.add_child(a)
	a.vestir_como(JSON.parse_string(JSON.stringify(Amigo.vestido_de(j))))
	var certo := [a.boneco.vestes.id == &"colete_ferro"]
	for junta: String in ["cabeca", "tronco", "ante_d", "coxa_e", "canela_d"]:
		certo.append(_malha(a.boneco, junta) == _malha(j.boneco, junta) and _malha(j.boneco, junta) != null)
	p.free()
	Jogo.pausar(false)
	return _certo(certo)

# O acessório olha só a peça que está embaixo dele: de colete o chapéu continua inteiro, e a bota especial alarga com a calça.
func test_o_acessorio_se_ajeita_por_cima_de_cada_peca() -> bool:
	var b := _boneco()
	var com := func(roupa: Dictionary) -> void: b.vestir(roupa.merged({"acessorio1": &"chapeu_de_pena", "acessorio2": &"bota_de_mola"}))
	var aba := func() -> bool: return (b.enfeites._nos[&"chapeu_de_pena"]["cabeca"] as Node3D).visible
	var larga := func() -> float: return (b.enfeites._nos[&"bota_de_mola"]["mola_e"].get_parent() as Node3D).scale.x if b.enfeites._nos[&"bota_de_mola"]["mola_e"].get_parent() is MeshInstance3D else (b.enfeites._nos[&"bota_de_mola"]["canela_e"] as Node3D).scale.x
	com.call({})
	var certo := [aba.call(), is_equal_approx(larga.call(), 1.0)]
	com.call(_roupa(NADA, "ferro", NADA))
	certo.append_array([aba.call(), is_equal_approx(larga.call(), 1.0)])
	com.call(_roupa(NADA, NADA, "ferro"))
	certo.append_array([aba.call(), larga.call() > 1.1])
	com.call({"armadura": &"armadura_ferro"})  # a inteira de antes cobre a cabeça: só a pena
	certo.append_array([not aba.call(), larga.call() > 1.1])
	b.free()
	return _certo(certo)

# O lampião da cintura fica por fora da saia de quem veste só a calça, andando e correndo.
func test_o_lampiao_por_fora_da_calca_sozinha() -> bool:
	var ruins := {}
	var b := _boneco()
	for k: String in Armadura.CONJUNTOS:
		for casaco: bool in [false, true]:
			b.agasalhar(casaco)
			b.vestir(_roupa(NADA, NADA, k).merged({"cintura": &"lampiao"}))
			for q in 200:
				b.animar(DT, q > 30, q > 110, 0.0)
				var meio := b.cinto._coisa.global_transform * Vector3(0, .2, 0)
				if AABB(Vector3(-.085, -.3, -.13), Vector3(.2, .32, .26)).has_point(b.pernas[0].global_transform.affine_inverse() * meio):
					ruins["%s %s" % [k, casaco]] = q
	b.free()
	return _certo([ruins.is_empty()], ruins)
