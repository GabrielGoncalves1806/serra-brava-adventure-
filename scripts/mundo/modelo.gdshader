shader_type spatial;
// O material de tudo que não é chão: a cor vem no vértice. Embaixo da terra a luz do dia não chega.
#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform float aspereza = 1.0;
uniform float ate_ela = 0.0;  // ver Malha.material_que_some
varying vec3 lugar;

void vertex() {
	if (ate_ela > 0.0) {  // entre a lente e quem joga, num tubo de 1,1 m de raio: o triângulo inteiro se fecha
		vec3 meio = (MODELVIEW_MATRIX * vec4(UV, UV2.x, 1.0)).xyz;
		if (-meio.z < ate_ela && length(meio.xy + vec2(0.0, 0.25)) < 1.1) VERTEX = vec3(0.0);
	}
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = pra_linear(COLOR.rgb);
	ROUGHNESS = COLOR.a < 0.002 ? 0.35 : aspereza;  // o polido, marcado no vértice: Malha.num_so
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
