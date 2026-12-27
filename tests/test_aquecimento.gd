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

# Atrás da tela de carregar: uma tinta por vez, com os quatro casos dela, e no fim passou por todas.
func test_uma_tinta_por_vez() -> bool:
	var a := Aquecimento.new()
	a.aos_poucos = true
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	var vistas := func() -> int: return a.get_children().filter(func(n: Node) -> bool: return n is GeometryInstance3D and n.visible).size()
	var certo := [vistas.call() == 0, a.quantas() == Aquecimento._tintas.size() + Aquecimento._em_monte.size() + 1]
	for k in Aquecimento.FICA + 5:
		a._process(0.016)
	certo.append(not a.is_queued_for_deletion())  # quem diz quando acabou é quem está mostrando
	for k in a.quantas():
		a.mostrar(k)
		certo.append(vistas.call() == (k + 1) * 4)
	a.free()
	return _deu(certo, "uma por vez")
