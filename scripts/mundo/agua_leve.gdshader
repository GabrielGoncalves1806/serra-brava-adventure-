shader_type spatial;
render_mode vertex_lighting, specular_disabled, shadows_disabled;
// O agua.gdshader pro celular: a ondinha vem pronta em assets/chao_leve.png, e o raso é contado por vértice. Não é transparente.
#include "res://scripts/mundo/luz_leve.gdshaderinc"

uniform sampler2DArray camadas : filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform sampler2D mapa : filter_nearest, repeat_enable;  // id do bloco no nível da água, 1 pixel por bloco
uniform sampler2D correnteza : filter_linear, repeat_enable;  // pra onde o rio corre, 1 pixel por bloco
const int AR = 0;
const int AGUA = 4;
const int LISO = 255;  // MapaDaLuz.LISO: mar que é uma placa só
const float LADO = 512.0;  // MapaDaLuz.LADO: as texturas dão a volta
const float RASO_ATE = 3.0;
const float ONDA = 7.0;  // a camada
const vec3 COR_FUNDO = vec3(0.18, 0.41, 0.68);
const vec3 COR_RASO = vec3(0.27, 0.58, 0.70);  // mais escura que a do PC, que deixa ver o fundo

varying vec2 onde;
varying vec2 rumo;
varying float raso;
varying float claro;
varying flat float margeia;  // 1 = tem margem pra espuma: em cima, na altura do mapa

int bloco(ivec2 c) {
	return int(round(texelFetch(mapa, c & ivec2(int(LADO) - 1), 0).r * 255.0));
}

bool terra(ivec2 c) {
	int id = bloco(c);
	return id != AR && id != AGUA && id != LISO;
}

// Até 3 blocos em volta: x = distância até a terra, y = até o mar liso.
vec2 margens(vec2 p) {
	ivec2 c = ivec2(floor(p));
	vec2 perto = vec2(99.0);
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
				}
			}
		}
	}
	return perto;
}

void vertex() {
	vec3 lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	onde = lugar.xz;
	vec2 ate = margens(lugar.xz);
	float dentro = smoothstep(0.0, 3.0, ate.y);
	raso = (1.0 - smoothstep(0.0, RASO_ATE, ate.x)) * dentro;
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
	claro = ceu_leve(lugar);
	VERTEX.y += COLOR.b * dentro * 0.04 * (sin(lugar.x * 0.9 + TIME * 1.3) + sin(lugar.z * 1.1 - TIME));
}

void fragment() {
	float a = texture(camadas, vec3(onde / 8.0 + TIME * vec2(0.030, 0.014) - rumo * fract(TIME * 0.05) * 2.0, ONDA)).r;
	float b = texture(camadas, vec3(onde.yx / 5.0 - TIME * vec2(0.018, 0.034), ONDA)).r;
	float o = a + b;
	vec3 cor = mix(COR_FUNDO, COR_RASO, raso) * (0.84 + 0.32 * o);
	cor += step(abs(o - 0.62), 0.02) * 0.10;
	if (margeia > 0.5) {
		// espuma encostada na terra: basta olhar os quatro blocos do lado
		ivec2 c = ivec2(floor(onde));
		vec2 f = onde - floor(onde);
		float d = min(min(terra(c - ivec2(1, 0)) ? f.x : 1.0, terra(c + ivec2(1, 0)) ? 1.0 - f.x : 1.0),
			min(terra(c - ivec2(0, 1)) ? f.y : 1.0, terra(c + ivec2(0, 1)) ? 1.0 - f.y : 1.0));
		cor = mix(cor, vec3(0.88, 0.94, 0.98), step(d, 0.05 + 0.16 * o) * 0.8);
	}
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = cor;
#else
	ALBEDO = pow(clamp(cor, 0.0, 1.0), vec3(2.2));
#endif
}
