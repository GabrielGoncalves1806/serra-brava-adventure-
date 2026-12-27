extends RefCounted
class_name Caracol
# A escada que roda por dentro do tronco: a sala da entrada sobe até a rua com a mesma forma, e os degraus vão encostados na parede, com o meio aberto. Só conta.
# Contado do eixo do tronco: (0, 0) é a célula do meio, y 0 o chão da sala. Sai-se em cima no chão de `desce` + 1, pra um dos quatro lados.

const VOLTA := 18           # degraus: quem está embaixo de um tem a volta inteira de altura
const OCO := 1.9            # m do meio sem degrau
const RAIO := 7.4           # m do eixo até o lado de fora da casca do tronco
const PORTA := 9            # células do eixo até onde se fica de pé lá fora
const LIVRE := 5            # os primeiros degraus não podem tapar a saída pro salão, que é no norte
const LADOS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]  # pra onde a porta de cima pode dar

# Pra que lado se sai lá em cima.
static func rumo(desce: int) -> Vector2i:
	for lado in LADOS:
		var bom := true
		for k in range(1, LIVRE + 1):
			bom = bom and absf(angle_difference(_giro(k, desce, lado), -PI / 2.0)) > 0.75
		if bom:
			return lado
	return LADOS[0]

# Em que ângulo fica o degrau k. O último, desce + 1, fica na frente da porta.
static func _giro(k: int, desce: int, lado: Vector2i) -> float:
	return Vector2(lado).angle() - (desce + 1 - k) * TAU / VOLTA

# Os degraus, cada um com um bloco de altura: em cima do bloco k - 1 se pisa em k. celulas = as da sala, contadas do eixo.
static func degraus(celulas: Array[Vector2i], desce: int) -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	var lado := rumo(desce)
	var comeco := _giro(0, desce, lado)
	for c in celulas:
		if Vector2(c).length() < OCO:
			continue
		var k := posmod(roundi((Vector2(c).angle() - comeco) / TAU * VOLTA), VOLTA)
		while k <= desce + 1:
			if k > 0:
				lista.append(Vector3i(c.x, k - 1, c.y))
			k += VOLTA
	return lista

# Onde se fica de pé do lado de fora, na frente da porta do tronco.
static func porta(desce: int) -> Vector3i:
	var lado := rumo(desce)
	return Vector3i(lado.x * PORTA, desce + 1, lado.y * PORTA)
