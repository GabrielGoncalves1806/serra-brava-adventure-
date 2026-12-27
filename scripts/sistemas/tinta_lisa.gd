extends ShaderMaterial
class_name TintaLisa
# A cor chapada dos efeitos, sem luz: "!" do golpe, rastro da espada, clarão de quem apanha, pó, sombra do que se vai pôr. Muda só a cor e as chaves, e o shader é um: no OpenGL cada material diferente é mais um preparo (ver Aquecimento).

var albedo_color: Color:
	set(cor):
		albedo_color = cor
		set_shader_parameter("cor", cor)

# chaves: as do shader que não estão no padrão dele. {"do_vertice": true}
func _init(cor := Color.WHITE, chaves := {}) -> void:
	shader = load("res://scripts/sistemas/lisa.gdshader")
	albedo_color = cor
	for chave: String in chaves:
		set_shader_parameter(chave, chaves[chave])
