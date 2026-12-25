// O ceu() do luz_do_ceu.gdshaderinc com uma leitura só: o mapa já vem com o menor topo da vizinhança. Pra usar no vértice.
uniform sampler2D alturas_perto : filter_linear, repeat_disable, hint_default_black;

float ceu_leve(vec3 p) {
	return max(1.0 - smoothstep(1.0, 6.5, textureLod(alturas_perto, p.xz / 256.0, 0.0).r * 255.0 - p.y), 0.05);
}

// Como no luz_do_ceu.gdshaderinc: no OpenGL a conta de luz é em sRGB.
vec3 pra_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}
