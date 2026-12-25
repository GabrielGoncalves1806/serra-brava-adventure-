shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O modelo.gdshader pro celular: as faces são retas, então a luz contada no vértice dá quase na mesma e custa bem menos.
#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

varying float claro;

void vertex() {
	claro = ceu((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	ALBEDO = pra_linear(COLOR.rgb);
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
