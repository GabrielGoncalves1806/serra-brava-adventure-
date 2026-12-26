// Quanto do céu chega num ponto. 1 = a céu aberto, 0 = fundo na rocha. Só mexe na luz ambiente:
// tocha e fogueira continuam valendo, e o sol quem barra é a sombra dele.
uniform sampler2D alturas : filter_linear, repeat_enable, hint_default_black;  // y do bloco mais alto de cada coluna

float ceu(vec3 p) {
	vec2 uv = p.xz / 512.0;  // MapaDaLuz.LADO: a textura dá a volta
	const float PASSO = 1.6 / 512.0;  // a luz entra um pouco pela boca
	float topo = texture(alturas, uv).r;
	topo = min(topo, texture(alturas, uv + vec2(PASSO, 0.0)).r);
	topo = min(topo, texture(alturas, uv - vec2(PASSO, 0.0)).r);
	topo = min(topo, texture(alturas, uv + vec2(0.0, PASSO)).r);
	topo = min(topo, texture(alturas, uv - vec2(0.0, PASSO)).r);
	return max(1.0 - smoothstep(1.0, 6.5, topo * 255.0 - p.y), 0.05);  // um fiapo, só pra dar vulto
}

// A cor chega em sRGB. No OpenGL (celular antigo) o Godot faz a conta de luz em sRGB mesmo: converter lá escurece tudo.
vec3 pra_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}
