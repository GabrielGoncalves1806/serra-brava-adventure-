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
const int ABERTO = 64;  // MalhaChunk.ABERTO
const int MINERIO_CAMADA = 8;  // cobre; estanho e ferro vêm depois
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);
const vec3 COR_PEDRA = vec3(0.56, 0.57, 0.585);

varying vec3 tinta;  // a cor do bloco
varying vec3 verde;  // a da grama que escorre na borda
varying vec2 folha;
varying flat float camada;
varying float claro;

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
	folha = (eixo.y > 0.5 ? lugar.xz : (eixo.x > 0.5 ? lugar.zy : lugar.xy)) / 8.0;
	claro = ceu_leve(lugar);
	float tom = 0.93 + 0.14 * mancha((lugar.xz + lugar.y * 0.7) / 7.0);  // de lugar pra lugar, pra um morro não parecer papel de parede
	tinta = COLOR.rgb * tom;
	verde = tinta;
	camada = 3.0;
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
		verde = tinta;  // no minério, o alfa do desenho é o metal
		tinta = COR_PEDRA * tom;
		camada = float(id == CARVAO ? id : MINERIO_CAMADA + id - MINERIO_DE);
	} else if (id >= TABUA) {
		camada = float(id);
	}
}

void fragment() {
	vec4 desenho = texture(camadas, vec3(folha, camada));
	ALBEDO = pra_linear(min(mix(tinta, verde, desenho.a) * desenho.rgb * 1.992, 1.0));
	AO = claro;
	AO_LIGHT_AFFECT = 0.0;
}
