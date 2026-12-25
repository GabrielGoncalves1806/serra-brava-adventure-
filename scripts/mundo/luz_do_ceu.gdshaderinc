// Quanto do céu chega num ponto. 1 = a céu aberto, 0 = fundo na rocha. Só mexe na luz ambiente:
// tocha e fogueira continuam valendo, e o sol quem barra é a sombra dele.
uniform sampler2D alturas : filter_linear, repeat_disable, hint_default_black;  // y do bloco mais alto de cada coluna

float ceu(vec3 p) {
	vec2 uv = p.xz / 256.0;  // Mundo.TAM.x
	const float PASSO = 1.6 / 256.0;  // a luz entra um pouco pela boca
	float topo = texture(alturas, uv).r;
	topo = min(topo, texture(alturas, uv + vec2(PASSO, 0.0)).r);
	topo = min(topo, texture(alturas, uv - vec2(PASSO, 0.0)).r);
	topo = min(topo, texture(alturas, uv + vec2(0.0, PASSO)).r);
	topo = min(topo, texture(alturas, uv - vec2(0.0, PASSO)).r);
	return max(1.0 - smoothstep(1.0, 6.5, topo * 255.0 - p.y), 0.05);  // um fiapo, só pra dar vulto
}
