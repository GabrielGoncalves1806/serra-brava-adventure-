shader_type spatial;
render_mode cull_disabled, specular_disabled;
// A folha que cai no bosque de outono. A conta é toda aqui: cada uma desce, vagueia e rodopia sozinha, numa caixa que acompanha quem joga, e o processador não faz nada por quadro.

const vec3 CAIXA = vec3(40.0, 15.0, 40.0);
const float ABAIXO = 4.0;  // quanto da caixa fica abaixo do pé de quem joga
const vec2 VENTO = vec2(0.86, 0.5);
uniform float forca = 1.0;  // 0 = nenhuma: some encolhendo

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float GAMA = 1.0;
#else
const float GAMA = 2.2;
#endif

mat3 gira(vec3 eixo, float a) {
	float c = cos(a);
	float s = sin(a);
	vec3 t = (1.0 - c) * eixo;
	return mat3(vec3(t.x * eixo.x + c, t.x * eixo.y + s * eixo.z, t.x * eixo.z - s * eixo.y),
		vec3(t.x * eixo.y - s * eixo.z, t.y * eixo.y + c, t.y * eixo.z + s * eixo.x),
		vec3(t.x * eixo.z + s * eixo.y, t.y * eixo.z - s * eixo.x, t.z * eixo.z + c));
}

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec4 s = INSTANCE_CUSTOM;
	float cai = TIME * (0.55 + 0.50 * s.w);
	float vaivem = TIME * (0.9 + 0.6 * s.x) + s.z * 40.0;
	vec3 p = s.xyz * CAIXA;
	p.y -= cai - 0.10 * sin(vaivem * 2.0);
	p.xz += VENTO * cai * 0.55 + vec2(sin(vaivem), cos(vaivem * 0.8)) * 0.55;
	p = mod(p - centro + vec3(CAIXA.x * 0.5, ABAIXO, CAIXA.z * 0.5), CAIXA) - vec3(CAIXA.x * 0.5, ABAIXO, CAIXA.z * 0.5);
	float na_beira = smoothstep(0.0, 3.0, CAIXA.x * 0.5 - max(abs(p.x), abs(p.z))) * smoothstep(0.0, 1.5, p.y + ABAIXO) * smoothstep(0.0, 2.0, CAIXA.y - ABAIXO - p.y);
	vec3 eixo = normalize(vec3(s.y - 0.5, 0.35, s.x - 0.5));
	VERTEX = gira(eixo, vaivem * 1.6) * VERTEX * (0.8 + 0.6 * s.y) * na_beira * forca + p;
	NORMAL = vec3(0.0, 1.0, 0.0);  // dos dois lados a mesma luz: folha é fina, e o sol passa
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(GAMA));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.12;
}
