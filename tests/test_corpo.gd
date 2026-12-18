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

# Plataforma de 3x3 com topo em y=3; em volta o chão é y=1.
func _plataforma() -> Mundo:
	var m := Mundo.new()
	for x in range(50, 78):
		for z in range(50, 78):
			var perto: bool = abs(x - 64) <= 1 and abs(z - 64) <= 1
			for y in range(3 if perto else 1):
				m.definir_bloco(Vector3i(x, y, z), TERRA)
	return m

func _desce_e_andou(desejo: Vector3) -> bool:
	var c: Object = _corpo(_plataforma(), 64.5, 3, 64.5)
	for i in 120:
		c.call("mover", desejo, 1 / 60.0)
	return absf(c.position.y - 1.0) < 0.01 and (c.position - Vector3(64.5, 1, 64.5)).length() > 8.0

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

func test_sobe_1_bloco_em_passo_de_jogo() -> bool:
	for dir in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var m := Mundo.new()
		m.definir_bloco(Vector3i(64, 0, 64) + Vector3i(dir) * 2, TERRA)
		var c: Object = _corpo(m, 64.5, 0, 64.5)
		var subiu := false
		for i in 60:
			c.call("mover", dir * 4.2, 1 / 60.0)
			subiu = subiu or c.position.y >= 1.0
		if not subiu or (c.position - Vector3(64.5, 0, 64.5)).dot(dir) < 3.0:
			print("Travou no degrau indo pra ", dir, " em ", c.position)
			return false
	return true

func test_beirada_nao_prende() -> bool:
	var c: Object = _corpo(_plataforma(), 66.2, 3.5, 64.5)  # centro fora, pé ainda em cima
	for i in 30:
		c.call("mover", Vector3.ZERO, 1 / 60.0)
	return c.no_chao and absf(c.position.y - 3.0) < 0.01

func test_nasceu_dentro_da_terra_sai() -> bool:
	var c: Object = _corpo(_plataforma(), 64.5, 1.2, 64.5)
	c.call("mover", Vector3.ZERO, 1 / 60.0)
	return c.position.y >= 3.0

func test_nao_sai_do_mapa() -> bool:
	var c: Object = _corpo(Mundo.new(), 1.0, 0, 64.5)
	for i in 120:
		c.call("mover", Vector3.LEFT * 7, 1 / 60.0)
	return c.position.x >= 0.29
