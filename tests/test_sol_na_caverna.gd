extends RefCounted
# O sol não ilumina o que está fundo na rocha (tarefa D8). O que é fundo fica numa camada de desenho que ele não toca; tocha e fogo tocam.

const C := Vector3i(7, 0, 7)  # o chunk da sala, de 112 a 127

# Um chão alto (topo em y=40) com uma sala fechada embaixo, no meio de um chunk.
func _mundo() -> Mundo:
	var m := Mundo.new()
	for x in range(100, 140):
		for z in range(100, 140):
			for y in range(0, 41):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
	for x in range(114, 123):
		for z in range(114, 123):
			for y in range(25, 29):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
	return m

# Do pedaço C e uma coluna em volta.
func _tetos(m: Mundo) -> PackedByteArray:
	var mapa := PackedByteArray()
	for z in range(C.z * 16 - 1, C.z * 16 + 17):
		for x in range(C.x * 16 - 1, C.x * 16 + 17):
			var menor := 255
			for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				menor = mini(menor, maxi(m.altura(x + d.x, z + d.y) - 1, 0))
			mapa.append(menor)
	return mapa

func _vertices(malha: ArrayMesh) -> PackedVector3Array:
	return malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if malha != null else PackedVector3Array()

func test_as_faces_da_sala_vao_pra_malha_funda() -> bool:
	var m := _mundo()
	var c := C
	var todas := _vertices(MalhaChunk.construir(m, c)).size()
	var funda := Malha.new()
	var rasas := _vertices(MalhaChunk.construir(m, c, _tetos(m), funda))
	var fundas := _vertices(funda.fechar())
	var certo := rasas.size() + fundas.size() == todas and fundas.size() == 4 * (2 * 81 + 4 * 9 * 4)
	for v in fundas:
		certo = certo and v.y >= 25 and v.y <= 29
	# abriu um poço até a sala: o chão embaixo dele volta a pegar sol, e o canto da sala não
	for y in range(29, 41):
		m.definir_bloco(Vector3i(118, y, 118), Mundo.Bloco.AR)
	var depois := Malha.new()
	var claras := _vertices(MalhaChunk.construir(m, c, _tetos(m), depois))
	certo = certo and claras.has(Vector3(118, 25, 118)) and not claras.has(Vector3(114, 25, 114)) and _vertices(depois.fechar()).has(Vector3(114, 25, 114))
	if not certo:
		print("todas ", todas, ", rasas ", rasas.size(), ", fundas ", fundas.size())
	m.free()
	return certo

func _camadas(no: Node) -> Array:
	var tem := {}
	for g: GeometryInstance3D in no.find_children("*", "GeometryInstance3D", true, false):
		tem[g.layers] = true
	return tem.keys()

func test_o_que_entra_na_caverna_perde_o_sol_e_o_que_sai_ganha() -> bool:
	var m := _mundo()
	var certo := m.camada(Vector3(118.5, 25, 118.5)) == Mundo.SEM_SOL and m.camada(Vector3(105.5, 41, 105.5)) == 1
	var boneco := Boneco.new()
	boneco.montar()
	for vez in 2:
		m.sombrear(boneco, Vector3(118.5, 25, 118.5))
		certo = certo and _camadas(boneco) == [Mundo.SEM_SOL]
		m.sombrear(boneco, Vector3(105.5, 41, 105.5))
		certo = certo and _camadas(boneco) == [1]
	boneco.free()
	var bau := Estrutura.new()
	bau.configurar("bau", Vector3i(118, 25, 118))
	bau.fincar(m)
	certo = certo and _camadas(bau) == [Mundo.SEM_SOL]
	bau.free()
	m.free()
	return certo

func test_no_jogo_o_sol_nao_toca_a_camada_do_fundo_e_a_tocha_toca() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	for i in 2:  # o sinal sai antes do _process: com um só, dependia de como o teste anterior acabou
		await Engine.get_main_loop().process_frame
	p.visao.terminar()
	var fundas := 0
	for no: Node in p.visao.get_children():
		if no is MeshInstance3D and no.mesh != null and no.layers == Mundo.SEM_SOL:
			fundas += 1
	var certo := fundas > 20 and p._sol.light_cull_mask & Mundo.SEM_SOL == 0 and p._sol.light_cull_mask & 1 == 1 and p._sol.light_cull_mask & MaoDePerto.CAMADA != 0
	for luz: Light3D in p.jogador._tocha.find_children("*", "Light3D", true, false):
		certo = certo and luz.light_cull_mask & Mundo.SEM_SOL != 0
	# a mão da primeira pessoa também não pega sol lá embaixo
	var sala: Dictionary = Terreno.da(Jogo.semente).cavernas.salas[2][0]
	p.jogador._pular_pra(sala["pos"])
	p._process(0.0)
	certo = certo and p._sol.light_cull_mask & MaoDePerto.CAMADA == 0
	if not certo:
		print("malhas fundas: ", fundas, ", sol: ", p._sol.light_cull_mask)
	p.free()
	return certo
