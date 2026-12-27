shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// O jato de fogo do dragão, numa malha só: línguas facetadas que nascem na garganta, descem até encostar e daí correm. Quem move tudo é este shader: o processador só diz de onde, até onde e quanto já saiu.
// CUSTOM0 = {fase, volta, tipo, sorte} da língua: tipo 0 = jato, 1 = miolo, 2 = brasa que voa, 3 = labareda no chão, 4 = chão em brasa. VERTEX.z = da raiz (0) à ponta (1). UV.x = a face, pra luz de cada lado.

uniform vec3 boca;            // contado do pé dele, no mundo
uniform vec3 encosta;         // onde o jato encosta: no chão, ou na coluna
uniform vec3 rumo = vec3(0.0, 0.0, 1.0);
uniform float total = 1.0;    // m da garganta até o fim do fogo
uniform float vai = 0.0;      // m do pé dele até onde o golpe chegou
uniform float saiu = 0.0;     // quantas vezes o jato inteiro já se renovou
uniform float fechou = 1e6;   // o `saiu` da hora em que ele fechou a boca
uniform float ha = 0.0;       // s desde que começou
uniform float parou = 0.0;    // s desde que fechou a boca
uniform float direto = 0.0;   // 1 = de cima: abre em roda de `raio` m onde bate
uniform float raio = 2.0;
uniform float coluna = 0.0;   // 1 = bateu numa coluna: abre pros lados e pra cima nela
varying vec3 tinta;

vec3 calor(float c) {         // 1 = miolo, quase branco; 0 = ponta que apaga
	vec3 a = mix(vec3(0.62, 0.07, 0.02), vec3(0.93, 0.22, 0.03), smoothstep(0.0, 0.28, c));
	a = mix(a, vec3(1.0, 0.52, 0.08), smoothstep(0.24, 0.5, c));
	a = mix(a, vec3(1.0, 0.82, 0.28), smoothstep(0.46, 0.74, c));
	return mix(a, vec3(1.0, 0.98, 0.86), smoothstep(0.72, 0.95, c));
}

vec3 pro_motor(vec3 c) {      // no OpenGL a conta é em sRGB
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return pow(c, vec3(2.2)) * 1.35;
#endif
}

void vertex() {
	float fase = CUSTOM0.x;
	float volta = CUSTOM0.y;
	float tipo = CUSTOM0.z;
	float sorte = CUSTOM0.w;
	float solta = fract(volta * 7.31 + sorte * 3.7);   // do meio (0) à beira (1)
	vec3 sobe = vec3(0.0, 1.0, 0.0);
	vec3 lado = normalize(cross(rumo, sobe));
	float desce = max(length(encosta - boca), 0.01);
	vec3 pra = (encosta - boca) / desce;
	vec3 p;
	vec3 dir;
	float larga;
	float longa;
	float grossa = 1.0;                                // só o chão em brasa é chato
	float quente;
	bool some = false;
	if (tipo < 1.5) {
		float anda = 0.85 + 0.3 * sorte;
		float u = fract(saiu * anda + fase);
		some = floor(saiu * anda + fase) > floor(fechou * anda + fase);   // sairia depois que ele fechou a boca
		float s = u * total;
		float depois = max(s - desce, 0.0);            // m andados depois de encostar
		float solo = smoothstep(-0.5, 0.6, s - desce);
		float g = volta * 6.2832 + ha * (2.0 + 3.0 * sorte);
		float raiz = mix(1.0, 0.3, step(0.5, tipo)) * sqrt(solta);
		// a segunda perna: corre a faixa, abre em roda no chão, ou se espalha na coluna
		vec3 roda = rumo * cos(volta * 6.2832) + lado * sin(volta * 6.2832);
		vec3 leque = normalize(lado * cos(volta * 6.2832) + sobe * (0.55 + 0.85 * sin(volta * 6.2832)) - rumo * 0.1);
		vec3 segue = normalize(mix(mix(rumo, roda, direto), leque, coluna));
		vec3 eixo = normalize(mix(pra, segue, solo));
		vec3 cima = normalize(cross(lado, pra));
		cima *= sign(cima.y + 0.001);
		vec3 no_ar = (lado * cos(g) + cima * sin(g)) * raiz * mix(0.05, 0.34, smoothstep(0.0, desce, s));
		float altura = (0.5 + 0.5 * sin(g)) * raiz;
		vec3 no_chao = lado * cos(g) * raiz * 0.95 * (1.0 - coluna) * (1.0 - direto) + sobe * (0.1 + 0.75 * altura) * (1.0 - coluna);
		p = boca + pra * min(s, desce) + segue * depois + mix(no_ar, no_chao, solo);
		dir = eixo + mix(no_ar * 0.8, sobe * (0.25 + 0.6 * altura) + lado * cos(g) * 0.25, solo) + lado * sin(ha * 15.0 + sorte * 40.0) * 0.12;
		float cresce = smoothstep(0.0, 0.22, u);
		float acaba = 1.0 - smoothstep(0.82, 1.0, u);
		larga = mix(0.05, 0.15, cresce) * mix(1.0, 1.35, solo) * mix(1.0, 0.7, step(0.5, tipo)) * (0.7 + 0.6 * sorte) * acaba;
		longa = mix(0.4, 1.25, cresce) * (0.75 + 0.6 * sorte) * mix(1.0, 0.85, solo) * mix(0.35, 1.0, acaba);
		quente = mix(0.98 - 0.3 * raiz - 0.2 * u - 0.3 * altura * solo, 1.12 - 0.22 * u, step(0.5, tipo)) - VERTEX.z * 0.55;
	} else if (tipo < 2.5) {                           // brasa: sobe do jato, e fica voando depois dele
		float v = ha * (0.55 + 0.4 * sorte) + fase;
		float d = fract(fase * 7.3 + floor(v) * 0.37) * total;
		v = fract(v);
		p = boca + pra * min(d, desce) + mix(rumo * max(d - desce, 0.0), vec3(0.0), max(direto, coluna)) + lado * (volta * 2.0 - 1.0) * (0.4 + v * 1.3) + sobe * (0.2 + v * (1.4 + sorte * 1.8)) + rumo * v * 0.8;
		dir = vec3(sin(ha * 9.0 + sorte * 30.0), 1.4, cos(ha * 7.0 + sorte * 20.0));
		larga = 0.055 * (1.0 - v);
		longa = 0.17 * (1.0 - v);
		quente = 0.85 - v * 0.6;
		some = parou > 1.0 || ha < 0.12;
	} else {                                           // o chão: acende quando o jato passa, e dura mais um pouco
		float comeca = dot(encosta, rumo) - 0.5;
		float d = mix(mix(comeca, max(vai, comeca), fase), comeca + 0.5, direto);
		vec3 onde = rumo * d + mix(lado * (volta * 2.0 - 1.0) * 1.05, (rumo * cos(volta * 6.2832) + lado * sin(volta * 6.2832)) * raio * sqrt(fase), direto);
		float cheio = mix(clamp((vai - comeca) / 7.0, 0.25, 1.0), 1.0, direto);   // faixa curta, menos fogo: senão empilha
		float viva = step(solta, cheio) * step(d, vai + 0.05) * (1.0 - smoothstep(0.25, 1.1, parou * (0.8 + 0.5 * sorte)));
		some = viva < 0.01;
		if (tipo < 3.5) {
			p = onde + sobe * 0.02;
			dir = sobe + lado * sin(ha * 8.0 + sorte * 30.0) * 0.3 + rumo * 0.2;
			larga = (0.1 + 0.08 * sorte) * viva;
			longa = (0.45 + 0.7 * sorte) * (0.65 + 0.35 * sin(ha * (13.0 + 9.0 * sorte) + sorte * 50.0)) * viva;
			quente = 0.9 - VERTEX.z * 0.75;
		} else {
			p = onde + sobe * (0.03 + 0.01 * sorte);
			dir = rumo * cos(sorte * 6.2832) + lado * sin(sorte * 6.2832);
			larga = 0.12 + 0.12 * sorte;
			longa = 0.4 + 0.5 * sorte;
			grossa = 0.03;
			larga *= smoothstep(0.0, 0.3, viva);
			quente = 0.4 * viva + 0.08 * sin(ha * 11.0 + sorte * 30.0);
		}
	}
	dir = normalize(dir);
	vec3 e1 = normalize(cross(dir, abs(dir.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : sobe));
	vec3 e2 = cross(dir, e1);
	vec3 q = p + (e1 * VERTEX.x + e2 * VERTEX.y * grossa) * larga + dir * VERTEX.z * longa;
	q += e1 * VERTEX.z * VERTEX.z * sin(ha * 13.0 + sorte * 25.0) * larga * step(tipo, 3.5);
	VERTEX = some ? vec3(0.0, -50.0, 0.0) : q;
	tinta = pro_motor(calor(clamp(quente + (UV.x - 0.5) * 0.16, 0.0, 1.0)));
}

void fragment() {
	ALBEDO = tinta;
}
