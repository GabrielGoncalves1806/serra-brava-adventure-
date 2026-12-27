extends RefCounted
# O chão do celular em duas tintas (tarefa J22): a completa só vai no pedaço que tem o que só ela sabe pintar.

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _tinta(blocos: Dictionary) -> Material:
	var m := Mundo.new()
	for x in 6:
		for z in 6:
			m.definir_bloco(Vector3i(x, 3, z), Mundo.Bloco.GRAMA)
	for p: Vector3i in blocos:
		m.definir_bloco(p, blocos[p])
	var mesh := MalhaChunk.construir(m, Vector3i.ZERO)
	var tinta := mesh.surface_get_material(0)
	m.free()
	return tinta

func test_cada_pedaco_leva_a_sua() -> bool:
	var certo := [MalhaChunk.material_chao() != MalhaChunk.material_chao(false)]
	for id: int in [Mundo.Bloco.TERRA, Mundo.Bloco.PEDRA, Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, Mundo.Bloco.COBRE, Mundo.Bloco.LAMA, Mundo.Bloco.RUINA, Mundo.Bloco.AREIA, Mundo.Bloco.QUEIMADA]:
		certo.append(_tinta({Vector3i(2, 4, 2): id}) == MalhaChunk.material_chao(false))
	for id: int in [Mundo.Bloco.NEVE, Mundo.Bloco.GELO, Mundo.Bloco.BRASA, Mundo.Bloco.TERRA_VERMELHA]:
		certo.append(_tinta({Vector3i(2, 4, 2): id}) == MalhaChunk.material_chao())
	return _deu(certo, "bloco")

# Meio bloco e degrau levam a cor do bloco de que são feitos.
func test_a_forma_vale_pelo_material() -> bool:
	var certo := []
	for id in range(Formas.DE, 256):
		var raro := Formas.material(id) in MalhaChunk.RAROS
		certo.append(MalhaChunk.tem_raro(PackedByteArray([0, 3, id]), PackedByteArray()) == raro)
	return _deu([not certo.has(false)], "forma")

# Na serra a neve e a grama por cima da pedra são só desenho: o bloco não diz.
func test_a_serra_leva_a_completa() -> bool:
	return _deu([MalhaChunk.tem_raro(PackedByteArray([3, 3]), PackedByteArray([128, 128 + 40])), not MalhaChunk.tem_raro(PackedByteArray([3, 3]), PackedByteArray())], "serra")

# As duas recebem tudo que o mundo manda, nas duas pinturas; no PC a pintura é uma só.
func test_as_duas_recebem_o_mesmo() -> bool:
	var agua := ShaderMaterial.new()
	var certo := []
	Pintura.usar(true, agua)
	certo.append_array([_arquivo(true) == "chao_leve.gdshader", _arquivo(false) == "chao_liso_leve.gdshader"])
	for tinta: ShaderMaterial in MalhaChunk.tintas_do_chao():
		certo.append(tinta.get_shader_parameter("camadas") != null)
	Pintura.usar(false, agua)
	certo.append_array([_arquivo(true) == "chao.gdshader", _arquivo(false) == "chao.gdshader"])
	var luz := MapaDaLuz.new()
	luz.montar(Mundo.new(), agua)
	for campo: String in ["alturas", "alturas_perto", "tintas", "faixas"]:
		certo.append(MalhaChunk.material_chao().get_shader_parameter(campo) == MalhaChunk.material_chao(false).get_shader_parameter(campo) and MalhaChunk.material_chao(false).get_shader_parameter(campo) != null)
	return _deu(certo, "tintas")

# O miolo é um arquivo só, e os números dele são os do jogo.
func test_o_miolo_e_um_so() -> bool:
	var miolo := FileAccess.get_file_as_string("res://scripts/mundo/chao_leve.gdshaderinc")
	var certo := [not miolo.contains(">= ABERTO"), not miolo.contains("& 15"), miolo.contains("#ifdef RARO")]
	for nome: String in ["chao_leve", "chao_liso_leve"]:
		var fonte := FileAccess.get_file_as_string("res://scripts/mundo/%s.gdshader" % nome)
		certo.append_array([fonte.contains("chao_leve.gdshaderinc"), fonte.contains("const int ABERTO = %d;" % MalhaChunk.ABERTO), fonte.contains("#define RARO") == (nome == "chao_leve")])
		var campos: Array = (load("res://scripts/mundo/%s.gdshader" % nome) as Shader).get_shader_uniform_list().map(func(d: Dictionary) -> String: return d["name"])
		certo.append_array([campos.has("camadas"), campos.has("alturas_perto"), campos.has("dia") == (nome == "chao_leve")])   # compila
	return _deu(certo, "miolo")

func _arquivo(raro: bool) -> String:
	return MalhaChunk.material_chao(raro).shader.resource_path.get_file()
