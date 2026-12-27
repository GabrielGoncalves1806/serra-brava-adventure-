extends RefCounted
# A bica da ravina (tarefa T7): no celular ela tem um desenho só dela, no PC é a água do jogo, trocar a qualidade no meio do jogo troca na hora, e a poça não passa da beira da pedra.

func _mundo() -> Mundo:
	var mundo := Mundo.new()
	var blocos := PackedByteArray()
	blocos.resize(Mundo.AREA * 9)
	blocos.fill(Mundo.Bloco.PEDRA)
	blocos.resize(Mundo.CASA)
	mundo.iniciar(blocos)
	return mundo

func test_a_poca_nao_passa_da_beira() -> bool:
	var mundo := _mundo()
	for z in range(98, 103):   # ela cai num degrau de um bloco: na frente, o chão é mais baixo
		mundo.definir_bloco(Vector3i(101, 8, z), Mundo.Bloco.AR)
	mundo.definir_bloco(Vector3i(100, 9, 101), Mundo.Bloco.PEDRA)   # e de um lado tem pedra
	var bica := BicaDaRavina.new()
	bica.montar(mundo, {"boca": Vector3i(100, 30, 100), "pra": Vector3i.RIGHT}, ShaderMaterial.new())
	var fora := 0
	var pontos: PackedVector3Array = bica._poca.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in pontos:
		var p := bica.position + v
		var na_pedra := p.z > 101.0 and p.x > 100.0 and p.x < 101.0
		fora += 1 if p.x > 101.0 or na_pedra else 0
	bica.free()
	mundo.free()
	if fora > 0 or pontos.is_empty():
		push_error("%d de %d pontos da poça fora do degrau" % [fora, pontos.size()])
	return fora == 0 and not pontos.is_empty()

func test_cada_modo_com_o_seu_desenho() -> bool:
	var mundo := _mundo()
	var agua := ShaderMaterial.new()
	var antes: int = Opcoes.pegar("qualidade")
	var bica := BicaDaRavina.new()
	Opcoes.mudar("qualidade", Qualidade.LEVE)
	bica.montar(mundo, {"boca": Vector3i(100, 30, 100), "pra": Vector3i.RIGHT}, agua)
	var dela := bica._fio.material_override as ShaderMaterial
	var certo := [dela != agua and dela.shader.resource_path.ends_with("bica_leve.gdshader"), absf(float(dela.get_shader_parameter("pe")) - 9.0) < 0.01]
	Opcoes.mudar("qualidade", Qualidade.ALTA)
	Eventos.qualidade_mudou.emit()
	certo.append(bica._fio.material_override == agua and bica._poca.material_override == agua)
	Opcoes.mudar("qualidade", Qualidade.LEVE)
	Eventos.qualidade_mudou.emit()
	certo.append(bica._fio.material_override == dela)
	mundo.definir_bloco(Vector3i(100, 15, 100), Mundo.Bloco.PEDRA)   # puseram um bloco no caminho: a espuma vai pra cima dele
	bica._medir()
	certo.append(absf(float(dela.get_shader_parameter("pe")) - 16.0) < 0.01)
	Opcoes.mudar("qualidade", antes)
	Eventos.qualidade_mudou.emit()
	bica.free()
	mundo.free()
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
