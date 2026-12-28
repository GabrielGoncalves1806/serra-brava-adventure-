extends RefCounted
# O fosco e o polido do mesmo modelo são um desenho só (tarefa J28): o que brilha vai marcado na transparência da cor, e o que acende continua à parte.

const DOIS_ACABAMENTOS := ["bau", "espada_ferro", "picareta4", "minerio_ferro", "veio_cobre", "engrenagem", "oficina", "peixe_lua", "pote_vagalume", "gerador"]

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

# Quantos triângulos: [foscos, polidos, acesos].
func _conta(m: ArrayMesh) -> Array:
	var n := [0, 0, 0]
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(cores.size()))  # o Molde não tem índice
		for t in range(0, idx.size(), 3):
			n[2 if m.surface_get_material(s) == Malha.material_aceso() else int(Malha.brilha(cores[idx[t]]))] += 1
	return n

# A mesma conta, direto do arquivo.
func _do_arquivo(nome: String) -> Array:
	var n := [0, 0, 0]
	var cena: Node = load("res://assets/modelos/%s.glb" % nome).instantiate()
	for peca: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		for s in peca.mesh.get_surface_count():
			var mat: BaseMaterial3D = peca.mesh.surface_get_material(s)
			n[2 if mat.emission_enabled else int(mat.roughness < 0.6)] += peca.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	cena.free()
	return n

func _desenhos(m: ArrayMesh) -> int:
	return m.get_surface_count()

func test_um_desenho_so_sem_perder_o_brilho_de_nenhuma_face() -> bool:
	var ruins := []
	for nome: String in DOIS_ACABAMENTOS:
		var m := Modelos.malha(nome)
		var tem := _do_arquivo(nome)
		if tem[1] == 0 or _conta(m) != tem or _desenhos(m) != 1 + int(tem[2] > 0) or m.surface_get_material(0) != Malha.material():
			ruins.append("%s: %s no arquivo, %s na malha, %d desenhos" % [nome, tem, _conta(m), _desenhos(m)])
	return _certo([ruins.is_empty()], ruins)

func test_a_peca_solta_e_a_versao_de_longe_tambem() -> bool:
	var certo := []
	var pecas := Modelos.partes("veste_ferro")
	for nome: String in pecas:
		certo.append(_desenhos(pecas[nome]["malha"]) == 1)
	certo.append(_conta(pecas["tronco"]["malha"])[1] > 0)
	var longe := Modelos.rala(Modelos.malha("bau"))
	certo.append_array([_desenhos(longe) == 1, _conta(longe)[0] > 0, _conta(longe)[1] > 0])
	return _certo(certo)

# A moldura da tábua é de ferro ou de ouro: brilha, e a madeira não. O bicho dourado brilha inteiro.
func test_o_trofeu_guarda_a_moldura() -> bool:
	var certo := []
	for id: String in ["trofeu_ogro", "trofeu_lobo", Trofeus.PEIXES[0]]:
		var m := Trofeus.malha(StringName(id))
		var n := _conta(m)
		certo.append(n[0] > 0 and n[1] > 0 and _desenhos(m) == 1 + int(n[2] > 0))
	return _certo(certo)

# O que nunca foi polido não pode ganhar brilho, e a cor de quem brilha é a mesma.
func test_so_a_marca_muda() -> bool:
	var certo := []
	for nome: String in ["pedra", "arvore", "cerca", "arbusto"]:
		certo.append(_conta(Modelos.malha(nome))[1] == 0)
	for id: StringName in [&"janela", &"vidro", &"telha", &"porta"]:  # a janela usa a cor do chão, com o número da camada na transparência
		certo.append(_conta(Modelos.item(id))[1] == 0)
	var fosca := Malha.new()
	var polida := Malha.new()
	fosca.triangulo(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Color("#8a5a2b"))
	polida.triangulo(Vector3.ZERO, Vector3.UP, Vector3.BACK, Color("#a3abb2"))
	var arr := Malha.num_so(fosca, polida, Malha.new()).surface_get_arrays(0)
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	certo.append_array([cores.size() == 6, not Malha.brilha(cores[0]), Malha.brilha(cores[3])])
	certo.append(Color(cores[3], 1.0).is_equal_approx(Color("#a3abb2")) and cores[0].is_equal_approx(Color("#8a5a2b")))
	certo.append((load("res://scripts/mundo/modelo.gdshader") as Shader).code.contains("COLOR.a"))  # quem lê a marca
	return _certo(certo)
