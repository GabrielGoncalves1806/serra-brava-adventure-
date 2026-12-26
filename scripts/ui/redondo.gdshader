shader_type canvas_item;
// Recorta em círculo tudo o que o nó desenha, sem textura a mais.

uniform vec2 meio;
uniform float raio;
varying vec2 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	COLOR.a *= clamp(raio - distance(lugar, meio), 0.0, 1.0);
}
