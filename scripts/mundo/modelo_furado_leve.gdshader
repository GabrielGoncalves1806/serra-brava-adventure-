shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O modelo_leve.gdshader da árvore que está na frente de quem joga: abre um furo pontilhado em volta dele, em vez de virar vidro (Objetos._abrir_visao).
#include "res://scripts/mundo/luz_leve.gdshaderinc"

varying flat float claro;
uniform vec3 peito = vec3(0.0, -999.0, 0.0);  // de quem joga, no mundo
varying vec3 vista;
uniform vec3 lente = vec3(0.0, -999.0, 0.0);  // onde a câmera está, no mundo
varying flat vec3 ate_ele;
varying flat float dentro;  // 1 = a lente está dentro desta copa
varying float alto;

const float RAIO = 1.0;       // m, em volta do peito
const float COPA_EM_VOLTA = 1.55;  // m do tronco: com a lente mais perto que isto, ela está dentro da copa
const float PONTOS[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);

// Um círculo só, de beira macia, no que está entre a lente e quem joga. E a copa em que a lente entrou sai inteira: sobra o tronco.
bool fura(vec2 pixel, vec3 cor) {
	ivec2 q = ivec2(pixel) & ivec2(3);
	float ponto = PONTOS[q.x + q.y * 4];
	if (dentro > ponto && (cor.g >= cor.r * 0.98 || alto > 2.6)) {
		return true;
	}
	float t = dot(vista, ate_ele) / dot(ate_ele, ate_ele);
	if (t <= 0.0 || t >= 0.95) {
		return false;
	}
	return length((vista - ate_ele * t) * vec3(1.0, 0.75, 1.0)) / (t * RAIO) < 0.88 + 0.30 * ponto;
}

void vertex() {
	vista = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ate_ele = (VIEW_MATRIX * vec4(peito, 1.0)).xyz;
	alto = VERTEX.y;
	vec3 pe = MODEL_MATRIX[3].xyz;
	float acima = lente.y - pe.y;
	dentro = acima > 0.6 && acima < 6.6 ? 1.0 - smoothstep(COPA_EM_VOLTA, COPA_EM_VOLTA + 0.25, distance(lente.xz, pe.xz)) : 0.0;
	claro = ceu_leve(MODEL_MATRIX[3].xyz);  // um claro só pro objeto inteiro, medido no pé
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] < 0.5 && fura(FRAGCOORD.xy, COLOR.rgb)) {  // a sombra do sol é desenhada sem perspectiva: nela a árvore fica inteira
		discard;
	}
	ALBEDO = pra_linear(COLOR.rgb);
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
