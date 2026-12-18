extends RefCounted

const TERRA := 2

func _mundo_com_blocos(blocos: Array) -> Object:
	var script: Script = load("res://scripts/mundo/mundo.gd")
	var m: Object = script.new()
	for b in blocos:
		var p: Array = b[0]
		var id: int = b[1]
		m.call("definir_bloco", Vector3i(p[0], p[1], p[2]), id)
	return m

func _corpo(mundo: Object, x: float, y: float, z: float) -> Object:
	var script: Script = load("res://scripts/jogador/corpo_voxel.gd")
	var c: Object = script.new()
	c.mundo = mundo
	c.position = Vector3(x, y, z)
	return c

func test_nao_atravessa_parede() -> bool:
	var m: Object = _mundo_com_blocos([
		[[1, 0, 0], TERRA],
		[[1, 1, 0], TERRA],
	])
	var c: Object = _corpo(m, 0.5, 0, 0.5)
	c.call("mover", Vector3(5, 0, 0), 0.2)
	return abs(c.position.x - 0.5) < 0.01 and abs(c.position.y - 0) < 0.01

func test_sobe_1_bloco() -> bool:
	var m: Object = _mundo_com_blocos([
		[[1, 0, 0], TERRA],
	])
	var c: Object = _corpo(m, 0.5, 0, 0.5)
	c.call("mover", Vector3(5, 0, 0), 0.2)
	return c.position.y >= 1.0

func test_nao_sobe_2() -> bool:
	var m: Object = _mundo_com_blocos([
		[[1, 0, 0], TERRA],
		[[1, 1, 0], TERRA],
	])
	var c: Object = _corpo(m, 0.5, 0, 0.5)
	c.call("mover", Vector3(5, 0, 0), 0.2)
	return abs(c.position.y - 0) < 0.01

func _desce_e_andou(desejo: Vector3) -> bool:
	# Piso grande em y=0 (21x21) para garantir que o corpo nunca sai do piso
	var m: Object = _mundo_com_blocos([
		# y=0 floor - área 21x21
		[[-10, 0, -10], TERRA], [[-9, 0, -10], TERRA], [[-8, 0, -10], TERRA], [[-7, 0, -10], TERRA], [[-6, 0, -10], TERRA], [[-5, 0, -10], TERRA], [[-4, 0, -10], TERRA], [[-3, 0, -10], TERRA], [[-2, 0, -10], TERRA], [[-1, 0, -10], TERRA], [[0, 0, -10], TERRA], [[1, 0, -10], TERRA], [[2, 0, -10], TERRA], [[3, 0, -10], TERRA], [[4, 0, -10], TERRA], [[5, 0, -10], TERRA], [[6, 0, -10], TERRA], [[7, 0, -10], TERRA], [[8, 0, -10], TERRA], [[9, 0, -10], TERRA], [[10, 0, -10], TERRA],
		[[-10, 0, -9], TERRA], [[-9, 0, -9], TERRA], [[-8, 0, -9], TERRA], [[-7, 0, -9], TERRA], [[-6, 0, -9], TERRA], [[-5, 0, -9], TERRA], [[-4, 0, -9], TERRA], [[-3, 0, -9], TERRA], [[-2, 0, -9], TERRA], [[-1, 0, -9], TERRA], [[0, 0, -9], TERRA], [[1, 0, -9], TERRA], [[2, 0, -9], TERRA], [[3, 0, -9], TERRA], [[4, 0, -9], TERRA], [[5, 0, -9], TERRA], [[6, 0, -9], TERRA], [[7, 0, -9], TERRA], [[8, 0, -9], TERRA], [[9, 0, -9], TERRA], [[10, 0, -9], TERRA],
		[[-10, 0, -8], TERRA], [[-9, 0, -8], TERRA], [[-8, 0, -8], TERRA], [[-7, 0, -8], TERRA], [[-6, 0, -8], TERRA], [[-5, 0, -8], TERRA], [[-4, 0, -8], TERRA], [[-3, 0, -8], TERRA], [[-2, 0, -8], TERRA], [[-1, 0, -8], TERRA], [[0, 0, -8], TERRA], [[1, 0, -8], TERRA], [[2, 0, -8], TERRA], [[3, 0, -8], TERRA], [[4, 0, -8], TERRA], [[5, 0, -8], TERRA], [[6, 0, -8], TERRA], [[7, 0, -8], TERRA], [[8, 0, -8], TERRA], [[9, 0, -8], TERRA], [[10, 0, -8], TERRA],
		[[-10, 0, -7], TERRA], [[-9, 0, -7], TERRA], [[-8, 0, -7], TERRA], [[-7, 0, -7], TERRA], [[-6, 0, -7], TERRA], [[-5, 0, -7], TERRA], [[-4, 0, -7], TERRA], [[-3, 0, -7], TERRA], [[-2, 0, -7], TERRA], [[-1, 0, -7], TERRA], [[0, 0, -7], TERRA], [[1, 0, -7], TERRA], [[2, 0, -7], TERRA], [[3, 0, -7], TERRA], [[4, 0, -7], TERRA], [[5, 0, -7], TERRA], [[6, 0, -7], TERRA], [[7, 0, -7], TERRA], [[8, 0, -7], TERRA], [[9, 0, -7], TERRA], [[10, 0, -7], TERRA],
		[[-10, 0, -6], TERRA], [[-9, 0, -6], TERRA], [[-8, 0, -6], TERRA], [[-7, 0, -6], TERRA], [[-6, 0, -6], TERRA], [[-5, 0, -6], TERRA], [[-4, 0, -6], TERRA], [[-3, 0, -6], TERRA], [[-2, 0, -6], TERRA], [[-1, 0, -6], TERRA], [[0, 0, -6], TERRA], [[1, 0, -6], TERRA], [[2, 0, -6], TERRA], [[3, 0, -6], TERRA], [[4, 0, -6], TERRA], [[5, 0, -6], TERRA], [[6, 0, -6], TERRA], [[7, 0, -6], TERRA], [[8, 0, -6], TERRA], [[9, 0, -6], TERRA], [[10, 0, -6], TERRA],
		[[-10, 0, -5], TERRA], [[-9, 0, -5], TERRA], [[-8, 0, -5], TERRA], [[-7, 0, -5], TERRA], [[-6, 0, -5], TERRA], [[-5, 0, -5], TERRA], [[-4, 0, -5], TERRA], [[-3, 0, -5], TERRA], [[-2, 0, -5], TERRA], [[-1, 0, -5], TERRA], [[0, 0, -5], TERRA], [[1, 0, -5], TERRA], [[2, 0, -5], TERRA], [[3, 0, -5], TERRA], [[4, 0, -5], TERRA], [[5, 0, -5], TERRA], [[6, 0, -5], TERRA], [[7, 0, -5], TERRA], [[8, 0, -5], TERRA], [[9, 0, -5], TERRA], [[10, 0, -5], TERRA],
		[[-10, 0, -4], TERRA], [[-9, 0, -4], TERRA], [[-8, 0, -4], TERRA], [[-7, 0, -4], TERRA], [[-6, 0, -4], TERRA], [[-5, 0, -4], TERRA], [[-4, 0, -4], TERRA], [[-3, 0, -4], TERRA], [[-2, 0, -4], TERRA], [[-1, 0, -4], TERRA], [[0, 0, -4], TERRA], [[1, 0, -4], TERRA], [[2, 0, -4], TERRA], [[3, 0, -4], TERRA], [[4, 0, -4], TERRA], [[5, 0, -4], TERRA], [[6, 0, -4], TERRA], [[7, 0, -4], TERRA], [[8, 0, -4], TERRA], [[9, 0, -4], TERRA], [[10, 0, -4], TERRA],
		[[-10, 0, -3], TERRA], [[-9, 0, -3], TERRA], [[-8, 0, -3], TERRA], [[-7, 0, -3], TERRA], [[-6, 0, -3], TERRA], [[-5, 0, -3], TERRA], [[-4, 0, -3], TERRA], [[-3, 0, -3], TERRA], [[-2, 0, -3], TERRA], [[-1, 0, -3], TERRA], [[0, 0, -3], TERRA], [[1, 0, -3], TERRA], [[2, 0, -3], TERRA], [[3, 0, -3], TERRA], [[4, 0, -3], TERRA], [[4, 0, -3], TERRA], [[5, 0, -3], TERRA], [[6, 0, -3], TERRA], [[7, 0, -3], TERRA], [[8, 0, -3], TERRA], [[9, 0, -3], TERRA], [[10, 0, -3], TERRA],
		[[-10, 0, -2], TERRA], [[-9, 0, -2], TERRA], [[-8, 0, -2], TERRA], [[-7, 0, -2], TERRA], [[-6, 0, -2], TERRA], [[-5, 0, -2], TERRA], [[-4, 0, -2], TERRA], [[-3, 0, -2], TERRA], [[-2, 0, -2], TERRA], [[-1, 0, -2], TERRA], [[0, 0, -2], TERRA], [[1, 0, -2], TERRA], [[2, 0, -2], TERRA], [[3, 0, -2], TERRA], [[4, 0, -2], TERRA], [[5, 0, -2], TERRA], [[6, 0, -2], TERRA], [[7, 0, -2], TERRA], [[8, 0, -2], TERRA], [[9, 0, -2], TERRA], [[10, 0, -2], TERRA],
		[[-10, 0, -1], TERRA], [[-9, 0, -1], TERRA], [[-8, 0, -1], TERRA], [[-7, 0, -1], TERRA], [[-6, 0, -1], TERRA], [[-5, 0, -1], TERRA], [[-4, 0, -1], TERRA], [[-3, 0, -1], TERRA], [[-2, 0, -1], TERRA], [[-1, 0, -1], TERRA], [[0, 0, -1], TERRA], [[1, 0, -1], TERRA], [[2, 0, -1], TERRA], [[3, 0, -1], TERRA], [[4, 0, -1], TERRA], [[5, 0, -1], TERRA], [[6, 0, -1], TERRA], [[7, 0, -1], TERRA], [[8, 0, -1], TERRA], [[9, 0, -1], TERRA], [[10, 0, -1], TERRA],
		[[-10, 0, 0], TERRA], [[-9, 0, 0], TERRA], [[-8, 0, 0], TERRA], [[-7, 0, 0], TERRA], [[-6, 0, 0], TERRA], [[-5, 0, 0], TERRA], [[-4, 0, 0], TERRA], [[-3, 0, 0], TERRA], [[-2, 0, 0], TERRA], [[-1, 0, 0], TERRA], [[0, 0, 0], TERRA], [[1, 0, 0], TERRA], [[2, 0, 0], TERRA], [[3, 0, 0], TERRA], [[4, 0, 0], TERRA], [[5, 0, 0], TERRA], [[6, 0, 0], TERRA], [[7, 0, 0], TERRA], [[8, 0, 0], TERRA], [[9, 0, 0], TERRA], [[10, 0, 0], TERRA],
		[[-10, 0, 1], TERRA], [[-9, 0, 1], TERRA], [[-8, 0, 1], TERRA], [[-7, 0, 1], TERRA], [[-6, 0, 1], TERRA], [[-5, 0, 1], TERRA], [[-4, 0, 1], TERRA], [[-3, 0, 1], TERRA], [[-2, 0, 1], TERRA], [[-1, 0, 1], TERRA], [[0, 0, 1], TERRA], [[1, 0, 1], TERRA], [[2, 0, 1], TERRA], [[3, 0, 1], TERRA], [[4, 0, 1], TERRA], [[5, 0, 1], TERRA], [[6, 0, 1], TERRA], [[7, 0, 1], TERRA], [[8, 0, 1], TERRA], [[9, 0, 1], TERRA], [[10, 0, 1], TERRA],
		[[-10, 0, 2], TERRA], [[-9, 0, 2], TERRA], [[-8, 0, 2], TERRA], [[-7, 0, 2], TERRA], [[-6, 0, 2], TERRA], [[-5, 0, 2], TERRA], [[-4, 0, 2], TERRA], [[-3, 0, 2], TERRA], [[-2, 0, 2], TERRA], [[-1, 0, 2], TERRA], [[0, 0, 2], TERRA], [[1, 0, 2], TERRA], [[2, 0, 2], TERRA], [[3, 0, 2], TERRA], [[4, 0, 2], TERRA], [[5, 0, 2], TERRA], [[6, 0, 2], TERRA], [[7, 0, 2], TERRA], [[8, 0, 2], TERRA], [[9, 0, 2], TERRA], [[10, 0, 2], TERRA],
		[[-10, 0, 3], TERRA], [[-9, 0, 3], TERRA], [[-8, 0, 3], TERRA], [[-7, 0, 3], TERRA], [[-6, 0, 3], TERRA], [[-5, 0, 3], TERRA], [[-4, 0, 3], TERRA], [[-3, 0, 3], TERRA], [[-2, 0, 3], TERRA], [[-1, 0, 3], TERRA], [[0, 0, 3], TERRA], [[1, 0, 3], TERRA], [[2, 0, 3], TERRA], [[3, 0, 3], TERRA], [[4, 0, 3], TERRA], [[5, 0, 3], TERRA], [[6, 0, 3], TERRA], [[7, 0, 3], TERRA], [[8, 0, 3], TERRA], [[9, 0, 3], TERRA], [[10, 0, 3], TERRA],
		[[-10, 0, 4], TERRA], [[-9, 0, 4], TERRA], [[-8, 0, 4], TERRA], [[-7, 0, 4], TERRA], [[-6, 0, 4], TERRA], [[-5, 0, 4], TERRA], [[-4, 0, 4], TERRA], [[-3, 0, 4], TERRA], [[-2, 0, 4], TERRA], [[-1, 0, 4], TERRA], [[0, 0, 4], TERRA], [[1, 0, 4], TERRA], [[2, 0, 4], TERRA], [[3, 0, 4], TERRA], [[4, 0, 4], TERRA], [[5, 0, 4], TERRA], [[6, 0, 4], TERRA], [[7, 0, 4], TERRA], [[8, 0, 4], TERRA], [[9, 0, 4], TERRA], [[10, 0, 4], TERRA],
		[[-10, 0, 5], TERRA], [[-9, 0, 5], TERRA], [[-8, 0, 5], TERRA], [[-7, 0, 5], TERRA], [[-6, 0, 5], TERRA], [[-5, 0, 5], TERRA], [[-4, 0, 5], TERRA], [[-3, 0, 5], TERRA], [[-2, 0, 5], TERRA], [[-1, 0, 5], TERRA], [[0, 0, 5], TERRA], [[1, 0, 5], TERRA], [[2, 0, 5], TERRA], [[3, 0, 5], TERRA], [[4, 0, 5], TERRA], [[5, 0, 5], TERRA], [[6, 0, 5], TERRA], [[7, 0, 5], TERRA], [[8, 0, 5], TERRA], [[9, 0, 5], TERRA], [[10, 0, 5], TERRA],
		[[-10, 0, 6], TERRA], [[-9, 0, 6], TERRA], [[-8, 0, 6], TERRA], [[-7, 0, 6], TERRA], [[-6, 0, 6], TERRA], [[-5, 0, 6], TERRA], [[-4, 0, 6], TERRA], [[-3, 0, 6], TERRA], [[-2, 0, 6], TERRA], [[-1, 0, 6], TERRA], [[0, 0, 6], TERRA], [[1, 0, 6], TERRA], [[2, 0, 6], TERRA], [[3, 0, 6], TERRA], [[4, 0, 6], TERRA], [[5, 0, 6], TERRA], [[6, 0, 6], TERRA], [[7, 0, 6], TERRA], [[8, 0, 6], TERRA], [[9, 0, 6], TERRA], [[10, 0, 6], TERRA],
		[[-10, 0, 7], TERRA], [[-9, 0, 7], TERRA], [[-8, 0, 7], TERRA], [[-7, 0, 7], TERRA], [[-6, 0, 7], TERRA], [[-5, 0, 7], TERRA], [[-4, 0, 7], TERRA], [[-3, 0, 7], TERRA], [[-2, 0, 7], TERRA], [[-1, 0, 7], TERRA], [[0, 0, 7], TERRA], [[1, 0, 7], TERRA], [[2, 0, 7], TERRA], [[3, 0, 7], TERRA], [[4, 0, 7], TERRA], [[5, 0, 7], TERRA], [[6, 0, 7], TERRA], [[7, 0, 7], TERRA], [[8, 0, 7], TERRA], [[9, 0, 7], TERRA], [[10, 0, 7], TERRA],
		[[-10, 0, 8], TERRA], [[-9, 0, 8], TERRA], [[-8, 0, 8], TERRA], [[-7, 0, 8], TERRA], [[-6, 0, 8], TERRA], [[-5, 0, 8], TERRA], [[-4, 0, 8], TERRA], [[-3, 0, 8], TERRA], [[-2, 0, 8], TERRA], [[-1, 0, 8], TERRA], [[0, 0, 8], TERRA], [[1, 0, 8], TERRA], [[2, 0, 8], TERRA], [[3, 0, 8], TERRA], [[4, 0, 8], TERRA], [[5, 0, 8], TERRA], [[6, 0, 8], TERRA], [[7, 0, 8], TERRA], [[8, 0, 8], TERRA], [[9, 0, 8], TERRA], [[10, 0, 8], TERRA],
		[[-10, 0, 9], TERRA], [[-9, 0, 9], TERRA], [[-8, 0, 9], TERRA], [[-7, 0, 9], TERRA], [[-6, 0, 9], TERRA], [[-5, 0, 9], TERRA], [[-4, 0, 9], TERRA], [[-3, 0, 9], TERRA], [[-2, 0, 9], TERRA], [[-1, 0, 9], TERRA], [[0, 0, 9], TERRA], [[1, 0, 9], TERRA], [[2, 0, 9], TERRA], [[3, 0, 9], TERRA], [[4, 0, 9], TERRA], [[5, 0, 9], TERRA], [[6, 0, 9], TERRA], [[7, 0, 9], TERRA], [[8, 0, 9], TERRA], [[9, 0, 9], TERRA], [[10, 0, 9], TERRA],
		[[-10, 0, 10], TERRA], [[-9, 0, 10], TERRA], [[-8, 0, 10], TERRA], [[-7, 0, 10], TERRA], [[-6, 0, 10], TERRA], [[-5, 0, 10], TERRA], [[-4, 0, 10], TERRA], [[-3, 0, 10], TERRA], [[-2, 0, 10], TERRA], [[-1, 0, 10], TERRA], [[0, 0, 10], TERRA], [[1, 0, 10], TERRA], [[2, 0, 10], TERRA], [[3, 0, 10], TERRA], [[4, 0, 10], TERRA], [[5, 0, 10], TERRA], [[6, 0, 10], TERRA], [[7, 0, 10], TERRA], [[8, 0, 10], TERRA], [[9, 0, 10], TERRA], [[10, 0, 10], TERRA],
	])
	var c: Object = _corpo(m, 0.5, 3, 0.5)
	var xi: float = c.position.x
	var yi: float = c.position.y
	var zi: float = c.position.z
	for i in range(80):
		c.call("mover", desejo, 0.05)
	return c.position.y < yi - 0.5 and abs(c.position.x - xi) + abs(c.position.z - zi) > 0.01

func test_desce_2_e_continua_andando_4_direcoes() -> bool:
	if not _desce_e_andou(Vector3(5, 0, 0)):
		return false
	if not _desce_e_andou(Vector3(-5, 0, 0)):
		return false
	if not _desce_e_andou(Vector3(0, 0, 5)):
		return false
	if not _desce_e_andou(Vector3(0, 0, -5)):
		return false
	return true

func test_nao_passa_teto_baixo() -> bool:
	var m: Object = _mundo_com_blocos([
		[[1, 1, 0], TERRA],
	])
	var c: Object = _corpo(m, 0.5, 0, 0.5)
	c.call("mover", Vector3(5, 0, 0), 0.2)
	return abs(c.position.x - 0.5) < 0.01

func test_dt_zero_ou_negativo_nao_quebra() -> bool:
	var m: Object = _mundo_com_blocos([])
	var c: Object = _corpo(m, 0.5, 0, 0.5)
	var xi: float = c.position.x
	var yi: float = c.position.y
	c.call("mover", Vector3(5, 0, 0), 0)
	c.call("mover", Vector3(5, 0, 0), -1)
	c.call("mover", Vector3(5, 0, 0), -0.5)
	return abs(c.position.x - xi) < 0.01 and abs(c.position.y - yi) < 0.01
