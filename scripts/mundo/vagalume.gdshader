shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// O vagalume: um ponto de luz que olha sempre pra câmera, com um halo pequeno. Todos são um desenho só. INSTANCE_CUSTOM.x = quanto está aceso, de 0 a 1.
#include "res://scripts/mundo/luz_leve.gdshaderinc"
varying flat float aceso;

void vertex() {
	aceso = INSTANCE_CUSTOM.x;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float miolo = 1.0 - smoothstep(0.10, 0.22, r);
	float halo = pow(max(0.0, 1.0 - r), 2.5) * 0.5;
	ALBEDO = pra_linear(COLOR.rgb) * (miolo * 1.6 + halo) * aceso;
}
