extends RefCounted
# As copas da mata e o furo na árvore da frente (J13).

func _pontos(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n

func test_tres_formatos_com_topo_claro_e_barriga_escura() -> bool:
	var certo := []
	for nome: String in ObjetoMundo.VARIANTES["arvore_mata"]:
		var m := Modelos.malha(nome)
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var alto := m.get_aabb().end.y
		var claro := 0.0
		var escuro := 1.0
		for i in v.size():
			if cor[i].g <= cor[i].r:  # tronco
				continue
			if n[i].y > 0.6 and v[i].y > alto - 1.0:
				claro = maxf(claro, cor[i].get_luminance())
			if n[i].y < -0.6:
				escuro = minf(escuro, cor[i].get_luminance())
		certo.append(claro > 0.42 and escuro < 0.36)
	var a := Modelos.malha("arvore_mata").get_aabb().size
	var b := Modelos.malha("arvore_mata_3").get_aabb().size
	return certo == [true, true, true] and b.y / b.x > a.y / a.x * 1.4

func test_a_mata_nao_ganhou_triangulo() -> bool:
	var certo := true
	for nome: String in Folhagem.DE_ONDE:
		certo = certo and _pontos(Modelos.malha(nome)) == _pontos(Modelos._juntar([[Folhagem.DE_ONDE[nome], Transform3D()]]))
	return certo

func test_o_furo_abre_e_fecha_sem_vidro() -> bool:
	var o := ObjetoMundo.new()
	o.configurar("arvore_mata", Vector3i(3, 40, 3))
	var corpo := o.get_child(0) as GeometryInstance3D
	var certo := [corpo.material_override == null]
	o.furar(true)
	certo.append(corpo.material_override == Malha.material_furado() and corpo.transparency == 0.0)
	o.furar(false)
	certo.append(corpo.material_override == null)
	o.free()
	return certo == [true, true, true]

func test_o_furo_existe_nas_duas_pinturas() -> bool:
	var certo := true
	for nome: String in ["modelo_furado", "modelo_furado_leve"]:
		var fonte := FileAccess.get_file_as_string("res://scripts/mundo/%s.gdshader" % nome)
		certo = certo and fonte.contains("discard") and not fonte.contains("ALPHA")
	var agua := ShaderMaterial.new()
	Pintura.usar(true, agua)
	certo = certo and Malha.material_furado().shader.resource_path.ends_with("modelo_furado_leve.gdshader")
	Pintura.usar(false, agua)
	certo = certo and Malha.material_furado().shader.resource_path.ends_with("modelo_furado.gdshader")
	for nome: String in ["modelo_furado", "modelo_furado_leve"]:  # shader que não compila não tem parâmetro nenhum
		var campos: Array = (load("res://scripts/mundo/%s.gdshader" % nome) as Shader).get_shader_uniform_list().map(func(d: Dictionary) -> String: return d["name"])
		certo = certo and campos.has("peito")
	return certo

# A copa sai inteira ou fica inteira: nada de pontilhar a tela toda. E na beira não pisca.
func test_com_a_camera_na_copa_ela_sai_inteira() -> bool:
	var o := ObjetoMundo.new()
	o.configurar("arvore_mata", Vector3i(3, 40, 3))
	var pe := o.position
	var certo := [o.dentro_da_copa(pe + Vector3(1.5, 3.4, 0), false), not o.dentro_da_copa(pe + Vector3(1.5, 1.6, 0), false), not o.dentro_da_copa(pe + Vector3(2.2, 3.4, 0), false),
		o.dentro_da_copa(pe + Vector3(2.2, 3.4, 0), true), not o.dentro_da_copa(pe + Vector3(2.5, 3.4, 0), true)]
	o.furar(true, true)
	var m := (o.get_child(0) as GeometryInstance3D).material_override as ShaderMaterial
	certo.append(m == Malha.material_sem_copa() and m.get_shader_parameter("sem_copa") == true and Malha.material_furado().get_shader_parameter("sem_copa") != true)
	o.furar(true)
	certo.append((o.get_child(0) as GeometryInstance3D).material_override == Malha.material_furado())
	o.free()
	if certo.has(false):
		print(certo)
	return not certo.has(false)

# Só a árvore entre a câmera e o peito: a que está nas costas dele fica inteira, mesmo perto.
func test_a_arvore_de_tras_nao_abre() -> bool:
	var pe := Vector3(3.5, 40, 3.5)
	var peito := Vector3(3.5, 41, 2.0)  # a 1,5 m do tronco
	var certo := [Objetos.tapa(pe, Vector3(3.5, 42, 6.5), peito), not Objetos.tapa(pe, Vector3(3.5, 42, -2.5), peito),
		not Objetos.tapa(pe, Vector3(8.0, 42, 1.0), Vector3(3.5, 41, 1.0)), Objetos.tapa(pe, Vector3(3.5, 42, -2.5), Vector3(3.5, 41, 3.0))]  # o último: ele dentro da copa
	if certo.has(false):
		print(certo)
	return not certo.has(false)
