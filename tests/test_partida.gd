extends RefCounted
# O jogo de verdade: abre a cena e joga pelas teclas.

func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame

func test_anda_com_w_e_a_camera_vai_junto() -> bool:
	var p := _abrir()
	await _quadros(5)
	var inicio := p.jogador.corpo.position
	Input.action_press("mover_frente")
	await _quadros(120)
	Input.action_release("mover_frente")
	var fim := p.jogador.corpo.position
	await _quadros(2)
	var camera := p.jogador.camera_rig.camera.global_position
	var certo := inicio.z - fim.z > 6.0 and camera.distance_to(p.jogador.corpo.position + Jogador.OLHOS) < 0.5
	if not certo:
		print("inicio ", inicio, " fim ", fim, " camera ", camera)
	p.free()
	return certo

# Acha um caminho do centro até o mar por cada lado (sobe no máximo 1) e o corpo anda por ele.
func test_da_pra_cruzar_a_ilha() -> bool:
	var mundo := Mundo.new()
	mundo.iniciar(Gerador.gerar_com_veios(12345))
	var certo := true
	for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var caminho := _caminho_ate_o_mar(mundo, dir)
		var c := CorpoVoxel.new()
		c.mundo = mundo
		c.position = Vector3(64.5, mundo.altura(64, 64), 64.5)
		var chegou := 0
		for celula: Vector2i in caminho:
			var alvo := Vector3(celula.x + 0.5, 0, celula.y + 0.5)
			for i in 60:
				var falta := Vector3(alvo.x - c.position.x, 0, alvo.z - c.position.z)
				if falta.length() < 0.1:
					chegou += 1
					break
				c.mover(falta.normalized() * minf(4.2, falta.length() * 60), 1 / 60.0)
		if caminho.is_empty() or chegou != caminho.size():
			print("Pra ", dir, ": ", chegou, " de ", caminho.size(), " passos, parou em ", c.position)
			certo = false
		c.free()
	mundo.free()
	return certo

func _caminho_ate_o_mar(mundo: Mundo, dir: Vector2i) -> Array[Vector2i]:
	var inicio := Vector2i(64, 64)
	var veio_de := {inicio: inicio}
	var fila: Array[Vector2i] = [inicio]
	while not fila.is_empty():
		var a: Vector2i = fila.pop_front()
		var desloc := a - inicio
		if desloc.x * dir.x + desloc.y * dir.y >= 45 and mundo.altura(a.x, a.y) == Mundo.NIVEL_AGUA:
			var caminho: Array[Vector2i] = []
			while a != inicio:
				caminho.push_front(a)
				a = veio_de[a]
			return caminho
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var b := a + d
			if not veio_de.has(b) and Mundo.dentro(Vector3i(b.x, 0, b.y)) \
					and mundo.altura(b.x, b.y) <= mundo.altura(a.x, a.y) + 1:
				veio_de[b] = a
				fila.append(b)
	return []
