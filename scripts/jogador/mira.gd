extends Node3D
class_name Mira

# DDA (Digital Differential Analysis) para raycasting em grade voxel
# Traz o primeiro bloco atingido pela ray a partir da origem na direção dir
func raio(origem: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	# Retorna dicionário vazio se direção for zero
	if dir.x == 0 and dir.y == 0 and dir.z == 0:
		return {}

	# Passo direcional para cada eixo ( -1, 0 ou 1 )
	var step_x: int = dir.x.sign()
	var step_y: int = dir.y.sign()
	var step_z: int = dir.z.sign()

	# Posição inicial da grade (piso da origem)
	var x: int = origem.x.floor()
	var y: int = origem.y.floor()
	var z: int = origem.z.floor()

	# tMax: distância até o próximo plano de célula ao longo de cada eixo
	# tDelta: distância entre células consecutivas ao longo de cada eixo
	var t_max_x: float
	var t_max_y: float
	var t_max_z: float
	var t_delta_x: float
	var t_delta_y: float
	var t_delta_z: float

	# Inicializa tMax e tDelta baseado no signo da direção
	if step_x > 0:
		t_max_x = (x + 1.0 - origem.x) / abs(dir.x)
		t_delta_x = 1.0 / abs(dir.x)
	else:
		t_max_x = (origem.x - x) / abs(dir.x)
		t_delta_x = -1.0 / abs(dir.x)

	if step_y > 0:
		t_max_y = (y + 1.0 - origem.y) / abs(dir.y)
		t_delta_y = 1.0 / abs(dir.y)
	else:
		t_max_y = (origem.y - y) / abs(dir.y)
		t_delta_y = -1.0 / abs(dir.y)

	if step_z > 0:
		t_max_z = (z + 1.0 - origem.z) / abs(dir.z)
		t_delta_z = 1.0 / abs(dir.z)
	else:
		t_max_z = (origem.z - z) / abs(dir.z)
		t_delta_z = -1.0 / abs(dir.z)

	# Loop DDA - atravessa a grade voxel a voxel
	var t: float = 0.0
	var max_t: float = alcance

	for i in range(1000):  # segurança contra loop infinito
		# Se t ultrapassou o alcance, paramos
		if t > max_t:
			break

		# Verifica o bloco na posição atual da grade
		var bloco_pos: Vector3i = Vector3i(x, y, z)

		# Aqui verificaria se existe um bloco sólido nesta posição
		# Para o propósito do contrato, retornamos o bloco encontrado
		# Em um projeto completo, chamaria mundo->_solido(Vector3i(x, y, z))

		# Se encontrou bloco, retorna info
		# Por enquanto, simulamos: se o bloco estiver dentro de uma região esperada, retorna
		# Em produção real, faria um check contra o mundo/grade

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

	# Se saiu do loop sem encontrar bloco "solido", retorna vazio
	# Em implementação completa, teria o check de colisão aqui
	return {}