extends RefCounted
# A cor da água (J11): o raso, o brejo e o que o celular pode gastar com ela.

func _fonte(nome: String) -> String:
	return FileAccess.get_file_as_string("res://scripts/mundo/%s.gdshader" % nome)

func test_a_agua_sabe_o_bioma() -> bool:
	var m := Mundo.new()
	var agua := ShaderMaterial.new()
	agua.shader = load("res://scripts/mundo/agua.gdshader")
	MapaDaLuz.new().montar(m, agua)
	m.free()
	return agua.get_shader_parameter("tintas") is Texture2D

# A conta do shader, com as cores de VisaoMundo.TINTAS: só o pântano é brejo.
func test_so_o_pantano_e_brejo() -> bool:
	var certo := true
	for b: int in VisaoMundo.TINTAS:
		var t: Color = VisaoMundo.TINTAS[b] * 0.5
		var quente := (t.r - t.b) * 2.0
		var brejo := smoothstep(0.10, 0.28, quente) * (1.0 - smoothstep(0.40, 0.60, quente))
		certo = certo and (brejo > 0.95 if b == Terreno.Bioma.PANTANO else brejo < 0.05)
	for nome: String in ["agua", "agua_leve"]:
		certo = certo and _fonte(nome).contains("smoothstep(0.10, 0.28, quente) * (1.0 - smoothstep(0.40, 0.60, quente))")
	return certo

func test_no_celular_a_agua_le_o_mesmo_tanto() -> bool:
	var ponto := _fonte("agua_leve").get_slice("void fragment()", 1)
	return ponto.count("texture(") == 2 and ponto.count("textureLod(") == 0 and ponto.count("terra(") == 4

# Shader que não compila não tem parâmetro nenhum, e sem janela ninguém vê.
func test_as_duas_aguas_compilam() -> bool:
	var certo := true
	for nome: String in ["agua", "agua_leve"]:
		var campos: Array = (load("res://scripts/mundo/%s.gdshader" % nome) as Shader).get_shader_uniform_list().map(func(d: Dictionary) -> String: return d["name"])
		certo = certo and campos.has("tintas") and _fonte(nome).contains("estreita")  # no rio, sem a faixa rasa
	return certo
