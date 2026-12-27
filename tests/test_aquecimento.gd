extends RefCounted
# Os efeitos de luta se preparam antes da luta (tarefa J20).

# Shader próprio que não precisa estar na lista: já aparece quando a partida abre, ou é de coisa parada que se vê de longe, e não de golpe.
const DE_FORA := ["facho.gdshader", "fio.gdshader"]

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# O que faz o motor preparar outro desenho: o shader ou, no material padrão, o jeito dele. Cor e aspereza não contam.
func _jeito(m: Material) -> String:
	if m is ShaderMaterial:
		return (m as ShaderMaterial).shader.resource_path.get_file()
	var p := m as StandardMaterial3D
	return "padrão %s" % [[p.shading_mode, p.transparency, p.no_depth_test, p.cull_mode, p.vertex_color_use_as_albedo, p.vertex_color_is_srgb, p.emission_enabled, p.billboard_mode]]

func _tem() -> Array:
	Aquecimento.colher()
	return (Aquecimento._tintas + Aquecimento._em_monte).map(_jeito)

func test_todo_efeito_de_luta_esta_na_lista() -> bool:
	var tem := _tem()
	var certo := []
	var escama := PontoDeEscama.new(null)
	certo.append(tem.has(_jeito(escama._luz_de_dentro)))
	escama.free()
	for tinta: Material in [MarcaDeGolpe.tintas()[0], MarcaDeGolpe.tintas()[1], Sapo.tinta_da_lingua(), Rastro.tinta(), Animal.branco(), PontoFraco.tinta_do_clarao(), Lascas.fofo(), ParedeQueSopra.tinta_do_po(), Malha.material(), Malha.material_vivo()]:
		certo.append(tem.has(_jeito(tinta)))
	certo.append(tem.has(_jeito(LagoDaRavina.pele())))
	var fogueira := Fogo.da_fogueira()
	for no in fogueira.get_children().filter(func(n: Node) -> bool: return n is GeometryInstance3D):
		certo.append(tem.has(_jeito(no.material_override if no.material_override != null else no.mesh.surface_get_material(0))))
	fogueira.free()
	for shader: String in ["marca_no_chao.gdshader", "sopro_de_fogo.gdshader", "bolota.gdshader", "selo.gdshader", "fogo.gdshader"]:
		certo.append(tem.has(shader))
	return _deu(certo, str(tem))

# A tinta que está no mundo, mesmo fora da vista da câmera, também se prepara, uma de cada jeito; e o mundo volta inteiro, sem mostrar o que já estava escondido.
func test_colhe_as_do_mundo() -> bool:
	var mundo := Node3D.new()
	var agua := ShaderMaterial.new()
	agua.shader = load("res://scripts/mundo/agua.gdshader")
	for k in 3:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.material_override = agua if k < 2 else Malha.material_vivo()
		m.visible = k != 1
		mundo.add_child(m)
	var a := Aquecimento.new()
	var grupos := a.colher_do_mundo(mundo)
	var certo := [a._do_mundo.size() == 1 and a._do_mundo[0] == agua, a._do_mundo_em_monte.is_empty()]
	certo.append(grupos.size() == 2 and grupos.all(func(g: Array) -> bool: return g.size() == 1 and g[0].visible))
	certo.append(_tem().has("horizonte.gdshader"))
	certo.append(_tem().has(_jeito(Malha.material_furado())) and _tem().has(_jeito(VerdeDaRavina.material_do_musgo())) and _tem().has(_jeito(Malha.material_aceso())))
	a.aos_poucos = true
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	certo.append(a._grupos[0][0].material_override != agua and a._grupos.any(func(g: Array) -> bool: return g[0].material_override == agua))  # vai, mas não na frente
	a.free()
	mundo.free()
	return _deu(certo, "do mundo")

# Duas tintas do mesmo jeito são um preparo só: a segunda não ocupa quadro.
func test_sem_repetida() -> bool:
	Aquecimento.colher()
	var certo := []
	for lista: Array in [Aquecimento._tintas, Aquecimento._em_monte]:
		var jeitos := lista.map(func(t: Material) -> String: return Aquecimento.jeito(t))
		certo.append(jeitos.all(func(j: String) -> bool: return j != "" and jeitos.count(j) == 1))
	return _deu(certo, "repetida")

# Shader novo em sistemas/ entra na lista, ou alguém diz aqui por que não.
func test_shader_novo_nao_passa_batido() -> bool:
	var tem := _tem()
	var faltam := Array(DirAccess.get_files_at("res://scripts/sistemas")).filter(func(a: String) -> bool: return a.ends_with(".gdshader") and not tem.has(a) and not a in DE_FORA)
	if not faltam.is_empty():
		print("fora do Aquecimento: ", faltam)
	return faltam.is_empty()

# Cada tinta uma vez por caso de luz, tudo miúdo, e em poucos quadros some.
func test_aparece_e_some() -> bool:
	var a := Aquecimento.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	var letras := a.get_children().filter(func(n: Node) -> bool: return n is Label3D)
	var pecas := a.get_children().filter(func(n: Node) -> bool: return n is GeometryInstance3D and not n is Label3D)
	var vezes := {}
	for g: GeometryInstance3D in pecas:
		vezes.get_or_add(g.material_override, {})["%s %d" % [g.position, g.layers]] = true
	var certo := [pecas.size() == (Aquecimento._tintas.size() + Aquecimento._em_monte.size()) * 4]
	certo.append(vezes.values().all(func(casos: Dictionary) -> bool: return casos.size() == 4))
	certo.append(pecas.all(func(g: GeometryInstance3D) -> bool: return g.get_aabb().size.length() < 0.01))
	certo.append(letras.size() == 4 and letras.all(func(l: Label3D) -> bool: return l.billboard == BaseMaterial3D.BILLBOARD_ENABLED))
	certo.append(not a.is_queued_for_deletion())
	for k in Aquecimento.FICA + 1:
		a._process(0.016)
	certo.append(a.is_queued_for_deletion())
	certo.append(not Aquecimento.precisa())  # sem janela, a partida nem chama
	return _deu(certo, "aparece e some")

# Atrás da tela de carregar: uma tinta por vez, o primeiro caso de luz dela num quadro e os outros três no seguinte, e no fim passou por todas.
func test_uma_tinta_por_vez() -> bool:
	var a := Aquecimento.new()
	a.aos_poucos = true
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	var vistas := func() -> int: return a.get_children().filter(func(n: Node) -> bool: return n is GeometryInstance3D and n.visible).size()
	var certo := [vistas.call() == 0, a.quantas() == (Aquecimento._tintas.size() + Aquecimento._em_monte.size() + 1) * 2]
	for k in Aquecimento.FICA + 5:
		a._process(0.016)
	certo.append(not a.is_queued_for_deletion())  # quem diz quando acabou é quem está mostrando
	for k in a.quantas():
		a.mostrar(k)
		certo.append(vistas.call() == k / 2 * 4 + (1 if k % 2 == 0 else 4))
	a.free()
	return _deu(certo, "uma por vez")
