extends RefCounted
# De barco, o lado submerso da margem não aparece pela água rasa, e de cima o fundo do raso continua à vista (tarefa O17).

const OLHO := 1.6  # m: do olho até a água, sentado no barco

# Quanto do que está embaixo ainda se vê, de 0 a 1, na conta do shader.
func _deixa_ver(altura: float, longe: float) -> float:
	var achou := RegEx.create_from_string("const vec2 DE_RASPAO = vec2\\(([0-9.]+), ([0-9.]+)\\);").search(FileAccess.get_file_as_string("res://scripts/mundo/agua.gdshader"))
	if achou == null:
		return 1.0
	return smoothstep(float(achou.get_string(1)), float(achou.get_string(2)), altura / Vector2(altura, longe).length())

func test_de_barco_nao_e_de_cima_sim() -> bool:
	var tem := [_deixa_ver(OLHO, 8.0), _deixa_ver(OLHO, 4.5), _deixa_ver(2.6, 2.5), _deixa_ver(2.6, 0.5)]
	var certo: bool = tem[0] == 0.0 and tem[1] < 0.25 and tem[2] > 0.95 and tem[3] == 1.0
	if not certo:
		print("de barco a 8 e a 4,5 m, da margem a 2,5 m e aos pés: ", tem)
	return certo

# Quem não compila passa calado nos testes sem janela.
func test_a_tinta_compila() -> bool:
	var agua: Shader = load("res://scripts/mundo/agua.gdshader")
	return agua.get_shader_uniform_list().size() >= 3
