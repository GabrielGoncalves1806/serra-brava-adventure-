// A pele dobrada pelos ossos, no próprio desenho (Esqueleto). O Skeleton3D do Godot faz isto numa passada à parte, bem mais cara no OpenGL do celular.
// CUSTOM0 = os quatro ossos do vértice, cada um com o seu peso: osso + 0,998 × peso. É em ponto flutuante porque, no OpenGL do Godot, do formato de um byte só chega o primeiro dos quatro.
// Três linhas de matriz por osso.
uniform vec4 ossos[192];

void dobrar(vec4 dela, inout vec3 v, inout vec3 n) {
	vec4 peso = fract(dela) / 0.998;
	ivec4 o = ivec4(floor(dela)) * 3;
	vec4 a = ossos[o.x] * peso.x + ossos[o.y] * peso.y + ossos[o.z] * peso.z + ossos[o.w] * peso.w;
	vec4 b = ossos[o.x + 1] * peso.x + ossos[o.y + 1] * peso.y + ossos[o.z + 1] * peso.z + ossos[o.w + 1] * peso.w;
	vec4 c = ossos[o.x + 2] * peso.x + ossos[o.y + 2] * peso.y + ossos[o.z + 2] * peso.z + ossos[o.w + 2] * peso.w;
	vec4 p = vec4(v, 1.0);
	v = vec3(dot(a, p), dot(b, p), dot(c, p));
	n = normalize(vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)));
}
