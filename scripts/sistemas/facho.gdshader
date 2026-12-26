shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Um facho de luz em pé, sempre virado pra câmera: uma folha só, clara no miolo e sumindo pra cima.

uniform vec3 cor : source_color = vec3(1.0);
uniform float forca = 1.0;
uniform vec2 tamanho = vec2(0.5, 40.0);  // largura e altura, em metros

void vertex() {
	vec3 lado = INV_VIEW_MATRIX[0].xyz;
	lado = normalize(vec3(lado.x, 0.0, lado.z));
	vec3 lugar = MODEL_MATRIX[3].xyz + lado * VERTEX.x * tamanho.x + vec3(0.0, (VERTEX.y + 0.5) * tamanho.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(lugar, 1.0);
}

void fragment() {
	float miolo = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(cor, vec3(1.0), smoothstep(0.55, 1.0, miolo) * 0.65);
	ALPHA = forca * 0.85 * smoothstep(0.0, 0.6, miolo) * smoothstep(0.0, 0.7, UV.y);
}
