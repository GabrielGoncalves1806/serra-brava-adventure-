shader_type spatial;
render_mode cull_disabled;
// Fio de cobre. Ligado, um brilho corre por ele de tempo em tempo. UV.x = metros.

uniform float ligado = 0.0;

void fragment() {
	ALBEDO = vec3(0.62, 0.23, 0.07);
	METALLIC = 0.25;
	ROUGHNESS = 0.45;
	float onda = fract(UV.x * 0.16 - TIME * 0.7);
	EMISSION = vec3(1.0, 0.72, 0.28) * ligado * (0.10 + 1.6 * smoothstep(0.90, 1.0, onda));
}
