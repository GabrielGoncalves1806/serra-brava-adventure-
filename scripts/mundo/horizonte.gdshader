shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// A ilha vista de longe, além de onde a neblina fecha. Perto de quem olha ela some: ali quem aparece é a de verdade.
// É desenhada logo depois de onde a neblina fecha, na frente do que já virou só neblina: cada ponto vem pra perto na mesma direção, e na tela dá no mesmo.
// Assim também cabe no celular, em que a câmera só enxerga 74 m.

uniform vec3 neblina : source_color;
uniform float vista = 185.0;   // onde a neblina fecha
uniform float fim = 400.0;     // da câmera
uniform float claro = 1.0;     // 0 = noite
uniform float aparece = 1.0;
uniform float fecha = 1.0;     // quanto de neblina tem o que é de verdade, em `vista`: a silhueta começa nesse tom

const vec3 LUAR = vec3(0.30, 0.35, 0.47);  // a luz da noite no que é de verdade: a silhueta começa nela, e longe escurece
const float CRISTAL = 34.0;    // m: daqui pra perto a luz do farol é a do cristal de verdade

varying vec3 cor;
varying float longe;
varying flat float brilha;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	longe = length(v);
	float novo = min(vista * (1.0 + 0.06 * clamp(-v.z / 1300.0, 0.0, 1.0)), fim * 0.98);
	if (-v.z > novo) {
		v *= novo / -v.z;
	}
	cor = COLOR.rgb;
	brilha = step(COLOR.a, 0.5);  // a luz do farol: de noite não escurece com o resto
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	if (longe < (brilha > 0.5 ? CRISTAL : vista * 0.98)) {
		discard;
	}
	float chega = brilha > 0.5 ? 1.0 : smoothstep(vista * 0.98, vista + 50.0, longe);
	float ar = brilha > 0.5 ? 0.5 * claro : mix(0.38, 0.66, smoothstep(90.0, 620.0, longe));  // o ar no meio do caminho
	vec3 noite = mix(LUAR, vec3(0.13), smoothstep(vista, vista + 80.0, longe));
	vec3 corpo = brilha > 0.5 ? cor : cor * mix(noite, vec3(1.0), claro);
	vec3 dia = mix(corpo, neblina, mix(1.0, max(ar, (1.0 - chega) * fecha), aparece));
	ALBEDO = dia;
}
