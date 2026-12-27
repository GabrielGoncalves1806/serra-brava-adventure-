shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O musgo.gdshader pro celular: o mesmo desenho, com a luz contada no vértice.
#include "res://scripts/mundo/musgo.gdshaderinc"

void fragment() {
	vec4 m = musgo(COLOR);
	if (m.a < 0.5) discard;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = m.rgb;
#else
	ALBEDO = pow(m.rgb, vec3(2.2));
#endif
}
