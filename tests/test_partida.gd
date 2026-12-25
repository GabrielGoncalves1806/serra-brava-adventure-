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
		c.position = Vector3(128.5, mundo.altura(128, 128), 128.5)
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
	var inicio := Vector2i(128, 128)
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

func _olhar(p: Principal, ponto: Vector3) -> void:
	var d := (ponto - p.jogador.corpo.position - Jogador.OLHOS).normalized()
	p.jogador.camera_rig._yaw = atan2(-d.x, -d.z)
	p.jogador.camera_rig._pitch = asin(d.y)
	await _quadros(4)

func _objeto(p: Principal, tipo: String) -> ObjetoMundo:
	for o: ObjetoMundo in p.objetos._vivos.values():
		var lado := o.celula + Vector3i(0, 0, 2)
		# precisa ter lugar plano e livre na frente
		if o.tipo == tipo and Jogo.mundo.altura(lado.x, lado.z) == o.celula.y and not Jogo.mundo.ocupados.has(lado) \
				and Jogo.mundo.altura(lado.x, lado.z - 1) == o.celula.y and not Jogo.mundo.ocupados.has(lado + Vector3i.FORWARD):
			return o
	return null

# Um ponto do chão a uns 3 m, sem planta em cima nem no caminho.
func _canto_livre(p: Principal) -> Vector3:
	var pe := p.jogador.corpo.position
	for d: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		if range(1, 5).all(func(k: int) -> bool:
				var c := Vector3i((pe + d * k + Vector3(0, 0.1, 0)).floor())
				return not Jogo.mundo.barra(c) and not Jogo.mundo.ocupados.has(c) and Jogo.mundo.solido(c + Vector3i.DOWN)):
			return pe + d * 3.0
	return pe + Vector3(0, 0, -3)

func _ir_ate(p: Principal, o: ObjetoMundo) -> void:
	p.jogador.corpo.position = o.position + Vector3(0, 0, 2)
	await _quadros(3)
	await _olhar(p, o.position + Vector3(0, 0.15 if o.dados()["caixa"].y < 1 else 1.0, 0))

func test_corta_arvore_e_pega_a_madeira() -> bool:
	var p := _abrir()
	await _quadros(3)
	var arvore := _objeto(p, "arvore")
	var onde := arvore.celula
	await _ir_ate(p, arvore)
	p.jogador.inventario.adicionar(&"machado1", 1)
	Input.action_press("quebrar")
	await _quadros(26 * 12 + 30)
	Input.action_release("quebrar")
	var caiu := p.objetos.em(onde) == null
	Input.action_press("mover_frente")
	await _quadros(40)
	Input.action_release("mover_frente")
	var certo := caiu and p.jogador.inventario.contar(&"madeira") == 5
	if not certo:
		print("caiu=", caiu, " madeira=", p.jogador.inventario.contar(&"madeira"), " alvo=", p.jogador.alvo)
	p.free()
	return certo

func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await _quadros(2)
	Input.action_release(acao)
	await _quadros(2)

func test_e_pega_do_chao_so_de_perto_e_q_larga_sem_voltar_na_hora() -> bool:
	var p := _abrir()
	await _quadros(3)
	var graveto := _objeto(p, "graveto")
	await _ir_ate(p, graveto)
	var inv := p.jogador.inventario
	await _olhar(p, graveto.position + Vector3(0, 8, -1))
	await _apertar("interagir")
	var certo := inv.contar(&"graveto") == 0  # fora da mira
	p.jogador.corpo.position = graveto.position + Vector3(0, 3, 2)  # na mira, mas a mais de 3 m
	await _olhar(p, graveto.position + Vector3(0, 0.15, 0))
	certo = certo and p.jogador.interacao.alvo() == null
	p.jogador.alvo = {"bloco": graveto.celula, "normal": Vector3i.ZERO, "objeto": graveto}
	p.jogador.corpo.position = graveto.position + Vector3(0, 0, 3.5)
	p.jogador.interacao.interagir()
	certo = certo and inv.contar(&"graveto") == 0
	await _ir_ate(p, graveto)
	await _olhar(p, graveto.position + Vector3(0, 0.15, 0))
	await _apertar("interagir")
	certo = certo and inv.contar(&"graveto") == 1
	await _apertar("largar")
	await _quadros(60)
	certo = certo and inv.contar(&"graveto") == 0 and Jogo.drops.lista().size() == 1
	await _quadros(90)
	certo = certo and inv.contar(&"graveto") == 1  # passou o atraso, o ímã puxa
	p.free()
	return certo

func test_cava_e_coloca_pelas_teclas() -> bool:
	var p := _abrir()
	await _quadros(3)
	var chao := Vector3i(128, Jogo.mundo.altura(128, 130) - 1, 130)
	var antes: int = Jogo.mundo.bloco(chao)
	var mao: StringName = &"picareta2"
	p.jogador.inventario.adicionar(mao, 1)
	await _olhar(p, Vector3(chao) + Vector3(0.5, 1, 0.5))
	Input.action_press("quebrar")
	await _quadros(26 * 6 + 5)
	Input.action_release("quebrar")
	var certo: bool = antes != Mundo.Bloco.AR and Jogo.mundo.diferencas.size() >= 1
	p.jogador.inventario.adicionar(&"terra", 5)
	p.jogador.selecionar(1 if p.jogador.inventario.slots[1] != null and p.jogador.inventario.slots[1]["id"] == &"terra" else 2)
	await _olhar(p, _canto_livre(p))
	var lugar: Vector3i = p.jogador.alvo["bloco"] + p.jogador.alvo["normal"]
	await _apertar("colocar")
	if Jogo.mundo.bloco(lugar) != Mundo.Bloco.TERRA:
		print("não colocou em ", lugar, ", mão: ", p.jogador.mao())
		certo = false
	p.free()
	return certo

# O C5 inteiro: cata do chão com E, fabrica na tela, e constrói a fogueira.
func test_cata_fabrica_machado_e_coloca_fogueira() -> bool:
	var p := _abrir()
	await _quadros(3)
	for pedido: Array in [["graveto", 3], ["cipo", 2], ["pedrinha", 2]]:
		for i in pedido[1]:
			await _ir_ate(p, _objeto(p, pedido[0]))
			await _apertar("interagir")
	p.mochila.abrir()
	for c in p.mochila.cartoes:
		if c.receita["id"] == "machado1":
			c.botao.pressed.emit()
	p.mochila.fechar()
	var inv := p.jogador.inventario
	var certo := inv.contar(&"machado1") == 1 and inv.contar(&"graveto") == 0
	inv.adicionar(&"fogueira", 1)
	for i in Inventario.BARRA:
		if inv.slots[i] != null and inv.slots[i]["id"] == &"fogueira":
			p.jogador.selecionar(i)
	p.jogador.corpo.position = Vector3(128.5, Jogo.mundo.altura(128, 128), 128.5)
	await _quadros(3)
	await _olhar(p, _canto_livre(p))
	await _apertar("colocar")
	certo = certo and inv.contar(&"fogueira") == 0 and Jogo.construcao.estacoes_perto(p.jogador.corpo.position) == [&"fire"]
	if not certo:
		print("mochila: ", inv.salvar(), " construções: ", Jogo.construcao.salvar())
	p.free()
	return certo
