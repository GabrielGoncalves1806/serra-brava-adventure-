extends RefCounted
# Duas pessoas na mesma ilha (R2, R3 e R4): bicho, item, construção e mochila sabem quem é quem.

const Y := 50

var eu: Jogador
var amigo: Jogador

# Uma pista plana no ar, longe de árvore e pedra. O amigo é um Jogador inteiro, com mochila.
func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	for x in range(40, 90):
		for z in range(56, 74):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
	eu = Jogo.jogador
	amigo = Jogador.new()
	amigo.montar(Jogo.mundo)
	p.add_child(amigo)
	Jogo.pessoas.append(amigo)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Jogo.tempo = 0.0

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame

func _lugares(x_eu: float, x_amigo: float, y_amigo := Y) -> void:
	eu._pular_pra(Vector3(x_eu, Y, 64.5))
	amigo._pular_pra(Vector3(x_amigo, y_amigo, 64.5))
	await _quadros(3)

func _objeto(p: Principal, tipo: String, onde: Vector3i) -> ObjetoMundo:
	var o := ObjetoMundo.new()
	o.configurar(tipo, onde)
	o.fincar(Jogo.mundo)
	p.objetos.add_child(o)
	return o

func _madeiras() -> Array:
	return [eu.inventario.contar(&"madeira"), amigo.inventario.contar(&"madeira")]

func test_lobo_ataca_o_mais_perto_e_troca_quando_ele_se_afasta() -> bool:
	var p := _abrir()
	Jogo.tempo = 180.0
	await _lugares(56.5, 70.5)
	var lobo := Jogo.fauna.criar("lobo", Vector3(66.5, Y, 64.5))
	lobo.atencao.enfurecer()
	await _quadros(150)
	var certo := amigo.status.vida < 95 and eu.status.vida > 99
	amigo.status.vida = 100.0
	amigo._pular_pra(Vector3(88.5, Y, 64.5))
	await _quadros(300)
	certo = certo and amigo.status.vida > 99 and eu.status.vida < 95
	if not certo:
		print("vida: eu ", eu.status.vida, " amigo ", amigo.status.vida, " lobo em ", lobo.corpo.position)
	_fechar(p)
	return certo

func test_lobo_nao_nasce_em_cima_de_ninguem_e_bicho_so_some_longe_dos_dois() -> bool:
	var p := _abrir()
	Jogo.tempo = 180.0
	await _lugares(56.5, 72.5)
	var f := Jogo.fauna
	f.sorte.seed = 7
	var menor := INF
	for i in 200:
		f._lobo_em = 0.0
		f._nasce_em = 99.0
		f._physics_process(0.016)
		for l: Animal in f.bichos.duplicate():
			menor = minf(menor, Fauna._distancia(l.corpo.position, Jogo.mais_perto(l.corpo.position).corpo.position))
			f.sumir(l)
	var certo := menor >= 13.0 and menor < INF
	Jogo.tempo = 60.0
	await _lugares(42.5, 88.5)
	var bicho := f.criar("javali", Vector3(87.9, Y, 60.5))
	f._nasce_em = 99.0
	f._physics_process(0.016)
	certo = certo and f.bichos.has(bicho)  # a 45 m de mim, mas do lado dele
	amigo._pular_pra(Vector3(42.5, Y, 62.5))
	f._physics_process(0.016)
	certo = certo and not f.bichos.has(bicho)
	if not certo:
		print("lobo nasceu a ", menor, " m; javali ainda aqui: ", f.bichos.has(bicho))
	_fechar(p)
	return certo

func test_item_vai_pro_mais_perto_que_pode_pegar() -> bool:
	var p := _abrir()
	var certo := true
	# onde o amigo está, mochila dele cheia, quem tem que pegar [eu, amigo]
	for caso: Array in [[62.3, Y, false, [0, 1]], [62.3, Y, true, [1, 0]], [61.8, Y + 6, false, [1, 0]]]:
		eu.inventario.slots.fill(null)
		amigo.inventario.slots.fill(null)
		if caso[2]:
			amigo.inventario.slots.fill({"id": &"pedra", "n": Inventario.PILHA})
		for x in range(60, 64):
			for z in range(63, 66):
				Jogo.mundo.definir_bloco(Vector3i(x, Y + 5, z), Mundo.Bloco.PEDRA if caso[1] > Y else Mundo.Bloco.AR)
		await _lugares(60.8, caso[0], caso[1])
		Jogo.drops.soltar(&"madeira", 1, Vector3(61.8, Y + 0.3, 64.5))
		await _quadros(60)
		if _madeiras() != caso[3]:
			print("item ", caso, " foi pra ", _madeiras())
			certo = false
	_fechar(p)
	return certo

func test_item_disputado_nao_some_nem_duplica() -> bool:
	var p := _abrir()
	await _lugares(60.5, 62.3)
	for i in 40:
		Jogo.drops.soltar(&"madeira", 1, Vector3(60.2 + i * 0.06, Y + 0.3, 64.5))
	await _quadros(120)
	var m := _madeiras()
	var certo: bool = m[0] + m[1] == 40 and m[0] > 0 and m[1] > 0 and Jogo.drops.lista().is_empty()
	if not certo:
		print("40 itens viraram ", m)
	_fechar(p)
	return certo

func test_ninguem_constroi_nem_renasce_arvore_em_cima_do_amigo() -> bool:
	var p := _abrir()
	await _lugares(70.5, 74.5)
	var cel := Vector3i(74, Y, 64)
	eu.inventario.adicionar(&"terra", 5)
	var certo := Jogo.construcao.pode_colocar(&"cerca", cel) != "" and Jogo.construcao.pode_colocar(&"cerca", cel + Vector3i(2, 0, 0)) == ""
	certo = certo and eu.acoes.colocar({"bloco": cel + Vector3i.DOWN, "normal": Vector3i.UP, "objeto": null}, eu) != ""
	certo = certo and eu.inventario.contar(&"terra") == 5
	certo = certo and not p.objetos._lugar_livre(cel) and p.objetos._lugar_livre(cel + Vector3i(8, 0, 4))
	_fechar(p)
	return certo

func test_cada_um_usa_a_sua_mochila_e_a_sua_ferramenta() -> bool:
	var p := _abrir()
	await _lugares(80.5, 70.5)  # um de cada lado da árvore
	var avisos := []
	var anotar := func(t: String) -> void: avisos.append(t)
	Eventos.aviso.connect(anotar)
	_objeto(p, "graveto", Vector3i(72, Y, 64)).interagir(amigo)
	Eventos.aviso.disconnect(anotar)
	var certo := amigo.inventario.contar(&"graveto") == 1 and eu.inventario.contar(&"graveto") == 0 and avisos.is_empty()
	amigo.inventario.slots[0] = {"id": &"machado2", "n": 1}
	amigo.inventario.slots[1] = {"id": &"terra", "n": 3}
	eu.inventario.slots[0] = {"id": &"terra", "n": 9}
	amigo.selecionar(0)
	var arvore := _objeto(p, "arvore", Vector3i(72, Y, 66))
	amigo.acoes.golpear({"bloco": arvore.celula, "normal": Vector3i.ZERO, "objeto": arvore}, amigo)
	certo = certo and is_equal_approx(arvore.vida_restante(), 1.0 - 1.0 / Regua.golpes("arvore", &"machado2")) and arvore._pancada.x > 0
	amigo.selecionar(1)
	amigo.acoes.colocar({"bloco": Vector3i(72, Y - 1, 62), "normal": Vector3i.UP, "objeto": null}, amigo)
	certo = certo and amigo.inventario.contar(&"terra") == 2 and eu.inventario.contar(&"terra") == 9
	Jogo.construcao.colocar(&"fogueira", Vector3i(71, Y, 64), 0)
	Jogo.construcao.em(Vector3i(71, Y, 64)).interagir(amigo)
	certo = certo and not p.mochila.visible  # a tela que abre é a de quem usou
	# boneco sem mochila, como o amigo vai ser na rede: não pode cair na minha
	var boneco := Pessoa.new()
	boneco.montar(Jogo.mundo)
	p.add_child(boneco)
	_objeto(p, "graveto", Vector3i(60, Y, 60)).interagir(boneco)
	certo = certo and eu.inventario.contar(&"graveto") == 0
	_fechar(p)
	return certo
