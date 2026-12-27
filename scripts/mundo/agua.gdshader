shader_type spatial;
// Água pixelada: ondinha, raso transparente e espuma na margem. Vale pro mapa e pro mar em volta.
// O recado do MalhaAgua vem na cor: rg = pra onde a corrente vai, b = quanto a onda mexe, a = 1 fonte, 0,5 corrente na altura do rio, 0 mais embaixo.
#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform bool pele_lisa = false;  // RASCUNHO: a margem não é mais a do bloco, e a espuma daqui sairia quadrada
uniform sampler2D mapa : filter_nearest, repeat_enable;  // id do bloco no nível da água, 1 pixel por bloco
uniform sampler2D correnteza : filter_linear, repeat_enable;  // pra onde o rio corre, 1 pixel por bloco
uniform sampler2D tintas : filter_linear, repeat_enable, hint_default_white;  // cor da grama de cada bioma, pela metade
const int AR = 0;
const int AGUA = 4;
const int LISO = 255;  // MapaDaLuz.LISO: mar que é uma placa só
const float LADO = 512.0;  // MapaDaLuz.LADO: as texturas dão a volta
const float RASO_ATE = 3.0;
const vec2 DE_RASPAO = vec2(0.22, 0.60);  // seno do ângulo do olhar com a água: até o primeiro ela não deixa ver nada embaixo; do segundo pra cima, o fundo do raso aparece
const vec3 COR_FUNDO = vec3(0.18, 0.41, 0.68);
const vec3 COR_RASO = vec3(0.373, 0.753, 0.769);
const vec3 BREJO_FUNDO = vec3(0.20, 0.33, 0.27);
const vec3 BREJO_RASO = vec3(0.34, 0.47, 0.32);

varying vec3 lugar;
varying float raso;
varying float claro;
varying flat vec3 corrente;  // xy = pra onde, z = 1 se é corrente
varying flat float no_rio;   // na altura do mapa: tem margem pra espuma
varying flat vec3 lado;      // a normal do mundo
varying vec3 fundo;
varying vec3 beira;
varying float brejo;   // 1 = água de pântano
varying float estreita;  // 1 = rio, vala ou poço: sem faixa rasa, só a beira
varying float riscos;  // onde ela tem risquinho: só em metade do mar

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

// Distância de um ponto até a terra mais perto, olhando `volta` blocos em redor.
float margem(vec2 p, int volta) {
	ivec2 c = ivec2(floor(p));
	float perto = 99.0;
	for (int x = -volta; x <= volta; x++) {
		for (int z = -volta; z <= volta; z++) {
			if (terra(c + ivec2(x, z))) {
				vec2 canto = vec2(c + ivec2(x, z));
				perto = min(perto, length(max(max(canto - p, p - canto - 1.0), 0.0)));
			}
		}
	}
	return perto;
}

float sorte(ivec2 p) {
	uint n = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float ruido(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sorte(i), sorte(i + ivec2(1, 0)), f.x), mix(sorte(i + ivec2(0, 1)), sorte(i + ivec2(1, 1)), f.x), f.y);
}

float onda(vec2 p) {
	return 0.55 * ruido(p * 1.1 + TIME * vec2(0.30, 0.14)) + 0.45 * ruido(p * 2.3 - TIME * vec2(0.18, 0.34));
}

// Onda borrada no sentido do rio e levada por ele. São duas cópias se revezando: uma volta ao começo
// enquanto só a outra aparece, senão a curva do rio rasgava o desenho com o tempo.
float corredeira(vec2 p, vec2 rumo) {
	float a = fract(TIME * 0.45);
	float b = fract(a + 0.5);
	float na = 0.0;
	float nb = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 q = p + rumo * (float(k) - 1.5) * 0.34;
		na += ruido((q - rumo * a * 2.0) * 2.9);
		nb += ruido((q - rumo * b * 2.0) * 2.9 + vec2(17.3, 9.1));
	}
	return clamp((mix(na, nb, abs(a * 2.0 - 1.0)) * 0.25 - 0.5) * 1.9 + 0.5, 0.0, 1.0);
}

float superficie(vec2 p, vec2 rumo, float corre) {
	float o = onda(p);
	return corre > 0.01 ? mix(o, corredeira(p, rumo), corre) : o;
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float GAMA = 1.0;  // no OpenGL a conta de luz é em sRGB
#else
const float GAMA = 2.2;
#endif

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// encostado no mar liso tudo assenta, pra emendar com ele, que é uma placa só
	float estreito;
	vec2 ate = margens(lugar.xz, estreito);
	estreita = estreito;
	float dentro = smoothstep(0.0, 3.0, ate.y);
	raso = (1.0 - smoothstep(0.4, RASO_ATE, ate.x)) * dentro;
	corrente = vec3(COLOR.rg * 2.0 - 1.0, step(COLOR.a, 0.75));
	no_rio = step(0.25, COLOR.a);
	lado = NORMAL;
	raso = max(raso, clamp((1.0 - COLOR.b) * 2.5, 0.0, 1.0));  // quanto mais rasa, mais clara, sem degrau de cor com o rio
	vec3 t = textureLod(tintas, lugar.xz / LADO, 0.0).rgb;
	float quente = (t.r - t.b) * 2.0;
	brejo = smoothstep(0.10, 0.28, quente) * (1.0 - smoothstep(0.40, 0.60, quente));  // só o pântano: ver VisaoMundo.TINTAS
	fundo = mix(COR_FUNDO * (0.90 + 0.20 * ruido(lugar.xz / 48.0)), BREJO_FUNDO, brejo);
	beira = mix(COR_RASO, BREJO_RASO, brejo);
	riscos = ruido(lugar.xz / 16.0 + 40.0);
	claro = ceu(lugar);
	VERTEX.y += COLOR.b * dentro * 0.04 * (sin(lugar.x * 0.9 + TIME * 1.3) + sin(lugar.z * 1.1 - TIME));
}

void fragment() {
	bool caindo = lado.y < 0.4;  // de lado, o desenho desce
	vec2 chapa = caindo ? vec2(lugar.x + lugar.z, -lugar.y) : lugar.xz;
	vec2 grade = chapa * 16.0;
	vec2 p = (floor(grade) + 0.5) / 16.0;
	vec2 fino = fwidth(grade);
	float perto = 1.0 - smoothstep(0.6, 2.5, max(fino.x, fino.y));
	vec2 rumo = caindo ? vec2(0.0, 1.6) : (corrente.z > 0.5 ? corrente.xy : texture(correnteza, lugar.xz / LADO).rg);
	float corre = clamp(length(rumo) * 1.4, 0.0, 1.0);
	rumo = corre > 0.01 ? normalize(rumo) : vec2(1.0, 0.0);
	float o = superficie(p, rumo, corre);
	float r = floor(clamp(raso + (o - 0.5) * 0.9 * raso * perto, 0.0, 1.0) * 4.0 + 0.5) / 4.0;  // o raso vem em faixas, e a onda entorta a divisa
	r = mix(r, 0.30 + 0.34 * raso, estreita);  // no rio, liso: ele inteiro é beira, e em faixas virava vidro quebrado
	vec3 cor = mix(fundo, beira, r) * mix(1.0, 0.86 + 0.28 * o, perto);
	float opaco = mix(1.0, mix(0.74, 0.93, brejo), raso);
	float longe = smoothstep(18.0, 60.0, -VERTEX.z);
	float crista = step(abs(o - 0.62), mix(0.018, 0.035, corre)) * perto * max(corre, step(0.5, riscos + (o - 0.5) * 0.4) * (1.0 - longe)) * (1.0 - 0.6 * brejo);
	cor += crista * mix(0.10, 0.22, corre) * (1.0 - 0.45 * estreita);

	float d = caindo || no_rio < 0.5 || pele_lisa ? 9.0 : margem(p, 1);
	float larga = max(o - 0.34, 0.0) * 0.55 + 0.05 * sin(TIME * 1.1 + ruido(p * 0.6) * 6.0);
	larga = mix(larga, 0.045 + 0.05 * o, estreita);
	float espuma = d < larga ? 1.0 : (abs(d - larga - 0.22) < 0.035 && o > 0.42 ? 0.55 * (1.0 - estreita) : 0.0);
	espuma *= 1.0 - brejo;
	cor = mix(cor, vec3(0.93, 0.97, 1.0), espuma * 0.85);
	opaco = max(opaco, espuma * 0.95);
	// De raspão a água espelha, e não mostra o fundo: sem isto o lado submerso da margem se via de longe, de barco, e acabava num corte reto.
	opaco = mix(1.0, opaco, smoothstep(DE_RASPAO.x, DE_RASPAO.y, abs(dot((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, lado))));

	vec3 inclina = vec3(superficie(p + vec2(0.0625, 0.0), rumo, corre) - o, 0.0, superficie(p + vec2(0.0, 0.0625), rumo, corre) - o) * perto;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(caindo ? lado : lado + vec3(-inclina.x * 1.2, 0.0, -inclina.z * 1.2)), 0.0)).xyz);
	ALBEDO = pow(clamp(cor, 0.0, 1.0), vec3(GAMA));
	ALPHA = opaco;
	ROUGHNESS = mix(0.32, 0.9, espuma);
	SPECULAR = 0.5;
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
