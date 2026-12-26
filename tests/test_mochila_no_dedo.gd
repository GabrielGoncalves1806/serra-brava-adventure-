extends RefCounted
# A mochila do celular (tarefa L28): o dedo acerta tudo, nada fica fora da tela nem em cima de nada, e fabricar é rápido.

const ALVO := 84.0  # 9 mm no aparelho do dono
const SLOT := 64.0

var p: Principal
var _tela: Vector2i

func _abrir(tela := Vector2i(1600, 720)) -> void:
	_tela = Engine.get_main_loop().root.size
	Engine.get_main_loop().root.size = tela
	Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Input.emulate_touch_from_mouse = true
	await _quadros(3)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Input.emulate_touch_from_mouse = false
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _encosta(onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _ids() -> Array:
	return p.mochila.cartoes.map(func(c: CartaoReceita) -> String: return c.receita["id"])

func _cartao(id: String) -> CartaoReceita:
	return p.mochila.cartoes[_ids().find(id)]

func _ao_lado(tipo: StringName, longe := 2) -> Estrutura:
	var c := Vector3i(128 + longe, Jogo.mundo.altura(128 + longe, 128), 128)
	Jogo.construcao.colocar(tipo, c, 0)
	return Jogo.construcao.em(c)

# Todo botão à vista: tamanho de dedo, inteiro na tela, e sem encostar em outro.
func _confere(onde: String, camada: Node) -> bool:
	var certo := true
	var tela := Rect2(Vector2.ZERO, Engine.get_main_loop().root.get_visible_rect().size)
	var botoes := camada.find_children("*", "BaseButton", true, false).filter(func(b: Control) -> bool: return b.is_visible_in_tree())
	for i in botoes.size():
		var b: Control = botoes[i]
		var r := b.get_global_rect()
		var minimo := SLOT if b is Slot else ALVO
		if r.size.x < minimo - 0.5 or r.size.y < minimo - 0.5:
			print(onde, ": pequeno pro dedo ", b, r)
			certo = false
		var na_lista := false
		var pai := b.get_parent()
		while pai != null:
			na_lista = na_lista or pai is ScrollContainer
			pai = pai.get_parent()
		if r.position.x < Toque.recuo() - 0.5 or r.end.x > tela.end.x - Toque.recuo() + 0.5:  # a folga do corte da câmera
			print(onde, ": vaza pro lado ", b, r, tela)
			certo = false
		if na_lista:
			continue
		if not tela.encloses(r):
			print(onde, ": fora da tela ", b, r, tela)
			certo = false
		for k in range(i + 1, botoes.size()):
			if r.grow(-1).intersects((botoes[k] as Control).get_global_rect()) and not botoes[k].find_parent("Oficina"):
				print(onde, ": ", b, r, " em cima de ", botoes[k], botoes[k].get_global_rect())
				certo = false
	return certo and not botoes.is_empty()

func test_tudo_do_tamanho_do_dedo_e_dentro_da_tela() -> bool:
	var certo := true
	# sem a mesa por perto o aviso do cartão é o mais comprido
	for caso: Array in [[Vector2i(1600, 720), true], [Vector2i(1280, 720), true], [Vector2i(1280, 720), false], [Vector2i(1280, 960), false]]:
		var tela: Vector2i = caso[0]
		await _abrir(tela)
		if caso[1]:
			_ao_lado(&"mesa_pedreiro")
		var bau := _ao_lado(&"bau", 4)
		var maquina := _ao_lado(&"fornalha", 6)
		for id: StringName in [&"cobre", &"estanho", &"ferro", &"lingote_cobre", &"madeira", &"carvao"]:  # o pior caso: a esteira trouxe de tudo
			Jogo.fabrica.peca(maquina).inserir(id, 9)
		var eletrica := _ao_lado(&"fornalha_eletrica", 8)
		Jogo.progressao.marcar("pagina:1")
		Jogo.concluidos = Dados.objetivos().map(func(o: Dictionary) -> String: return o["id"])  # todas as receitas, com os avisos compridos
		p.mochila.abrir()
		p.mochila.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return "Todos" in [b.text, b.tooltip_text])[0].pressed.emit()
		for aba in 4:
			p.mochila.abas.current_tab = aba
			await _quadros(4)
			certo = _confere("%s aba %d" % [tela, aba], p.mochila) and certo
		p.mochila.fechar()
		for e: Estrutura in [bau, maquina, eletrica]:
			p.tela_maquina.abrir(e)
			await _quadros(4)
			certo = _confere("%s %s" % [tela, e.tipo], p.tela_maquina) and certo
			p.tela_maquina.fechar()
		_fechar()
		await _quadros(2)
	return certo

func test_abre_na_ultima_aba_e_a_mesa_nao_conta() -> bool:
	await _abrir()
	p.mochila.abrir()
	var primeira := p.mochila.abas.current_tab
	p.mochila.abas.current_tab = 2
	p.mochila.fechar()
	p.mochila.abrir(&"mason")
	var mesa := p.mochila.abas.current_tab
	p.mochila.fechar()
	p.mochila.abrir()
	var depois := p.mochila.abas.current_tab
	_fechar()
	if [primeira, mesa, depois] != [0, 1, 2]:
		print([primeira, mesa, depois])
	return [primeira, mesa, depois] == [0, 1, 2]

func test_perto_da_mesa_ja_vem_filtrado_e_todos_volta() -> bool:
	await _abrir()
	p.mochila.abrir()
	var sem_mesa := _ids()
	p.mochila.fechar()
	_ao_lado(&"fogueira", 4)
	_ao_lado(&"mesa_pedreiro", 2)
	p.mochila.abrir()
	var com_mesa := p.mochila.cartoes.all(func(c: CartaoReceita) -> bool: return c.receita["estacao"] == "mason")
	var quantas := p.mochila.cartoes.size()
	p.mochila.abas.current_tab = 1
	await _quadros(3)
	var todos: Control = p.mochila.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return "Todos" in [b.text, b.tooltip_text])[0]
	await _encosta(todos.get_global_rect().get_center(), true)
	await _encosta(todos.get_global_rect().get_center(), false)
	var voltou := _ids().size() == sem_mesa.size()
	_fechar()
	if not (com_mesa and quantas > 5 and voltou):
		print([com_mesa, quantas, voltou])
	return com_mesa and quantas > 5 and voltou

func test_o_que_da_pra_fazer_vem_primeiro_e_nao_pula_fabricando() -> bool:
	await _abrir()
	p.jogador.inventario.adicionar(&"madeira", 1)
	p.mochila.abrir()
	var ordem := _ids()
	var pode: Array = p.mochila.cartoes.map(func(c: CartaoReceita) -> bool: return not c.botao.disabled)
	var certo: bool = pode[0] and pode.rfind(true) < pode.find(false)
	_cartao("graveto").botao.pressed.emit()  # gastou a madeira: agora não dá mais, e fica onde está
	certo = certo and _ids() == ordem and _cartao("graveto").botao.disabled
	_fechar()
	return certo

# Segurar faz vários e para sozinho quando acaba; toque curto faz um.
func test_segurar_fabrica_varios() -> bool:
	await _abrir()
	p.jogador.inventario.adicionar(&"madeira", 30)
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1
	await _quadros(4)
	var onde := _cartao("graveto").botao.get_global_rect().get_center()
	await _encosta(onde, true)
	await _encosta(onde, false)
	var um := 30 - p.jogador.inventario.contar(&"madeira")
	await _encosta(onde, true)
	await _quadros(75)  # um segundo e pouco
	var segurando := 30 - p.jogador.inventario.contar(&"madeira")
	await _encosta(onde, false)
	await _quadros(30)
	var soltou := 30 - p.jogador.inventario.contar(&"madeira")
	_fechar()
	print("   um toque ", um, ", segurando ", segurando, ", depois de soltar ", soltou)
	return um == 1 and segurando >= 4 and segurando <= 12 and soltou == segurando
