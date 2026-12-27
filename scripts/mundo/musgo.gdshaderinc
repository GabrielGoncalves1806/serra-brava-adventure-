// O musgo da VerdeDaRavina: um quadro liso encostado na pedra, pintado em pontinhos de 1/16 m, na mesma grade do desenho dos blocos.
// COLOR.rg = onde se está no quadro inteiro (mesmo cortado); COLOR.b = que quadro é, e pra que lado (VerdeDaRavina.MARCA); COLOR.a = sorte dele.

uniform sampler2D tintas : filter_linear, repeat_enable, hint_default_white;  // a da grama, ver MapaDaLuz
const float LADO = 512.0;  // MapaDaLuz.LADO
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);  // a do chao.gdshader

varying vec3 lugar;
varying flat vec3 lado;
varying flat vec3 tinta;

float sorte(ivec2 p) {
	uint n = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float mancha(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sorte(i), sorte(i + ivec2(1, 0)), f.x), mix(sorte(i + ivec2(0, 1)), sorte(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lado = NORMAL;
	tinta = COR_GRAMA * textureLod(tintas, lugar.xz / LADO, 0.0).rgb * 2.0;
}

// rgb = a cor; a = 1 se neste ponto tem musgo
vec4 musgo(vec4 marca) {
	int qual = int(round(marca.b * 255.0));
	int tipo = qual / 4;
	int rumo = qual % 4;   // +x, -x, +z, -z: pra que lado fica a beira do tapete
	vec2 tam = tipo == 0 ? vec2(24.0) : tipo == 1 ? (rumo < 2 ? vec2(12.0, 16.0) : vec2(16.0, 12.0)) : vec2(16.0, 10.0);
	vec2 q = (lado.y > 0.5 ? lugar.xz : vec2(abs(lado.x) > 0.5 ? lugar.z : lugar.x, lugar.y)) * 16.0;
	vec2 canto = round(q - marca.rg * tam);
	vec2 c = floor(q - canto) + 0.5;       // o ponto, dentro do quadro
	ivec2 px = ivec2(canto + floor(c));    // e no mundo: dois quadros vizinhos combinam
	int semente = int(round(marca.a * 255.0));
	float larga = mancha(vec2(px) / 5.0 + float(semente % 7) * 13.0);
	float fina = sorte(px + ivec2(semente, 7));
	float dentro;                          // > 0 = tem musgo; perto de 0 = na borda
	float luz;                             // do alto pra baixo
	if (tipo == 0) {
		vec2 p = (c - 12.0) / 12.0;
		float escorre = p.y < 0.0 ? mix(1.0, 0.62, mancha(vec2(float(px.x) / 2.2, float(semente)))) : 1.2;
		dentro = 0.60 + 0.18 * sorte(ivec2(semente, 3)) - length(vec2(p.x * 1.05, p.y * escorre)) + (larga - 0.5) * 0.75 + (fina - 0.5) * 0.28;
		luz = p.y * 0.18;
	} else if (tipo == 1) {
		float ate = rumo == 0 ? 12.0 - c.x : rumo == 1 ? c.x : rumo == 2 ? 12.0 - c.y : c.y;   // da beira pra trás
		dentro = (4.5 + 9.0 * larga + 2.5 * (fina - 0.5) - ate) / 9.0;
		luz = 0.10 - ate * 0.012;
	} else {
		float desce = 10.0 - c.y;
		float coluna = float(px.x);
		float cai = 1.5 + 4.0 * mancha(vec2(coluna / 3.0, 5.0)) + 4.5 * sorte(ivec2(px.x / 2, 11)) * sorte(ivec2(px.x, 13));
		dentro = (cai - desce) / 6.0;
		luz = 0.06 - desce * 0.03;
	}
	float tom = 0.52 + 0.42 * mancha(vec2(px) / 2.6 + 40.0) + 0.22 * (sorte(px) - 0.5) + luz;
	tom -= 0.20 * (1.0 - smoothstep(0.0, 0.16, dentro));   // a borda é mais escura: dá corpo
	tom = floor(clamp(tom, 0.30, 1.12) * 9.0 + 0.5) / 9.0;
	return vec4(tinta * tom, step(0.0, dentro));
}
