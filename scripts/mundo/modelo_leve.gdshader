shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O modelo.gdshader pro celular: as faces são retas, então a luz contada no vértice dá quase na mesma e custa bem menos.
#include "res://scripts/mundo/luz_leve.gdshaderinc"

varying flat float claro;

void vertex() {
	claro = ceu_leve(MODEL_MATRIX[3].xyz);  // um claro só pro objeto inteiro, medido no pé
}

void fragment() {
	ALBEDO = pra_linear(COLOR.rgb);
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
