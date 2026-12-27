shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O modelo.gdshader pro celular: as faces são retas, então a luz contada no vértice dá quase na mesma e custa bem menos.
#include "res://scripts/mundo/luz_leve.gdshaderinc"

varying flat float claro;
uniform float ate_ela = 0.0;  // ver Malha.material_que_some

void vertex() {
	if (ate_ela > 0.0) {  // entre a lente e quem joga, num tubo de 1,1 m de raio: o triângulo inteiro se fecha
		vec3 meio = (MODELVIEW_MATRIX * vec4(UV, UV2.x, 1.0)).xyz;
		if (-meio.z < ate_ela && length(meio.xy + vec2(0.0, 0.25)) < 1.1) VERTEX = vec3(0.0);
	}
	claro = ceu_leve(MODEL_MATRIX[3].xyz);  // um claro só pro objeto inteiro, medido no pé
}

void fragment() {
	ALBEDO = pra_linear(COLOR.rgb);
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
