extends RefCounted
class_name Pintura
# Troca os shaders do chão, dos modelos, do mato e da água entre os do PC e os de celular. Os materiais são os mesmos.

const DESENHO := "res://assets/chao_leve.png"

static func usar(leve: bool, agua: ShaderMaterial) -> void:
	for par: Array in [[MalhaChunk.material_chao(), "chao"], [MalhaChunk.material_chao(false), "chao_liso" if leve else "chao"], [Malha.material(), "modelo"], [Malha.material_polido(), "modelo"], [Malha.material_que_some(), "modelo"], [Malha.material_vivo(), "modelo_vivo"], [Malha.material_furado(), "modelo_furado"], [Malha.material_sem_copa(), "modelo_furado"], [Bloquinho.material(), "bloquinho"], [Relva.material(), "relva"], [agua, "agua"]]:
		var m: ShaderMaterial = par[0]
		m.shader = load("res://scripts/mundo/%s%s.gdshader" % [par[1], "_leve" if leve else ""])
		if par[1] in ["chao", "chao_liso", "agua"]:  # o desenho é o mesmo nas duas pinturas
			m.set_shader_parameter("camadas", load(DESENHO))
