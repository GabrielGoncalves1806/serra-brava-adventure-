shader_type spatial;
// O chão do PC: o mesmo desenho do celular (assets/chao_leve.png, feito em referencia/chao_leve.py), com relevo, brilho e sombra por ponto.
// COLOR.rgb = cor do bloco. COLOR.a = id do bloco, + ABERTO se não tem bloco em cima.

#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform sampler2DArray camadas : filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tintas : filter_linear, repeat_enable, hint_default_white;  // cor da grama de cada bioma, pela metade
const float LADO = 512.0;  // MapaDaLuz.LADO
const int RUINA = 8;
const int NEVE = 9;
const int LAMA = 10;
const int GELO = 18;
const int TERRA_ATE = 2;  // AR, GRAMA e TERRA vêm antes de PEDRA no enum Bloco
const int MINERIO_DE = 5;
const int MINERIO_ATE = 7;
const int TABUA = 11;  // daqui pra cima, a camada do desenho tem o número do bloco
const int CARVAO = 13;
const int BRASA = 19;  // e a rocha queimada, 20: o mesmo desenho, sem o fogo
const vec3 COR_BRASA = vec3(1.0, 0.45, 0.10);
const vec3 COR_GELO = vec3(0.10, 0.27, 0.38);  // o azul que ele guarda: na luz laranja do fogo ele ficava verde
const int VERMELHA = 22;
const vec3 POEIRA = vec3(0.800, 0.443, 0.275);  // Canion.EM_CIMA
uniform vec3 faixas[38];  // Canion.FAIXAS: a cor de cada camada da terra, de FAIXA_DE pra cima
const float FAIXA_DE = 26.0;
const int ABERTO = 64;  // MalhaChunk.ABERTO
const int MINERIO_CAMADA = 8;  // cobre; estanho e ferro vêm depois
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);
const float PIXEL = 1.0 / 128.0;
const float RELEVO = 1.3;  // quanto o claro e o escuro do desenho viram altura

varying vec3 lugar;
varying flat vec3 lado;
varying flat int codigo;
varying flat float camada;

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
	codigo = int(round(COLOR.a * 255.0));
	int id = codigo & (ABERTO - 1);
	camada = 3.0;
	if (id <= TERRA_ATE) {
		camada = NORMAL.y > 0.5 ? 0.0 : (codigo >= ABERTO && NORMAL.y > -0.5 ? 2.0 : 1.0);
	} else if (id >= RUINA && id <= LAMA) {
		camada = float(id - 4);
	} else if (id >= MINERIO_DE && id <= MINERIO_ATE) {
		camada = float(MINERIO_CAMADA + id - MINERIO_DE);
	} else if (id >= TABUA) {
		camada = float(id > BRASA ? id - 1 : id);
	}
}

void fragment() {
	vec3 eixo = abs(lado);
	vec3 pro_u = eixo.x > eixo.z && eixo.x > eixo.y ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 pro_v = eixo.y > max(eixo.x, eixo.z) ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 onde = vec3(dot(lugar, pro_u) / 8.0, dot(lugar, pro_v) / 8.0, camada);
	vec4 desenho = texture(camadas, onde);
	int id = codigo & (ABERTO - 1);
	bool em_cima = lado.y > 0.5;
	bool minerio = (id >= MINERIO_DE && id <= MINERIO_ATE) || id == CARVAO;

	float tom = 0.93 + 0.14 * mancha((lugar.xz + lugar.y * 0.7) / 7.0);  // de lugar pra lugar, pra um morro não parecer papel de parede
	vec3 cor = COLOR.rgb * tom;
	vec3 outra = cor;  // a cor de onde o alfa do desenho manda: grama ou metal
	float aspero = 1.0;
	if (id <= TERRA_ATE) {
		outra = COR_GRAMA * texture(tintas, lugar.xz / LADO).rgb * 2.0 * tom * (em_cima ? COLOR.g / COR_GRAMA.g : 1.0);
	} else if (minerio) {
		outra = COLOR.rgb;  // só o cristal traz o número do minério: a face do bloco dele é pedra
		aspero = 0.45;
	} else if (id == NEVE) {
		cor = mix(COLOR.rgb, cor, 0.3);
		cor = em_cima ? cor * 0.985 : mix(cor, vec3(0.70, 0.80, 0.92), 0.28);
		outra = cor;
		aspero = mix(0.8, 0.3, desenho.a);  // os flocos que brilham
	} else if (id == VERMELHA) {
		float alto = lugar.y - 0.5 * lado.y + (mancha(lugar.xz / 19.0) - 0.5) * 3.4 + (mancha(lugar.xz / 5.0 + 9.0) - 0.5) * 0.9 - FAIXA_DE;
		alto = floor(alto * 16.0) / 16.0;  // a divisa anda de pixel em pixel, como o resto
		cor = faixas[clamp(int(floor(alto)), 0, 37)] * (fract(alto) < 0.07 && !em_cima ? 0.88 : 1.0);
		cor = (em_cima ? mix(cor, POEIRA, 0.72) : cor) * tom;
		outra = cor;
	} else if (id == LAMA) {
		aspero = mix(1.0, 0.22, desenho.a);  // a poça
	} else if (id == GELO) {
		aspero = 0.35;
		EMISSION = pra_linear(COR_GELO) * desenho.rgb * 1.992;
	} else if (id == BRASA) {
		EMISSION = pra_linear(COR_BRASA) * desenho.a * (1.5 + 0.3 * sin(TIME * 1.7 + lugar.x * 0.6 + lugar.z * 0.8));
	}
	ALBEDO = pra_linear(clamp(mix(cor, outra, desenho.a) * desenho.rgb * 1.992, 0.0, 1.0));
	float altura = dot(desenho.rgb, vec3(0.333));
	vec2 desce = altura - vec2(dot(texture(camadas, onde + vec3(PIXEL, 0.0, 0.0)).rgb, vec3(0.333)), dot(texture(camadas, onde + vec3(0.0, PIXEL, 0.0)).rgb, vec3(0.333)));
	NORMAL = normalize((VIEW_MATRIX * vec4(lado + (pro_u * desce.x + pro_v * desce.y) * RELEVO, 0.0)).xyz);
	ROUGHNESS = aspero;
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
