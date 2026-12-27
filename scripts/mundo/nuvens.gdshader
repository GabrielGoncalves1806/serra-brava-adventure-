shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Nuvem de faces, sem transparência: no celular ela custa menos que o céu que tapa.
// Vem pra logo antes de onde a câmera acaba, na mesma direção, como no horizonte.gdshader, e fica atrás dele.

uniform vec3 neblina : source_color;
uniform vec3 sol;
uniform float claro = 1.0;   // 0 = noite
uniform float poente = 0.0;
uniform float ar = 0.1;      // quanto a névoa do lugar esconde o céu
uniform float fim = 400.0;

const vec3 EM_CIMA = vec3(0.98, 0.99, 1.0);
const vec3 EMBAIXO = vec3(0.60, 0.74, 0.86);
const vec3 BRASA_CIMA = vec3(1.0, 0.80, 0.62);
const vec3 BRASA_BAIXO = vec3(0.80, 0.42, 0.36);
const vec3 NOITE = vec3(0.10, 0.13, 0.22);

varying flat vec3 cor;

vec3 pra_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float luz = clamp(0.42 + 0.40 * n.y + 0.30 * dot(n, sol), 0.0, 1.0);
	vec3 dia = mix(mix(EMBAIXO, EM_CIMA, luz), mix(BRASA_BAIXO, BRASA_CIMA, luz), poente * 0.8);
	cor = pra_linear(mix(NOITE * (0.7 + 0.6 * luz), dia, claro));
	float alto = normalize(VERTEX).y;
	cor = mix(cor, neblina, max(ar, 0.55 * (1.0 - smoothstep(0.10, 0.40, alto))));
	float novo = fim * 0.992;
	if (-v.z > novo) {
		v *= novo / -v.z;
	}
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	ALBEDO = cor;
}
