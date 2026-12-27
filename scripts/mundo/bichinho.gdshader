shader_type spatial;
render_mode cull_disabled, vertex_lighting, specular_disabled, shadows_disabled;
// A borboleta: a asa dobra em volta do corpo. Todas são um desenho só (MultiMesh): a cor da asa vem de cada uma, e o ângulo dela em INSTANCE_CUSTOM.x (rad).
#include "res://scripts/mundo/luz_leve.gdshaderinc"

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	float fora = abs(VERTEX.x);
	VERTEX = vec3(sign(VERTEX.x) * fora * cos(a), VERTEX.y + fora * sin(a), VERTEX.z);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = pra_linear(COLOR.rgb);
	EMISSION = pra_linear(COLOR.rgb) * 0.12;
}
