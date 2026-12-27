shader_type spatial;
// O modelo.gdshader dos bichos de pele inteira (Esqueleto): a cor no vértice, e as partes que acendem sozinhas, sem outro desenho.
// UV.x = quanto a face brilha (olho, boca). UV.y = a altura dela no caminho do fogo, da barriga (perto de 0) à boca (1); 0 = não acende.
#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"
#include "res://scripts/mundo/ossos.gdshaderinc"

uniform float fogo = 0.0;    // até que altura do caminho o fogo já subiu
uniform float pisca = 0.0;   // 1 = acabou de levar uma
uniform float brasa = 0.0;   // e com que força
varying vec3 lugar;

void vertex() {
	dobrar(CUSTOM0, VERTEX, NORMAL);
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sobe = UV.y > 0.0 ? brasa * (1.0 - smoothstep(fogo - 0.05, fogo + 0.12, UV.y)) * (0.55 + 0.45 * smoothstep(fogo - 0.45, fogo, UV.y)) : 0.0;
	ALBEDO = pra_linear(COLOR.rgb);
	ROUGHNESS = 1.0;
	EMISSION = pra_linear(COLOR.rgb) * UV.x * (1.1 + brasa) + pra_linear(vec3(1.0, 0.46, 0.1)) * sobe * 1.5 + vec3(1.0, 0.92, 0.75) * pisca * 0.5;
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
