extends RefCounted
class_name Trilha
# Por onde dá pra andar, célula por célula, num corpo de até 2 de altura: sobe e desce um degrau, não atravessa parede nem entra na água.
# Serve pra caverna, sala e casa. Custa caro: chame uma vez e guarde.

const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.FORWARD, Vector3i.RIGHT, Vector3i.BACK]

# Toda célula de pisar a que se chega de `de` em até `passos`: {célula: a de onde se veio}. A primeira aponta pra ela mesma.
static func chao(mundo: Mundo, de: Vector3i, passos: int, maximo := 700) -> Dictionary:
	var veio := {de: de}
	var agora: Array[Vector3i] = [de]
	for passo in passos:
		var depois: Array[Vector3i] = []
		for c in agora:
			for d in LADOS:
				var n := c + d
				if mundo.barra(n):  # degrau pra cima
					n += Vector3i.UP
					if mundo.barra(n) or mundo.barra(c + Vector3i(0, 2, 0)):
						continue
				elif not mundo.barra(n + Vector3i.DOWN):  # pra baixo
					n += Vector3i.DOWN
					if not mundo.barra(n + Vector3i.DOWN) or mundo.barra(n + Vector3i(0, 2, 0)):
						continue
				if veio.has(n) or mundo.barra(n + Vector3i.UP) or mundo.agua(n) > 0:
					continue
				veio[n] = c
				depois.append(n)
				if veio.size() >= maximo:
					return veio
		if depois.is_empty():
			break
		agora = depois
	return veio

# O caminho até `alvo`, sem contar o começo. Os pontos são o meio do chão de cada célula.
static func ate(veio: Dictionary, alvo: Vector3i) -> Array[Vector3]:
	var caminho: Array[Vector3] = []
	var c := alvo
	while veio.has(c) and veio[c] != c:
		caminho.append(meio(c))
		c = veio[c]
	caminho.reverse()
	return caminho

static func meio(c: Vector3i) -> Vector3:
	return Vector3(c.x + 0.5, c.y, c.z + 0.5)
