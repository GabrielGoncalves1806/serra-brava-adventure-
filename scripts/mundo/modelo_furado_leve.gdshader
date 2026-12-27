shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O modelo_leve.gdshader da árvore que está na frente de quem joga: abre um furo pontilhado em volta dele, em vez de virar vidro (Objetos._abrir_visao).
#include "res://scripts/mundo/luz_leve.gdshaderinc"

varying flat float claro;
uniform vec3 peito = vec3(0.0, -999.0, 0.0);  // de quem joga, no mundo
varying vec3 vista;
varying flat vec3 ate_ele;

const float RAIO = 1.7;    // m, em volta do peito
const float NA_LENTE = 1.7;
const float PONTOS[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);

// O que está entre a lente e quem joga, num funil até ele, ou colado na lente. A beira é pontilhada.
bool fura(vec2 pixel) {
	ivec2 q = ivec2(pixel) & ivec2(3);
	float ponto = PONTOS[q.x + q.y * 4];
	float t = dot(vista, ate_ele) / dot(ate_ele, ate_ele);
	if (t <= 0.0 || t >= 0.95) {
		return false;
	}
	float r = length((vista - ate_ele * t) * vec3(1.0, 0.75, 1.0)) / (t * RAIO);
	return r < 0.70 + 0.45 * ponto || -vista.z < NA_LENTE * (0.55 + 0.45 * ponto);
}

void vertex() {
	vista = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ate_ele = (VIEW_MATRIX * vec4(peito, 1.0)).xyz;
	claro = ceu_leve(MODEL_MATRIX[3].xyz);  // um claro só pro objeto inteiro, medido no pé
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] < 0.5 && fura(FRAGCOORD.xy)) {  // a sombra do sol é desenhada sem perspectiva: nela a árvore fica inteira
		discard;
	}
	ALBEDO = pra_linear(COLOR.rgb);
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
