shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Runa que brilha na pedra selada. INSTANCE_CUSTOM: x = quando nasce, y = quanto dura, z = quanto sobe no fim; em segundos e metros. y negativo = fica acesa.

uniform float agora = 0.0;
uniform vec3 cor : source_color = vec3(0.35, 0.80, 1.0);

varying float vive;

void vertex() {
	vive = INSTANCE_CUSTOM.y < 0.0 ? 0.33 : clamp((agora - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.01), 0.0, 1.0);
	float cresce = mix(0.55, 1.0, smoothstep(0.0, 0.25, vive)) * (vive >= 1.0 ? 0.0 : 1.0);
	VERTEX *= cresce;
	VERTEX.y += INSTANCE_CUSTOM.z * smoothstep(0.45, 1.0, vive);
}

float risco(float d, float meio, float grosso) {
	return 1.0 - smoothstep(grosso * 0.5, grosso, abs(d - meio));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = abs(p);
	float beira = risco(max(q.x, q.y), 0.86, 0.07);
	float olho = risco(q.x * 0.72 + q.y * 1.25, 0.56, 0.08) + (1.0 - smoothstep(0.13, 0.19, length(p)));
	float raio = risco(q.x, 0.0, 0.06) * step(0.56, q.y) * step(q.y, 0.80);
	float luz = smoothstep(0.0, 0.12, vive) * (1.0 - smoothstep(0.35, 1.0, vive));
	ALBEDO = cor * (beira + olho + raio) * 1.7;
	ALPHA = clamp(beira + olho + raio, 0.0, 1.0) * luz;
}
