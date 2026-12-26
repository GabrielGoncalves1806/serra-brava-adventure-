extends RefCounted
class_name PoseDeRemar
# O boneco sentado no banco do barco, com um remo em cada mão.

const SENTA := -0.60   # m que o quadril desce
const COXA := -1.42    # rad
const JOELHO := 1.12

static func vestir(b: Boneco, barco: Barco) -> void:
	var puxa := -cos(barco.remada * TAU) * barco.remando  # -1 na frente, 1 com o remo atrás
	b.corpo.position = Vector3(0, SENTA, 0)
	b.corpo.rotation = Vector3.ZERO
	b.tronco.rotation = Vector3(0.10 - puxa * 0.20 * barco.remando, 0, 0)
	b.cabeca.rotation = Vector3(-b.tronco.rotation.x * 0.7, 0, 0)
	var no_tronco := (b.corpo.transform * b.tronco.transform).affine_inverse()
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		b.pernas[i].rotation = Vector3(COXA, fora * 0.14, 0)
		b.joelhos[i].rotation = Vector3(JOELHO, 0, 0)
		var mao := barco.punho(i) - Barco.ASSENTO
		PoseDeLuta.alcancar(b.bracos[i], b.cotovelos[i], Boneco.BRACO[0], Boneco.BRACO[1], no_tronco * mao, no_tronco.basis * Vector3(fora * 0.8, -0.7, -0.3), -1.0, 1.0)
