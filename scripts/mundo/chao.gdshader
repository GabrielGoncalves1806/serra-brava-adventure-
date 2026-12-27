shader_type spatial;
// O chão do PC: o mesmo desenho do celular (assets/chao_leve.png, feito em referencia/chao_leve.py), com relevo, brilho e sombra por ponto.
// COLOR.rgb = cor do bloco. COLOR.a = id do bloco, + ABERTO se não tem bloco em cima.

#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform sampler2DArray camadas : filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tintas : filter_linear, repeat_enable, hint_default_white;  // cor da grama de cada bioma, pela metade
const float LADO = 512.0;  // MapaDaLuz.LADO
const int PEDRA = 3;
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
const int CANTO = 128;  // Cobertura.CANTO: a neve ou a grama por cima da pedra chega neste canto
uniform float dia = 0.0;  // quanto o sol clareia agora: 0 de noite. Quem diz é a Principal
// A neve de dia: o topo é que brilha, e a lateral tem cor própria, quase sem depender do sol. Senão, na encosta em degraus, um lado aceso e o outro não viram tabuleiro.
const vec3 LADO_DA_NEVE = vec3(0.77, 0.85, 0.94);
const float PESO_DO_SOL = 0.45;  // o que sobra pra luz de verdade na lateral; de noite e embaixo da terra ela volta inteira
const float TOPO_DEVOLVE = 0.14;  // e na sombra ele devolve um pouco do dia
const float LADO_DEVOLVE = 0.80;
const float NEVE_INTEIRA = 41.5;  // daqui pra cima a cobertura fecha; o andar de baixo é em manchas, e o outro, manchas de grama
const int MINERIO_CAMADA = 8;  // cobre; estanho e ferro vêm depois
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);
const float PIXEL = 1.0 / 128.0;
const float RELEVO = 1.3;  // quanto o claro e o escuro do desenho viram altura

varying vec3 lugar;
varying flat vec3 lado;
varying flat int codigo;
varying flat float camada;
varying float cobre;  // quanto da cobertura chega aqui
varying vec3 cor_da_capa;
varying vec3 luz_da_capa;  // a neve por cima da pedra tem a mesma luz da outra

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

// Quanto da cobertura chega neste canto da pedra, e a cor dela.
float coberta(int o_codigo, vec3 p, vec3 normal, float tom, out vec3 cor) {
	bool chega = (o_codigo & CANTO) != 0;
	float y = p.y + (chega ? 0.0 : 1.0);  // o canto de baixo do lado pinta com a cor do de cima
	bool e_neve = y > NEVE_INTEIRA - 1.0;
	cor = e_neve ? (normal.y > 0.5 ? vec3(0.904, 0.935, 0.966) : vec3(0.857, 0.907, 0.963)) : COR_GRAMA * textureLod(tintas, p.xz / LADO, 0.0).rgb * 2.0 * tom;
	if (!chega) {
		return 0.0;
	}
	if (y > NEVE_INTEIRA) {
		return 1.0;
	}
	return e_neve ? smoothstep(0.34, 0.66, mancha(p.xz / 7.0)) : smoothstep(0.42, 0.74, mancha(p.xz / 7.0 + 31.0));
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lado = NORMAL;
	codigo = int(round(COLOR.a * 255.0));
	int id = codigo & (ABERTO - 1);
	camada = 3.0;
	cobre = 0.0;
	luz_da_capa = vec3(0.0);
	cor_da_capa = COLOR.rgb;
	if (id == PEDRA) {
		cobre = coberta(codigo, lugar, NORMAL, 0.93 + 0.14 * mancha((lugar.xz + lugar.y * 0.7) / 7.0), cor_da_capa);
		if (cor_da_capa.b > 0.9) {
			float de_dia = dia * ceu(lugar);
			luz_da_capa = (NORMAL.y > 0.5 ? pra_linear(vec3(0.80, 0.90, 1.0)) * TOPO_DEVOLVE : pra_linear(LADO_DA_NEVE) * LADO_DEVOLVE) * de_dia;
			cor_da_capa *= NORMAL.y > 0.5 ? 1.0 : mix(1.0, PESO_DO_SOL, de_dia);
		}
	}
	if (id <= TERRA_ATE) {
		camada = NORMAL.y > 0.5 ? 0.0 : ((codigo & ABERTO) != 0 && NORMAL.y > -0.5 ? 2.0 : 1.0);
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
		float de_dia = dia * ceu(lugar);
		cor = em_cima ? cor * 0.93 : mix(cor, vec3(0.70, 0.80, 0.92), 0.28) * mix(1.0, PESO_DO_SOL, de_dia);
		EMISSION = (em_cima ? pra_linear(vec3(0.80, 0.90, 1.0)) * TOPO_DEVOLVE : pra_linear(LADO_DA_NEVE) * LADO_DEVOLVE) * de_dia * desenho.rgb * 1.992;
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
	float tem = step(desenho.a + 0.001, cobre);  // na pedra, o alfa do desenho diz a ordem em que os pixels se cobrem
	float beira = step(desenho.a + 0.001, cobre + 0.09) * step(0.01, cobre) * (1.0 - tem);
	vec3 risco = mix(desenho.rgb, vec3(0.502), tem * 0.8) * (1.0 - 0.16 * beira);
	ALBEDO = pra_linear(clamp(mix(mix(cor, outra, desenho.a), cor_da_capa, tem) * risco * 1.992, 0.0, 1.0));
	EMISSION += luz_da_capa * tem;
	float altura = dot(desenho.rgb, vec3(0.333));
	vec2 desce = altura - vec2(dot(texture(camadas, onde + vec3(PIXEL, 0.0, 0.0)).rgb, vec3(0.333)), dot(texture(camadas, onde + vec3(0.0, PIXEL, 0.0)).rgb, vec3(0.333)));
	NORMAL = normalize((VIEW_MATRIX * vec4(lado + (pro_u * desce.x + pro_v * desce.y) * RELEVO, 0.0)).xyz);
	ROUGHNESS = aspero;
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
