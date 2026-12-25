shader_type spatial;
render_mode cull_disabled;
// Capim e flor: balançam com o vento, que passa pela ilha em ondas, e somem encolhendo de longe.

uniform sampler2D tintas : filter_linear, repeat_disable, hint_default_white;  // a mesma do chão
const float LADO = 256.0;  // Mundo.TAM.x
const float ALTURA = 0.4;
const float FORCA = 0.085;
const vec2 VENTO = vec2(0.86, 0.5);
uniform float encolhe_ate = 80.0;  // começa a encolher um pouco antes

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float GAMA = 1.0;  // no OpenGL a conta de luz é em sRGB
#else
const float GAMA = 2.2;
#endif

varying vec3 tinta;

void vertex() {
	vec3 pe = MODEL_MATRIX[3].xyz;
	tinta = textureLod(tintas, pe.xz / LADO, 0.0).rgb * 2.0;
	float onda = dot(pe.xz, VENTO);
	float sopro = 0.45 + 0.55 * sin(TIME * 1.3 - onda * 0.35) + 0.30 * sin(TIME * 3.4 + pe.x * 1.9 + pe.z * 2.7);
	float ponta = min(VERTEX.y / ALTURA, 1.3);  // o junco é bem mais alto que o capim
	vec3 empurra = vec3(VENTO.x, 0.0, VENTO.y) * sopro * ponta * ponta * FORCA;
	VERTEX *= 1.0 - smoothstep(encolhe_ate * 0.6875, encolhe_ate, distance(pe, CAMERA_POSITION_WORLD));
	VERTEX += (inverse(MODEL_MATRIX) * vec4(empurra, 0.0)).xyz;
	// virada pra cima, a folha pega a mesma luz do chão e não fica preta do lado da sombra
	NORMAL = normalize(mix(NORMAL, (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.7));
}

void fragment() {
	ALBEDO = pow(COLOR.rgb * tinta, vec3(GAMA));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
