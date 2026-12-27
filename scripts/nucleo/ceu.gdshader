shader_type sky;
// Céu em degradê, sol quadrado e estrelas pixeladas. Quem manda nas cores é principal.gd.

uniform vec3 alto : source_color;
uniform vec3 horizonte : source_color;
uniform vec3 brasa : source_color;
uniform vec3 neblina : source_color;
uniform vec3 sol;             // direção até o sol
uniform float poente = 0.0;   // 1 = nascendo ou se pondo
uniform float noite = 0.0;

float sorte(ivec3 p) {
	uint n = uint(p.x) * 374761393u + uint(p.y) * 668265263u + uint(p.z) * 1442695041u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

// Cada face de um cubo em volta da câmera vira uma grade; algumas casas têm estrela.
float estrelas(vec3 d) {
	vec3 a = abs(d);
	float maior = max(a.x, max(a.y, a.z));
	vec2 uv = a.y == maior ? d.xz / a.y : (a.x == maior ? d.zy / a.x : d.xy / a.z);
	int face = a.y == maior ? 0 : (a.x == maior ? (d.x > 0.0 ? 1 : 2) : (d.z > 0.0 ? 3 : 4));
	vec2 grade = uv * 70.0;
	ivec3 casa = ivec3(ivec2(floor(grade)), face);
	float quem = sorte(casa);
	vec2 meio = abs(fract(grade) - 0.5);
	float tamanho = quem < 0.004 ? 0.20 : 0.12;
	return quem < 0.022 && max(meio.x, meio.y) < tamanho ? 0.45 + 0.55 * sorte(casa.yxz) : 0.0;
}

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 cor = mix(horizonte, alto, 1.0 - exp(-h * 3.2));
	float lado = max(dot(normalize(EYEDIR.xz + vec2(0.0001)), normalize(sol.xz + vec2(0.0001))), 0.0);
	cor = mix(cor, brasa, poente * exp(-h * 4.5) * (0.35 + 0.65 * lado * lado));
	cor = mix(neblina, cor, smoothstep(0.0, 0.09, EYEDIR.y));  // o mar ao longe já é só neblina: encosta nela sem linha
	cor += estrelas(EYEDIR) * noite * smoothstep(0.02, 0.25, EYEDIR.y);
	float frente = dot(EYEDIR, sol);
	if (frente > 0.0) {
		vec3 direita = normalize(cross(sol, vec3(0.0, 1.0, 0.0)));
		vec2 p = vec2(dot(EYEDIR, direita), dot(EYEDIR, cross(direita, sol))) / frente;
		float raio = max(abs(p.x), abs(p.y));
		vec3 luz = mix(vec3(1.0, 0.95, 0.80), vec3(1.0, 0.66, 0.34), poente);
		float dia = 1.0 - noite;
		float some = 1.0 - smoothstep(0.05, 0.30, length(p));  // o brilho em volta: redondo, e some aos poucos
		cor += luz * dia * 0.26 * some * some;
		cor = mix(cor, luz * 1.7, raio < 0.055 ? dia : 0.0);
	}
	COLOR = cor;
}
