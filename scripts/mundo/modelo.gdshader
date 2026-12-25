shader_type spatial;
// O material de tudo que não é chão: a cor vem no vértice. Embaixo da terra a luz do dia não chega.
#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform float aspereza = 1.0;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	ROUGHNESS = aspereza;
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
