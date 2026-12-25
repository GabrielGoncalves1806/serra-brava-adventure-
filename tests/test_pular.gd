extends RefCounted
# Pular e nadar (tarefa S1).

const Y := 34

func _mundo() -> Mundo:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.TERRA
	return m

func _corpo(m: Mundo, p: Vector3) -> CorpoVoxel:
	var c := CorpoVoxel.new()
	c.mundo = m
	c.position = p
	c.mover(Vector3.ZERO, 1 / 60.0)
	return c

# Anda por um tempo, com o Espaço apertado ou não. Devolve a maior altura.
func _andar(c: CorpoVoxel, desejo: Vector3, segundos: float, espaco: bool) -> float:
	var topo := c.position.y
	for i in int(segundos * 60):
		if espaco:
			c.pular()
		c.mover(desejo, 1 / 60.0)
		topo = maxf(topo, c.position.y)
	return topo

func test_pula_um_bloco_e_pouco() -> bool:
	var m := _mundo()
	var c := _corpo(m, Vector3(60.5, Y, 60.5))
	c.pular()
	var topo := _andar(c, Vector3.ZERO, 1.2, false) - Y
	var certo := topo > 1.1 and topo < 1.45 and absf(c.position.y - Y) < 0.01 and c.no_chao
	if not certo:
		print("subiu ", topo, " e parou em ", c.position.y - Y)
	c.free()
	m.free()
	return certo

func test_no_ar_nao_pula_de_novo() -> bool:
	var m := _mundo()
	var c := _corpo(m, Vector3(60.5, Y, 60.5))
	var topo := _andar(c, Vector3.ZERO, 3.0, true) - Y
	c.free()
	m.free()
	return topo < 1.45

func test_teto_segura_e_parede_de_2_nao_passa() -> bool:
	var m := _mundo()
	m.blocos[Mundo.indice(Vector3i(60, Y + 2, 60))] = Mundo.Bloco.PEDRA
	var c := _corpo(m, Vector3(60.5, Y, 60.5))
	var certo := _andar(c, Vector3.ZERO, 1.0, true) - Y < 0.3 and c.position.y < Y + 0.3
	for z in range(50, 80):
		for y in 2:
			m.blocos[Mundo.indice(Vector3i(66, Y + y, z))] = Mundo.Bloco.PEDRA
	c.position = Vector3(63.5, Y, 63.5)
	_andar(c, Vector3(5, 0, 0), 3.0, true)
	certo = certo and c.position.x < 66.0
	c.free()
	m.free()
	return certo

func test_correndo_pula_um_vao() -> bool:
	var m := _mundo()
	for z in range(50, 80):
		for x in [64, 65, 66]:
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AR
	var c := _corpo(m, Vector3(63.6, Y, 60.5))
	c.pular()
	_andar(c, Vector3(7, 0, 0), 0.8, false)
	var certo := c.position.x > 67.0 and c.position.y >= Y - 0.01
	c.free()
	m.free()
	return certo

# Mar de 1 bloco de fundo e margem 2 acima do pé, como na costa da ilha.
func test_sai_do_mar_nadando() -> bool:
	var m := Mundo.new()
	var n := Mundo.NIVEL_AGUA
	for x in range(50, 80):
		for z in range(50, 80):
			m.blocos[Mundo.indice(Vector3i(x, n - 1, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, n, z))] = Mundo.Bloco.AGUA if x < 65 else Mundo.Bloco.TERRA
			if x >= 65:
				m.blocos[Mundo.indice(Vector3i(x, n + 1, z))] = Mundo.Bloco.TERRA
	var certo := true
	for de_x: float in [64.6, 62.5, 55.5]:
		var c := _corpo(m, Vector3(de_x, n, 60.5))
		certo = certo and c.na_agua()
		_andar(c, Vector3(4.2, 0, 0), 4.0, false)
		var preso := c.position.x < 65.0
		_andar(c, Vector3(4.2, 0, 0), 2.5, true)
		if not preso or c.position.x < 65.3 or c.position.y < n + 2 - 0.01 or c.na_agua():
			print("de x=", de_x, " parou em ", c.position)
			certo = false
		c.free()
	# parado no meio, boia: não sai voando da água
	var b := _corpo(m, Vector3(55.5, n, 60.5))
	var topo := _andar(b, Vector3.ZERO, 4.0, true)
	certo = certo and topo < n + 1.4
	b.free()
	m.free()
	return certo

func test_espaco_faz_o_jogador_pular() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().physics_frame
	await Engine.get_main_loop().physics_frame
	var de := p.jogador.corpo.position.y
	Input.action_press("pular")
	for i in 10:
		await Engine.get_main_loop().physics_frame
	Input.action_release("pular")
	var certo := p.jogador.corpo.position.y > de + 0.5
	# com a mochila aberta não pula
	for i in 60:
		await Engine.get_main_loop().physics_frame
	p.free()
	return certo
