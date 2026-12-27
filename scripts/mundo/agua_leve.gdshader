shader_type spatial;
render_mode vertex_lighting, specular_disabled, shadows_disabled;
// O agua.gdshader pro celular: a ondinha vem pronta em assets/chao_leve.png, e o raso é contado por vértice. Não é transparente.
#include "res://scripts/mundo/luz_leve.gdshaderinc"

uniform sampler2DArray camadas : filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform sampler2D mapa : filter_nearest, repeat_enable;  // id do bloco no nível da água, 1 pixel por bloco
uniform sampler2D correnteza : filter_linear, repeat_enable;  // pra onde o rio corre, 1 pixel por bloco
uniform sampler2D tintas : filter_linear, repeat_enable, hint_default_white;  // cor da grama de cada bioma, pela metade
const int AR = 0;
const int AGUA = 4;
const int LISO = 255;  // MapaDaLuz.LISO: mar que é uma placa só
const float LADO = 512.0;  // MapaDaLuz.LADO: as texturas dão a volta
const float RASO_ATE = 3.0;
const float ONDA = 7.0;  // a camada
const vec3 COR_FUNDO = vec3(0.18, 0.41, 0.68);
const vec3 COR_RASO = vec3(0.30, 0.64, 0.67);  // mais escura que a do PC, que deixa ver o fundo
const vec3 BREJO_FUNDO = vec3(0.20, 0.33, 0.27);
const vec3 BREJO_RASO = vec3(0.34, 0.47, 0.32);

varying vec2 onde;
varying vec2 rumo;
varying float raso;
varying float claro;
varying flat float margeia;  // 1 = tem margem pra espuma: em cima, na altura do mapa
varying vec3 fundo;
varying vec3 beira;
varying float brejo;   // 1 = água de pântano
varying float estreita;  // 1 = rio, vala ou poço: sem faixa rasa, só a beira
varying float riscos;  // onde ela tem risquinho: só em metade do mar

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

int bloco(ivec2 c) {
	return int(round(texelFetch(mapa, c & ivec2(int(LADO) - 1), 0).r * 255.0));
}

bool terra(ivec2 c) {
	int id = bloco(c);
	return id != AR && id != AGUA && id != LISO;
}

// Até 3 blocos em volta: x = distância até a terra, y = até o mar liso. estreito = rio e poço, com margem dos dois lados.
vec2 margens(vec2 p, out float estreito) {
	ivec2 c = ivec2(floor(p));
	vec2 perto = vec2(99.0);
	vec4 lados = vec4(99.0);  // a terra mais perto de cada lado: com margem dos dois, a soma é a largura do rio
	for (int x = -3; x <= 3; x++) {
		for (int z = -3; z <= 3; z++) {
			int id = bloco(c + ivec2(x, z));
			if (id != AR && id != AGUA) {
				vec2 canto = vec2(c + ivec2(x, z));
				float d = length(max(max(canto - p, p - canto - 1.0), 0.0));
				if (id == LISO) {
					perto.y = min(perto.y, d);
				} else {
					perto.x = min(perto.x, d);
					if (abs(x) >= abs(z)) {
						lados.xy = min(lados.xy, x < 0 ? vec2(d, 99.0) : vec2(99.0, d));
					}
					if (abs(z) >= abs(x)) {
						lados.zw = min(lados.zw, z < 0 ? vec2(d, 99.0) : vec2(99.0, d));
					}
				}
			}
		}
	}
	estreito = 1.0 - smoothstep(6.0, 7.5, min(lados.x + lados.y, lados.z + lados.w));
	return perto;
}

void vertex() {
	vec3 lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	onde = lugar.xz;
	float estreito;
	vec2 ate = margens(lugar.xz, estreito);
	estreita = estreito;
	float dentro = smoothstep(0.0, 3.0, ate.y);
	raso = (1.0 - smoothstep(0.4, RASO_ATE, ate.x)) * dentro;
	rumo = textureLod(correnteza, lugar.xz / LADO, 0.0).rg;
	bool caindo = NORMAL.y < 0.4;  // de lado, o desenho desce
	if (caindo) {
		onde = vec2(lugar.x + lugar.z, -lugar.y);
		rumo = vec2(0.0, 16.0);  // múltiplo de 4: a volta do tempo cai certinho no desenho
	} else if (COLOR.a < 0.75) {
		rumo = (COLOR.rg * 2.0 - 1.0) * 4.0;
	}
	raso = max(raso, clamp((1.0 - COLOR.b) * 2.5, 0.0, 1.0));  // quanto mais rasa, mais clara, sem degrau de cor com o rio
	margeia = caindo ? 0.0 : step(0.25, COLOR.a);
	vec3 t = textureLod(tintas, lugar.xz / LADO, 0.0).rgb;
	float quente = (t.r - t.b) * 2.0;
	brejo = smoothstep(0.10, 0.28, quente) * (1.0 - smoothstep(0.40, 0.60, quente));  // só o pântano: ver VisaoMundo.TINTAS
	fundo = mix(COR_FUNDO * (0.90 + 0.20 * mancha(lugar.xz / 48.0)), BREJO_FUNDO, brejo);
	beira = mix(COR_RASO, BREJO_RASO, brejo);
	riscos = mancha(lugar.xz / 16.0 + 40.0);
	claro = ceu_leve(lugar);
	VERTEX.y += COLOR.b * dentro * 0.04 * (sin(lugar.x * 0.9 + TIME * 1.3) + sin(lugar.z * 1.1 - TIME));
}

void fragment() {
	float a = texture(camadas, vec3(onde / 8.0 + TIME * vec2(0.030, 0.014) - rumo * fract(TIME * 0.05) * 2.0, ONDA)).r;
	float b = texture(camadas, vec3(onde.yx / 5.0 - TIME * vec2(0.018, 0.034), ONDA)).r;
	float o = a + b;
	float r = floor(clamp(raso + (o - 0.5) * 0.9 * raso, 0.0, 1.0) * 4.0 + 0.5) / 4.0;  // o raso vem em faixas, e a onda entorta a divisa
	r = mix(r, 0.30 + 0.34 * raso, estreita);  // no rio, liso: ele inteiro é beira, e em faixas virava vidro quebrado
	vec3 cor = mix(fundo, beira, r) * (0.84 + 0.32 * o);
	float longe = smoothstep(14.0, 40.0, -VERTEX.z);
	cor += step(abs(o - 0.62), 0.02) * step(0.5, riscos + (a - 0.25) * 0.6) * (1.0 - longe) * 0.10 * (1.0 - 0.6 * brejo);
	if (margeia > 0.5) {
		// espuma encostada na terra: basta olhar os quatro blocos do lado
		ivec2 c = ivec2(floor(onde));
		vec2 f = onde - floor(onde);
		float d = min(min(terra(c - ivec2(1, 0)) ? f.x : 1.0, terra(c + ivec2(1, 0)) ? 1.0 - f.x : 1.0),
			min(terra(c - ivec2(0, 1)) ? f.y : 1.0, terra(c + ivec2(0, 1)) ? 1.0 - f.y : 1.0));
		cor = mix(cor, vec3(0.88, 0.94, 0.98), step(d, mix(max(o - 0.40, 0.0) * 1.1, 0.05 + 0.05 * o, estreita)) * 0.85 * (1.0 - brejo));
	}
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = cor;
#else
	ALBEDO = pow(clamp(cor, 0.0, 1.0), vec3(2.2));
#endif
}
