extends RefCounted
class_name PoseDeAcessorio
# O corpo de quem plana com a capa e de quem sobe parede com a garra, por cima da pose de andar. quanto = 0 a 1.

# De braços abertos, segurando a asa, com as pernas pra trás.
static func planar(b: Boneco, quanto: float, t: float) -> void:
	b.tronco.rotation = b.tronco.rotation.lerp(Vector3(0.5, 0, sin(t * 1.7) * 0.05), quanto)
	b.cabeca.rotation = b.cabeca.rotation.lerp(Vector3(-0.42, 0, 0), quanto)
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		b.bracos[i].rotation = b.bracos[i].rotation.lerp(Vector3(0.12, 0, fora * (1.5 + sin(t * 2.3) * 0.05)), quanto)
		b.cotovelos[i].rotation.x = lerpf(b.cotovelos[i].rotation.x, -0.12, quanto)
		b.pernas[i].rotation = b.pernas[i].rotation.lerp(Vector3(0.62 - 0.22 * i + sin(t * 2.0 + i) * 0.05, 0, fora * 0.06), quanto)
		b.joelhos[i].rotation.x = lerpf(b.joelhos[i].rotation.x, 0.3 + 0.35 * i, quanto)

# Uma mão de cada vez, com a perna do outro lado. fase: 1 = uma mão.
static func escalar(b: Boneco, quanto: float, fase: float) -> void:
	var s := sin(fase * PI)
	b.tronco.rotation = b.tronco.rotation.lerp(Vector3(0.05, s * 0.12, s * 0.07), quanto)
	b.cabeca.rotation = b.cabeca.rotation.lerp(Vector3(-0.45, -s * 0.12, 0), quanto)
	b.corpo.position.z = 0.06 * quanto
	for i in 2:
		var lado := s if i == 0 else -s
		var fora := 1.0 if i == 0 else -1.0
		b.bracos[i].rotation = b.bracos[i].rotation.lerp(Vector3(-2.35 - lado * 0.45, 0, fora * 0.16), quanto)
		b.cotovelos[i].rotation.x = lerpf(b.cotovelos[i].rotation.x, -0.75 + lado * 0.6, quanto)
		b.pernas[i].rotation = b.pernas[i].rotation.lerp(Vector3(-0.7 + lado * 0.5, 0, fora * 0.14), quanto)
		b.joelhos[i].rotation.x = lerpf(b.joelhos[i].rotation.x, 1.15 - lado * 0.45, quanto)
