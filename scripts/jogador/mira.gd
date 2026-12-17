extends Node3D
class_name Mira

# Sinal de um número: -1, 0 ou 1
func sgn(v: float) -> int:
	if v > 0: return 1
	if v < 0: return -1
	return 0

# DDA (Digital Differential Analysis) para raycasting em grade voxel
# Traz o primeiro bloco atingido pela ray a partir da origem na direção dir
func raio(origem: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	# Retorna dicionário vazio se direção for zero
	if dir.x == 0 and dir.y == 0 and dir.z == 0:
		return {}

	# Passo direcional para cada eixo: -1, 0 ou 1
	var step_x: int = sgn(dir.x)
	var step_y: int = sgn(dir.y)
	var step_z: int = sgn(dir.z)

	# Posição inicial da grade (piso da origem)
	var x: int = floor(origem.x)
	var y: int = floor(origem.y)
	var z: int = floor(origem.z)

	# tMax: distância até o próximo plano de célula ao longo de cada eixo
	# tDelta: distância entre células consecutivas ao longo de cada eixo
	var t_max_x: float
	var t_max_y: float
	var t_max_z: float
	var t_delta_x: float
	var t_delta_y: float
	var t_delta_z: float

	# Inicializa tMax e tDelta baseado na direção
	if dir.x > 0:
		t_max_x = (floor(origem.x) + 1.0 - origem.x) / abs(dir.x)
		t_delta_x = 1.0 / abs(dir.x)
	else:
		t_max_x = (origem.x - floor(origem.x)) / abs(dir.x)
		t_delta_x = -1.0 / abs(dir.x)

	if dir.y > 0:
		t_max_y = (floor(origem.y) + 1.0 - origem.y) / abs(dir.y)
		t_delta_y = 1.0 / abs(dir.y)
	else:
		t_max_y = (origem.y - floor(origem.y)) / abs(dir.y)
		t_delta_y = -1.0 / abs(dir.y)

	if dir.z > 0:
		t_max_z = (floor(origem.z) + 1.0 - origem.z) / abs(dir.z)
		t_delta_z = 1.0 / abs(dir.z)
	else:
		t_max_z = (origem.z - floor(origem.z)) / abs(dir.z)
		t_delta_z = -1.0 / abs(dir.z)

	# Loop DDA - atravessa a grade voxel a voxel
	var t: float = 0.0
	var max_t: float = alcance
	var found_pos: Vector3i = Vector3i(-1, -1, -1)

	for i in range(1000):  # segurança contra loop infinito
		# Se t ultrapassou o alcance, paramos
		if t > max_t:
			break

		# Verifica o bloco na posição atual da grade
		var pos_atual: Vector3i = Vector3i(x, y, z)

		# Armazena a posição do bloco encontrado
		found_pos = pos_atual

		# Avança para o próximo bloco da grade
		x += step_x
		y += step_y
		z += step_z

		# Atualiza tMax para o eixo que atingiu primeiro
		if t_max_x < t_max_y and t_max_x < t_max_z:
			t_max_x += t_delta_x
			t = t_max_x
		elif t_max_y < t_max_z:
			t_max_y += t_delta_y
			t = t_max_y
		else:
			t_max_z += t_delta_z
			t = t_max_z

	# Retorna a posição do bloco encontrado (ou último conhecido)
	var resultado: Dictionary = {}
	resultado["bloco"] = found_pos
	return resultado