shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Onde o golpe do ogro vai cair, com a mesma conta do Ataque. x = pro lado, y = pra frente, em metros, a partir dele.

uniform int forma = 0;          // 0 círculo, 1 arco com miolo, 2 faixa, 3 rachadura que fica depois
uniform vec3 de;
uniform vec2 rumo = vec2(0.0, 1.0);
uniform float longe = 2.5;      // círculo: a que distância cai
uniform float raio = 1.5;       // círculo e arco: até onde
uniform float miolo = 0.0;
uniform float meio_arco = 2.0;  // rad
uniform float meia_largura = 1.0;
uniform float p = 0.0;          // 0 a 1, quanto do aviso já foi
uniform float presa = 0.0;      // 1 = a mira travou
uniform float segura = 0.0;     // mais que 0 = ele parou no alto, segurando: pisca em amarelo
varying vec2 chao;

void vertex() {
	vec2 d = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - de.xz;
	chao = vec2(d.x * rumo.y - d.y * rumo.x, dot(d, rumo));
}

void fragment() {
	float dentro;  // m até a beirada, positivo dentro
	float cheio;   // 0 no começo do golpe, 1 onde ele acaba
	if (forma == 0 || forma == 3) {
		float r = length(chao - vec2(0.0, longe));
		dentro = raio - r;
		cheio = r / raio;
	} else if (forma == 1) {
		float r = length(chao);
		float lado = (meio_arco - abs(atan(chao.x, chao.y))) * r;
		dentro = min(min(raio - r, r - miolo), lado);
		cheio = (r - miolo) / (raio - miolo);
	} else {
		dentro = min(min(meia_largura - abs(chao.x), raio - chao.y), chao.y);
		cheio = chao.y / raio;
	}
	if (dentro < 0.0) {
		discard;
	}
	if (forma == 3) {
		vec2 q = chao - vec2(0.0, longe);
		float volta = atan(q.x, q.y) * 1.2732;  // 8 riscos
		float qual = floor(volta + 0.5);
		float torto = sin(cheio * 9.0 + qual * 2.4) * 0.1;
		float risco = abs(volta - qual + torto) * cheio;
		float ate = 0.62 + 0.36 * fract(qual * 0.618 + 0.3);
		if (cheio > ate || (risco > 0.075 * (1.0 - cheio / ate) + 0.012 && cheio > 0.2)) {
			discard;
		}
		ALBEDO = vec3(0.09, 0.07, 0.06);
		ALPHA = 0.8 * (1.0 - p);
	} else {
		float beirada = 1.0 - smoothstep(0.1, 0.16, dentro);
		float enche = 1.0 - smoothstep(p - 0.03, p, cheio);
		ALBEDO = mix(vec3(1.0, 0.36, 0.06), vec3(0.86, 0.04, 0.03), presa);
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.8, 0.05), segura);
		ALPHA = max(beirada * 0.95, 0.2 + enche * mix(0.34, 0.42, presa));
	}
}
