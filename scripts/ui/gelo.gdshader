shader_type canvas_item;
// Geada que entra pelas beiradas da tela quando o calor acaba.

uniform float quanto = 0.0;

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 beira = min(UV, 1.0 - UV) * vec2(1.6, 1.0);
	vec2 caco = floor(UV * vec2(64.0, 36.0));  // facetas, não borrão
	float d = min(beira.x, beira.y) + (sorte(caco) - 0.5) * 0.07;
	float gelo = 1.0 - smoothstep(0.0, 0.05 + 0.26 * quanto, d);
	COLOR = vec4(mix(vec3(0.72, 0.86, 0.98), vec3(1.0), sorte(caco + 3.0) * 0.6), gelo * quanto * 0.75);
}
