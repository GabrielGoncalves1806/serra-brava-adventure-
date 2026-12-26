extends RefCounted
# A tela da fornalha (tarefa L32): cada coisa no seu lugar, e ela funde com a tela aberta.

const Y := 45

var p: Principal
var tela: TelaMaquina

func _abrir(tipo: StringName) -> Maquina:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	Jogo.fauna.set_physics_process(false)
	for x in range(60, 70):
		for z in range(60, 70):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
	p.jogador._pular_pra(Vector3(64.5, Y, 64.5))
	Jogo.construcao.colocar(tipo, Vector3i(64, Y, 62), 0)
	var e := Jogo.construcao.em(Vector3i(64, Y, 62))
	e.interagir(p.jogador)
	tela = p.tela_maquina
	return Jogo.fabrica.peca(e)

func _fechar() -> void:
	tela.fechar()
	p.free()

# Pega a pilha do slot `i` da mochila e clica no lugar.
func _leva(i: int, onde: StringName, k := 0, direito := false) -> void:
	tela.mochila[i].clicado.emit(false, false)
	tela.painel.lugares[onde][k].clicado.emit(direito, false)

func _larga(i: int) -> void:
	tela.mochila[i].clicado.emit(false, false)

func _espera(segundos: float) -> void:
	for i in ceili(segundos * 60):
		await Engine.get_main_loop().process_frame

func _diz(certo: bool, o_que: Variant) -> bool:
	if not certo:
		print(o_que)
	return certo

func test_os_lugares_e_o_que_cada_um_aceita() -> bool:
	var m: Maquina = await _abrir(&"fornalha")
	var inv := p.jogador.inventario
	var certo := tela.visible and not p.mochila.visible and Jogo.pausado
	certo = certo and tela.painel.lugares[&"entra"].size() == 2 and tela.painel.lugares[&"fogo"].size() == 1 and tela.painel.lugares[&"sai"].size() == 1
	inv.adicionar(&"cobre", 6)
	inv.adicionar(&"madeira", 9)
	_leva(0, &"fogo")  # minério não queima: fica no mouse
	certo = certo and m.combustivel.is_empty() and inv.preso == {"id": &"cobre", "n": 6}
	tela.painel.lugares[&"sai"][0].clicado.emit(false, false)  # nem se põe nada no que sai
	certo = certo and m.saida.is_empty() and inv.preso != null
	tela.painel.lugares[&"entra"][0].clicado.emit(false, false)
	certo = certo and m.entrada == {&"cobre": 6} and inv.preso == null
	_leva(1, &"fogo", 0, true)  # direito larga uma
	certo = certo and m.combustivel == {&"madeira": 1} and inv.preso["n"] == 8
	tela.painel.lugares[&"entra"][1].clicado.emit(false, false)
	certo = certo and m.entrada == {&"cobre": 6, &"madeira": 8}
	tela.painel.lugares[&"entra"][1].clicado.emit(true, false)  # e pega metade de volta, dali e não do fogo
	certo = _diz(certo and m.entrada == {&"cobre": 6, &"madeira": 4} and m.combustivel == {&"madeira": 1} and inv.preso == {"id": &"madeira", "n": 4}, [m.salvar(), inv.preso])
	_fechar()
	return certo

func test_funde_com_a_tela_aberta_e_o_mundo_parado() -> bool:
	var m: Maquina = await _abrir(&"fornalha")
	var inv := p.jogador.inventario
	inv.adicionar(&"cobre", 4)
	inv.adicionar(&"madeira", 1)
	_leva(0, &"entra")
	_leva(1, &"fogo")
	var hora := Jogo.tempo
	await _espera(2.0)
	var meio := m.feito()
	await _espera(2.2)
	var certo := _diz(meio > 0.35 and meio < 0.65 and m.saida == {&"lingote_cobre": 1} and Jogo.tempo == hora and Jogo.pausado, [meio, m.salvar(), Jogo.tempo - hora])
	tela.painel.lugares[&"sai"][0].clicado.emit(false, true)
	certo = _diz(certo and inv.contar(&"lingote_cobre") == 1 and m.saida.is_empty(), inv.slots)
	_fechar()
	return certo

func test_shift_manda_pro_lugar_certo() -> bool:
	var m: Maquina = await _abrir(&"fornalha")
	var inv := p.jogador.inventario
	for par: Array in [[&"madeira", 3], [&"ferro", 4], [&"terra", 2]]:
		inv.adicionar(par[0], par[1])
	for i in 3:
		tela.mochila[i].clicado.emit(false, true)
	var certo := _diz(m.combustivel == {&"madeira": 3} and m.entrada == {&"ferro": 4} and inv.contar(&"terra") == 2, m.salvar())
	_fechar()
	return certo

func test_eletrica_sem_lugar_de_fogo() -> bool:
	var m: Maquina = await _abrir(&"fornalha_eletrica")
	var inv := p.jogador.inventario
	inv.adicionar(&"madeira", 3)
	inv.adicionar(&"carvao", 2)
	var certo: bool = tela.painel.lugares[&"fogo"].is_empty()
	tela.mochila[0].clicado.emit(false, true)
	tela.mochila[1].clicado.emit(false, true)  # carvão ela não queima, e não vai parar no que está pronto
	certo = _diz(certo and m.entrada == {&"madeira": 3} and m.saida.is_empty() and inv.contar(&"carvao") == 2, m.salvar())
	_fechar()
	return certo

# A esteira pode trazer de tudo: cada coisa que está dentro aparece, e dá pra tirar.
func test_nada_fica_escondido() -> bool:
	var m: Maquina = await _abrir(&"fornalha")
	for id: StringName in [&"cobre", &"estanho", &"ferro", &"carvao", &"madeira"]:
		m.inserir(id, 1)
	m.saida = {&"bronze": 2, &"lingote_ferro": 1}
	await _espera(0.2)
	var lugares: Dictionary = tela.painel.lugares
	var certo: bool = lugares[&"entra"].size() == 3 and lugares[&"fogo"].size() == 2 and lugares[&"sai"].size() == 2
	for onde: StringName in lugares:
		for vez in 5:
			lugares[onde][0].clicado.emit(false, true)
	certo = _diz(certo and m.conteudo().is_empty() and p.jogador.inventario.contar(&"ferro") == 1, [m.salvar(), lugares])
	_fechar()
	return certo

func test_pedido_com_lugar_inventado_nao_passa() -> bool:
	var m: Maquina = await _abrir(&"fornalha")
	p.jogador.inventario.adicionar(&"madeira", 2)
	var e := Jogo.construcao.em(Vector3i(64, Y, 62))
	var certo := p.jogador.interacao.guardar(e, &"madeira", 1, false, &"bolso") != "" and p.jogador.interacao.retirar(e, &"madeira", 1, false, &"bolso") != ""
	certo = certo and m.conteudo().is_empty() and p.jogador.interacao.guardar(e, &"madeira", 1, false, &"entra") == "" and m.entrada == {&"madeira": 1}
	_fechar()
	return certo
