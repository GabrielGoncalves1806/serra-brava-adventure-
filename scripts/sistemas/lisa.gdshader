shader_type spatial;
render_mode unshaded, cull_disabled;
// A tinta lisa dos efeitos: cor chapada, sem luz. É uma só, com chaves, porque no OpenGL cada material diferente é mais um preparo de quase dois segundos na primeira vez (ver Aquecimento).

uniform vec4 cor : source_color = vec4(1.0);
uniform bool do_vertice = false;  // a cor do vértice, ou da partícula, multiplica
uniform bool vertice_srgb = false;
uniform bool so_a_frente = true;
uniform bool por_cima = false;    // aparece mesmo atrás da parede

void vertex() {
	if (vertice_srgb && !OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	if (so_a_frente && !FRONT_FACING) {
		discard;
	}
	DEPTH = por_cima ? 1.0 : FRAGCOORD.z;  // 1 = encostado na lente
	vec4 c = do_vertice ? cor * COLOR : cor;
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
