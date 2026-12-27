extends RefCounted
class_name PoseDeEscada
# O boneco na escada de corda: mão e pé vão de degrau em degrau, um lado de cada vez, e ficam parados nele enquanto o corpo sobe.

const VAO := 0.5            # m entre os degraus
const MAO := 1.34           # m do pé até onde a mão segura, no meio do passo
const PE := 0.16
const SOLTA := 0.72         # da passada: até aqui a mão está presa, daí em diante vai pro degrau de cima

# altura = y do pé no mundo; longe = m do corpo até a escada, pra frente.
static func vestir(b: Boneco, altura: float, longe: float) -> void:
	b.tronco.rotation = Vector3(0.05, sin(altura / VAO * PI) * 0.07, 0)
	b.cabeca.rotation = Vector3(-0.22, 0, 0)
	var no_tronco := (b.corpo.transform * b.tronco.transform).affine_inverse()
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		var mao := Vector3(fora * 0.19, MAO + _passo(altura, i * 0.5), longe - 0.03)
		PoseDeLuta.alcancar(b.bracos[i], b.cotovelos[i], Boneco.BRACO[0], Boneco.BRACO[1], no_tronco * mao, no_tronco.basis * Vector3(fora * 0.8, -0.8, -0.3), -1.0, 1.0)
		var pe := Vector3(fora * 0.12, PE + _passo(altura, 0.5 - i * 0.5), longe - 0.10)
		PoseDeLuta.alcancar(b.pernas[i], b.joelhos[i], Boneco.PERNA[0], Boneco.PERNA[1], pe - b.corpo.position, Vector3(fora * 0.45, 0, 1), 1.0, 1.0)

# Quanto ela está acima ou abaixo do meio: desce junto com a escada, e volta depressa pro degrau de cima.
static func _passo(altura: float, atraso: float) -> float:
	var p := fposmod(altura / (VAO * 2.0) + atraso, 1.0)
	var quanto := p / SOLTA if p < SOLTA else 1.0 - smoothstep(SOLTA, 1.0, p)
	return (0.5 - quanto) * VAO * 2.0 * SOLTA
