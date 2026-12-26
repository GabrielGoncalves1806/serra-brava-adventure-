shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// O clarão do ponto fraco aberto: um miolo e dois anéis que fecham nele, sempre de frente pra câmera e por cima de tudo.

uniform vec3 cor : source_color = vec3(1.0, 0.78, 0.25);
uniform float forca = 1.0;

void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float longe = clamp(distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) / 5.0, 1.0, 2.6);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(longe, 0, 0, 0), vec4(0, longe, 0, 0), vec4(0, 0, longe, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float luz = pow(max(0.0, 1.0 - r * 2.2), 2.0) * 0.8;
	for (int k = 0; k < 2; k++) {
		float p = 1.0 - fract(TIME * 1.25 + float(k) * 0.5);
		luz += (1.0 - smoothstep(0.02, 0.055, abs(r - p * 0.92))) * (1.0 - p) * 1.15;
	}
	ALBEDO = cor;
	ALPHA = clamp(luz, 0.0, 1.0) * forca * step(r, 1.0);
}
