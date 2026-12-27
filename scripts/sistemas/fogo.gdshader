shader_type spatial;
render_mode unshaded, shadows_disabled;
// Chama low poly: balança mais na ponta e vai do amarelo ao vermelho conforme sobe.

const float ALTURA = 0.78;
const vec3 AMARELO = vec3(1.0, 0.80, 0.28);
const vec3 LARANJA = vec3(1.0, 0.36, 0.05);
const vec3 VERMELHO = vec3(0.80, 0.09, 0.02);

uniform float mexe = 1.0; // menor com o fogo reduzido nas opções
varying float sobe;
varying float faceta;

void vertex() {
	float fase = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.0, 2.3));
	sobe = VERTEX.y / ALTURA;
	float ponta = sobe * sobe;
	faceta = 0.86 + 0.22 * NORMAL.x + 0.10 * NORMAL.z;
	float estica = 1.0 + mexe * (0.13 * sin(TIME * 8.0 + VERTEX.x * 9.0 + fase) + 0.07 * sin(TIME * 13.0 + VERTEX.z * 11.0));
	VERTEX.x += mexe * ponta * 0.11 * sin(TIME * 5.0 + VERTEX.y * 6.0 + fase);
	VERTEX.z += mexe * ponta * 0.09 * sin(TIME * 6.3 + VERTEX.y * 5.0 + fase * 1.7);
	VERTEX.y *= mix(1.0, estica, sobe);
}

void fragment() {
	vec3 cor = sobe < 0.4 ? mix(AMARELO, LARANJA, sobe / 0.4) : mix(LARANJA, VERMELHO, (sobe - 0.4) / 0.6);
	ALBEDO = cor * faceta * 1.9;
}
