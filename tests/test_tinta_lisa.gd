extends RefCounted
# Uma tinta lisa só (tarefa J26): os efeitos sem luz dividem o mesmo shader, e com ele o preparo.

func _chaves(m: TintaLisa) -> Array:
	return ["do_vertice", "vertice_srgb", "so_a_frente", "por_cima"].map(func(c: String) -> Variant: return m.get_shader_parameter(c))

func test_todos_dividem_o_mesmo_shader() -> bool:
	var escama := PontoDeEscama.new(null)
	var sombra := Sombra.new()
	var construcao := Construcao.new()
	BrilhoRaro._fazer()
	var facho := BrilhoRaro._peca(BrilhoRaro._facho, Color.WHITE, 0.5)
	var tintas: Array = [MarcaDeGolpe.tintas()[0], MarcaDeGolpe.tintas()[1], Rastro.tinta(), Animal.branco(), ParedeQueSopra.tinta_do_po(),
		escama._luz_de_dentro, sombra._tinta, construcao._tinta, facho.material_override]
	var certo := tintas.map(func(m: Material) -> bool: return m is TintaLisa and m.shader == (tintas[0] as ShaderMaterial).shader)
	for no: Node in [escama, sombra, construcao, facho]:
		no.free()
	if certo.has(false):
		print(certo)
	return not certo.has(false)

# null = o que o shader já traz: a cor não vem do vértice, só a frente aparece, e a parede tapa.
func test_cada_um_com_as_suas_chaves() -> bool:
	var certo := [
		_chaves(MarcaDeGolpe.tintas()[0]) == [null, null, null, true], MarcaDeGolpe.tintas()[0].render_priority == 10,
		_chaves(Rastro.tinta()) == [true, null, false, null],
		_chaves(Animal.branco()) == [null, null, null, null],
		_chaves(ParedeQueSopra.tinta_do_po()) == [true, true, null, null],
	]
	var m := TintaLisa.new(Color.RED)
	certo.append(m.get_shader_parameter("cor") == Color.RED)
	m.albedo_color = Color(0.2, 0.4, 0.6, 0.5)  # quem muda a cor no meio do jogo muda a do shader
	certo.append(m.get_shader_parameter("cor") == Color(0.2, 0.4, 0.6, 0.5) and m.albedo_color == Color(0.2, 0.4, 0.6, 0.5))
	if certo.has(false):
		print(certo)
	return not certo.has(false)
