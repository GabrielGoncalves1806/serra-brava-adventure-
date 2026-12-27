shader_type spatial;
#include "res://scripts/mundo/musgo.gdshaderinc"

void fragment() {
	vec4 m = musgo(COLOR);
	if (m.a < 0.5) discard;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = m.rgb;
#else
	ALBEDO = pow(m.rgb, vec3(2.2));
#endif
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
