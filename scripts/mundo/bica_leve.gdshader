shader_type spatial;
render_mode vertex_lighting, specular_disabled, shadows_disabled;
// A queda da BicaDaRavina no celular: riscos que descem, cada coluna na sua pressa, e espuma no pé. O desenho da água do jogo é de água deitada: numa fita estreita vira mancha parada.

uniform vec3 boca;      // de onde ela cai
uniform vec3 de_lado;   // pra que lado se contam as colunas
uniform float pe;       // y de onde ela bate
const vec3 AGUA = vec3(0.30, 0.64, 0.67);   // o raso do agua_leve
const vec3 FUNDA = vec3(0.22, 0.52, 0.65);
const vec3 CLARA = vec3(0.60, 0.84, 0.87);
const vec3 ESPUMA = vec3(0.88, 0.94, 0.98);
const float COLUNAS = 10.0;   // por metro

varying vec3 onde;

float sorte(ivec2 p) {
	uint n = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

void vertex() {
	onde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int coluna = int(floor(dot(onde - boca, de_lado) * COLUNAS)) + 64;
	float s = sorte(ivec2(coluna, 5));
	float n = (onde.y + TIME * (3.0 + 2.0 * s)) / (0.9 + s) + s * 9.0;   // subir na conta é descer na tela
	float qual = sorte(ivec2(coluna, int(floor(n))));
	float f = fract(n);
	vec3 cor = AGUA;
	cor = mix(cor, FUNDA, step(qual, 0.38) * step(f, 0.85));
	cor = mix(cor, CLARA, step(0.66, qual) * step(f, 0.35 + 0.4 * s));
	cor = mix(cor, ESPUMA, step(onde.y - pe, 0.18 + 0.55 * sorte(ivec2(coluna, int(TIME * 7.0)))));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = cor;
#else
	ALBEDO = pow(cor, vec3(2.2));
#endif
}
