shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_add;
// O brilho do minério visto através da pedra: um losango que pulsa, sempre de frente pra câmera.

varying float vez;

void vertex() {
	vez = float(INSTANCE_ID) * 1.7;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float d = q.x + q.y;
	float pulsa = 0.65 + 0.35 * sin(TIME * 3.0 + vez);
	float miolo = 1.0 - smoothstep(0.1, 0.42, d);
	float aro = smoothstep(0.62, 0.7, d) * (1.0 - smoothstep(0.78, 0.9, d));
	ALBEDO = COLOR.rgb;
	ALPHA = (miolo + aro * 0.7) * pulsa * COLOR.a * 0.9;
}
