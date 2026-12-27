shader_type spatial;
// O bloco solto (Bloquinho): o desenho do chao.gdshader, mas preso no cubo, que gira na mão e no chão. COLOR.rgb = cor do bloco; COLOR.a = camada.
#include "res://scripts/mundo/luz_do_ceu.gdshaderinc"

uniform sampler2DArray camadas : filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
const vec3 COR_GRAMA = vec3(0.435, 0.620, 0.298);
varying vec3 lugar;
varying flat float camada;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camada = round(COLOR.a * 255.0);
	camada -= camada > 19.0 ? 1.0 : 0.0;  // da QUEIMADA em diante o número da camada é um a menos que o do bloco, como no chao.gdshader
}

void fragment() {
	vec4 desenho = texture(camadas, vec3(UV, camada));
	vec3 cor = camada == 2.0 ? mix(COLOR.rgb, COR_GRAMA, desenho.a) : COLOR.rgb;  // a grama que escorre na borda
	ALBEDO = pra_linear(min(cor * desenho.rgb * 1.992, 1.0));
	ROUGHNESS = 1.0;
	AO = ceu(lugar);
	AO_LIGHT_AFFECT = 0.0;
}
