shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O modelo_vivo.gdshader pro celular, como o modelo_leve é o do modelo.
// O brilho para em 1: passar disso é o que faz o halo, que aqui não existe, e a cor viraria branco.
#include "res://scripts/mundo/luz_leve.gdshaderinc"
#include "res://scripts/mundo/ossos.gdshaderinc"

uniform float fogo = 0.0;
uniform float pisca = 0.0;   // 1 = acabou de levar uma
uniform float brasa = 0.0;
varying flat float claro;
varying flat float sobe;

void vertex() {
	dobrar(CUSTOM0, VERTEX, NORMAL);
	claro = ceu_leve(MODEL_MATRIX[3].xyz);
	sobe = UV.y > 0.0 ? brasa * (1.0 - smoothstep(fogo - 0.05, fogo + 0.12, UV.y)) * (0.55 + 0.45 * smoothstep(fogo - 0.45, fogo, UV.y)) : 0.0;
}

void fragment() {
	ALBEDO = pra_linear(COLOR.rgb);
	EMISSION = pra_linear(COLOR.rgb) * min(UV.x, 1.0) * (1.1 + brasa) + pra_linear(vec3(1.0, 0.46, 0.1)) * sobe * 1.5 + vec3(1.0, 0.92, 0.75) * pisca * 0.5;
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
