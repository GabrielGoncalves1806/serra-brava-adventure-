shader_type spatial;
render_mode vertex_lighting, specular_disabled;
// O chao.gdshader pro celular: o desenho de 16 pixels por bloco vem pronto em assets/chao_leve.png, e o resto da conta é por vértice.
// O desenho sai de referencia/chao_leve.py e é o mesmo do chao.gdshader.
#include "res://scripts/mundo/luz_leve.gdshaderinc"

uniform sampler2DArray camadas : filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform sampler2D tintas : filter_linear, repeat_enable, hint_default_white;  // cor da grama de cada bioma, pela metade
const float LADO = 512.0;  // MapaDaLuz.LADO
const int RUINA = 8;
const int NEVE = 9;
const int LAMA = 10;
const int TERRA_ATE = 2;
const int MINERIO_DE = 5;
const int MINERIO_ATE = 7;
const int TABUA = 11;  // daqui pra cima, a camada tem o número do bloco
const int CARVAO = 13;
const int BRASA = 19;
const int QUEIMADA = 20;  // o desenho da brasa, sem o fogo
const vec3 COR_BRASA = vec3(1.0, 0.45, 0.10);
const int GELO = 18;
const vec3 COR_GELO = vec3(0.10, 0.27, 0.38);  // o azul que ele guarda: na luz laranja do fogo ele ficava verde
const int VERMELHA = 22;
const vec3 POEIRA = vec3(0.800, 0.443, 0.275);  // Canion.EM_CIMA
uniform vec3 faixas[38];  // Canion.FAIXAS
const float FAIXA_DE = 26.0;
const int ABERTO = 64;  // MalhaChunk.ABERTO
const int MINERIO_CAMADA = 8;  // cobre; estanho e ferro vêm depois
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);

varying vec3 tinta;  // a cor do bloco
varying vec3 verde;  // a da grama que escorre na borda
varying vec2 folha;
varying flat float camada;
varying float claro;
varying float alto;  // da terra vermelha: em que camada ela está; -99 = não é ela
varying float tom_dela;
varying flat float deitada;
varying flat vec4 aceso;  // o que brilha sozinho: a cor, e se só onde o alfa do desenho manda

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
	vec3 lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 eixo = abs(NORMAL);
	int codigo = int(round(COLOR.a * 255.0));
	int id = codigo & (ABERTO - 1);
	bool em_cima = NORMAL.y > 0.5;
	folha = (eixo.y > max(eixo.x, eixo.z) ? lugar.xz : (eixo.x > eixo.z ? lugar.zy : lugar.xy)) / 8.0;  // o cristal é torto: vale o eixo mais perto
	claro = ceu_leve(lugar);
	float tom = 0.93 + 0.14 * mancha((lugar.xz + lugar.y * 0.7) / 7.0);  // de lugar pra lugar, pra um morro não parecer papel de parede
	tinta = COLOR.rgb * tom;
	verde = tinta;
	camada = 3.0;
	aceso = vec4(0.0);
	alto = -99.0;
	tom_dela = tom;
	deitada = em_cima ? 0.72 : 0.0;
	if (id == VERMELHA) {
		alto = lugar.y - 0.5 * NORMAL.y + (mancha(lugar.xz / 19.0) - 0.5) * 3.4 + (mancha(lugar.xz / 5.0 + 9.0) - 0.5) * 0.9 - FAIXA_DE;
	}
	if (id <= TERRA_ATE) {
		verde = COR_GRAMA * textureLod(tintas, lugar.xz / LADO, 0.0).rgb * 2.0 * tom;
		if (em_cima) {
			verde *= COLOR.g / COR_GRAMA.g;
			camada = 0.0;
		} else {
			camada = codigo >= ABERTO && NORMAL.y > -0.5 ? 2.0 : 1.0;
		}
	} else if (id == RUINA) {
		camada = 4.0;
	} else if (id == NEVE) {
		tinta = mix(COLOR.rgb, tinta, 0.3);  // neve suja parece pedra
		tinta = em_cima ? tinta * 0.985 : mix(tinta, vec3(0.70, 0.80, 0.92), 0.28);
		camada = 5.0;
	} else if (id == LAMA) {
		camada = 6.0;
	} else if ((id >= MINERIO_DE && id <= MINERIO_ATE) || id == CARVAO) {
		camada = float(id == CARVAO ? id : MINERIO_CAMADA + id - MINERIO_DE);
	} else if (id >= TABUA) {
		camada = float(id > BRASA ? id - 1 : id);
		if (id == BRASA) {
			aceso = vec4(pra_linear(COR_BRASA) * (0.85 + 0.15 * sin(TIME * 1.7 + lugar.x * 0.6 + lugar.z * 0.8)), 1.0);
		} else if (id == GELO) {
			aceso = vec4(pra_linear(COR_GELO), 0.0);
		}
	}
}

void fragment() {
	vec4 desenho = texture(camadas, vec3(folha, camada));
	vec3 base = mix(tinta, verde, desenho.a);
	if (alto > -50.0) {
		float faixa = floor(alto * 16.0) / 16.0;
		base = faixas[clamp(int(floor(faixa)), 0, 37)] * (fract(faixa) < 0.07 && deitada == 0.0 ? 0.88 : 1.0);
		base = mix(base, POEIRA, deitada) * tom_dela;
	}
	ALBEDO = pra_linear(min(base * desenho.rgb * 1.992, 1.0));
	EMISSION = aceso.rgb * mix(1.0, desenho.a, aceso.w);
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
