extends RefCounted
# As nuvens e a fumaça em bolotas (J12).

func _pontos(m: Mesh) -> PackedVector3Array:
	return m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func test_a_bolota_tem_vinte_faces_viradas_pra_fora() -> bool:
	var faces := Bolota.faces()
	var certo := faces.size() == 20
	for t: Array in faces:
		var normal: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
		certo = certo and normal.dot(t[0] + t[1] + t[2]) > 0.0
	return certo and Bolota.malha() == Bolota.malha()

# Antes eram 70 e 48 triângulos por bola.
func test_a_fumaca_ficou_mais_leve_e_some_de_perto() -> bool:
	var f := Fogo.da_fogueira()
	f.fumaca_de_longe()
	var certo := []
	for p: CPUParticles3D in f.find_children("*", "CPUParticles3D", true, false):
		if p.mesh is BoxMesh:  # a faísca
			continue
		var mat := p.material_override as ShaderMaterial
		certo.append(_pontos(p.mesh).size() == 60 and mat.get_shader_parameter("perto") >= 1.0)
		if mat.get_shader_parameter("perto") >= 4.0:  # a coluna: colado nela, no máximo uns 60 cm
			certo.append(1.9 * p.scale_amount_max * mat.get_shader_parameter("encolhe") < 0.75)
	f.free()
	return certo == [true, true, true]

func test_as_nuvens_sao_um_desenho_so_e_leve() -> bool:
	var n := Nuvens.new()
	var pontos := _pontos(n.mesh)
	var certo := n.mesh.get_surface_count() == 1 and pontos.size() / 3 <= 1300 and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var baixo := INF
	for p in pontos:
		baixo = minf(baixo, p.y / Vector2(p.x, p.z).length())
	certo = certo and baixo > 0.12  # nenhuma desce até o mar
	if not certo:
		print("triângulos: ", pontos.size() / 3, "  a mais baixa: ", baixo)
	n.free()
	return certo

func test_na_mata_e_na_nevasca_a_nevoa_esconde_o_ceu() -> bool:
	var n := Nuvens.new()
	var mat := n.mesh.surface_get_material(0) as ShaderMaterial
	var ar := func(nevoa: float) -> float:
		n.mostrar(Color.WHITE, 1.0, 0.0, Vector3.UP, nevoa, 400.0, Vector3.ZERO)
		return mat.get_shader_parameter("ar")
	var certo: bool = ar.call(Clima.AR[Terreno.Bioma.MATA]["ate"]) > 0.75 and ar.call(Clima.NEVANDO["ate"]) > 0.6 and ar.call(Clima.AR[Terreno.Bioma.CAMPO]["ate"]) < 0.15
	n.free()
	return certo
