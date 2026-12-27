shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
// Fumaça em bolotas (Bolota): quem dá a cor é a partícula, e cada face pega luz conforme olha pra cima.

uniform float perto = 1.5;
uniform float encolhe = 1.0;

varying flat float luz;
varying flat float some;

void vertex() {
	float d = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	some = smoothstep(perto * 0.3, perto, d);
	VERTEX *= mix(encolhe, 1.0, smoothstep(perto, perto * 5.0, d));
	luz = 0.92 + 0.24 * normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	vec3 cor = COLOR.rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	cor = pow(cor, vec3(1.0 / 2.2));  // as cores da fumaça estão em luz linear: no OpenGL ela saía quase preta
#endif
	ALBEDO = min(cor * luz, vec3(1.0));
	ALPHA = COLOR.a * some;
}
