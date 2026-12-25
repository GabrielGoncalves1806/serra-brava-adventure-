shader_type spatial;
// Textura pixelada do chão, calculada pela posição no mundo: 16 pixels por bloco, sem imagem.
// COLOR.rgb = cor do bloco. COLOR.a = id do bloco, + 16 se não tem bloco em cima.

#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform sampler2D tintas : filter_linear, repeat_disable, hint_default_white;  // cor da grama de cada bioma, pela metade
const float LADO = 256.0;  // Mundo.TAM.x
const int RUINA = 8;
const int NEVE = 9;
const int LAMA = 10;
const int TERRA_ATE = 2;  // AR, GRAMA e TERRA vêm antes de PEDRA no enum Bloco
const int MINERIO_DE = 5;
const int MINERIO_ATE = 7;
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);
const vec3 COR_PEDRA = vec3(0.56, 0.57, 0.585);

varying vec3 lugar;
varying flat vec3 lado;
varying flat int codigo;

float sorte(ivec3 p) {
	uint n = uint(p.x) * 374761393u + uint(p.y) * 668265263u + uint(p.z) * 1442695041u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

// Mancha suave e grande, pra o campo não ter um verde só.
float mancha(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sorte(ivec3(i, 9)), sorte(ivec3(i + ivec2(1, 0), 9)), f.x),
		mix(sorte(ivec3(i + ivec2(0, 1), 9)), sorte(ivec3(i + ivec2(1, 1), 9)), f.x), f.y);
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lado = NORMAL;
	codigo = int(round(COLOR.a * 255.0));
}

void fragment() {
	vec3 eixo = abs(lado);
	vec2 uv = eixo.y > 0.5 ? lugar.xz : (eixo.x > 0.5 ? lugar.zy : lugar.xy);
	int plano = int(floor(dot(lugar, eixo) + 0.5)) * 8 + int(dot(eixo, vec3(1.0, 2.0, 3.0)));
	ivec2 px = ivec2(floor(uv * 16.0));
	// de longe o pixel fica menor que o da tela e viraria chiado: o detalhe some aos poucos
	vec2 fino = fwidth(uv * 16.0);
	float passo = max(fino.x, fino.y);
	float perto = 1.0 - smoothstep(0.5, 1.5, passo);
	float medio = 1.0 - smoothstep(0.5, 1.5, passo / 4.0);
	float grao = (floor(sorte(ivec3(px, plano)) * 4.0) / 3.0 - 0.5) * perto;
	float tufo = (sorte(ivec3(px >> ivec2(2), plano + 1)) - 0.5) * medio;

	int id = codigo & 15;
	bool em_cima = lado.y > 0.5;
	vec3 grama = COR_GRAMA * texture(tintas, lugar.xz / LADO).rgb * 2.0 * (0.93 + 0.14 * mancha(lugar.xz / 7.0)) * (1.0 + grao * 0.17 + tufo * 0.10);
	vec3 cor = COLOR.rgb;
	float aspero = 1.0;
	if (id <= TERRA_ATE) {
		if (em_cima) {
			cor = grama * (cor.g / COR_GRAMA.g);
		} else {
			float torrao = sorte(ivec3(px >> ivec2(1), plano + 2));
			cor *= 1.0 + grao * 0.16 + tufo * 0.14 + (torrao > 0.93 ? 0.28 : (torrao < 0.07 ? -0.20 : 0.0)) * perto;
			if (codigo >= 16 && lado.y > -0.5) {  // a grama de cima escorre na borda
				float desce = (1.0 - fract(uv.y)) * 16.0;
				float ate = mix(3.5, 2.0 + floor(sorte(ivec3(px.x, plano, 3)) * 4.0), perto);
				float borda = max(fino.y, 0.001);
				cor *= 1.0 - 0.28 * clamp((ate + 1.0 - desce) / borda + 0.5, 0.0, 1.0);
				cor = mix(cor, grama * 0.96, clamp((ate - desce) / borda + 0.5, 0.0, 1.0));
			}
		}
	} else if (id == RUINA) {  // tijolo de pedra, fiada sim, fiada não, com musgo
		ivec2 q = px + ivec2((px.y >> 3) % 2 == 0 ? 0 : 5, 0);
		bool junta = (px.y & 7) == 0 || q.x % 11 == 0;
		float tijolo = sorte(ivec3(q.x / 11, px.y >> 3, plano + 9));
		cor *= 0.86 + 0.26 * tijolo + grao * 0.12;
		cor *= junta ? mix(1.0, 0.62, perto) : 1.0;
		float musgo = smoothstep(0.50, 0.78, mancha((em_cima ? lugar.xz : vec2(uv.x, uv.y * 1.3)) / 1.7 + 9.0)) * step(0.35, sorte(ivec3(px >> ivec2(1), plano + 10)));
		cor = mix(cor, vec3(0.40, 0.50, 0.21) * (1.0 + grao * 0.25), musgo * (em_cima ? 0.8 : 0.55));
	} else if (id == NEVE) {
		float brilho = sorte(ivec3(px, plano + 8)) > 0.985 ? 0.06 * perto : 0.0;
		cor = cor * (0.95 + 0.05 * mancha(lugar.xz / 5.0)) * (1.0 + grao * 0.035 + tufo * 0.045) + brilho;
		cor = em_cima ? cor : mix(cor, vec3(0.70, 0.80, 0.92), 0.28);
		aspero = 0.8;
	} else if (id == LAMA) {
		float molhado = smoothstep(0.35, 0.75, mancha(lugar.xz / 2.6));
		cor *= 1.0 + grao * 0.18 + tufo * 0.20;
		cor = mix(cor, cor * vec3(0.62, 0.60, 0.58), molhado);
		if (em_cima) {  // musgo nas partes secas
			float musgo = smoothstep(0.52, 0.80, mancha(lugar.xz / 3.7 + 40.0)) * (0.6 + 0.4 * step(0.0, tufo));
			cor = mix(cor, vec3(0.36, 0.42, 0.19) * (1.0 + grao * 0.2), musgo * 0.75);
			aspero = mix(1.0, 0.45, molhado * (1.0 - musgo));
		}
	} else {
		bool minerio = id >= MINERIO_DE && id <= MINERIO_ATE;
		vec3 pedra = minerio ? COR_PEDRA : cor;
		float veio = sorte(ivec3(px.x / 5 + px.y / 3, px.y / 2, plano + 4));
		pedra *= 1.0 + grao * 0.11 + tufo * 0.16 - (veio > 0.90 ? 0.20 : 0.0) * perto;
		cor = pedra;
		if (minerio) {
			// estanho e ferro são quase cinza: puxa a cor deles pra não confundir um com o outro
			float cinza = dot(COLOR.rgb, vec3(0.333));
			float viva = max(COLOR.r, max(COLOR.g, COLOR.b)) - min(COLOR.r, min(COLOR.g, COLOR.b));
			vec3 metal = clamp(vec3(cinza) + (COLOR.rgb - cinza) * mix(2.3, 1.0, smoothstep(0.1, 0.6, viva)), 0.0, 1.0);
			ivec2 casa = px >> ivec2(2);
			ivec2 dentro = (px & ivec2(3)) - ivec2(int(sorte(ivec3(casa, plano + 5)) * 2.0), int(sorte(ivec3(casa, plano + 6)) * 2.0));
			bool tem = sorte(ivec3(casa, plano + 7)) < 0.62;
			bool pepita = tem && dentro.x >= 0 && dentro.y >= 0 && dentro.x < 3 && dentro.y < 3 && dentro.x + dentro.y != 4;
			float brilho = dentro.x + dentro.y < 2 ? 1.0 : (dentro.x + dentro.y == 2 ? 0.86 : 0.70);
			vec3 ponto = pepita ? metal * brilho * 1.06 : pedra * (tem ? 0.86 : 1.0);
			cor = mix(mix(pedra, metal, 0.45), ponto, perto);
			aspero = pepita ? mix(1.0, 0.45, perto) : 1.0;
		}
	}
	ALBEDO = pra_linear(clamp(cor, 0.0, 1.0));
	ROUGHNESS = aspero;
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
