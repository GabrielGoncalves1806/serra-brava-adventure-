extends RefCounted
# A fornalha a lenha e a elétrica (tarefa L31): fogo à parte da receita, e só a elétrica pede fio.

const Y := Mundo.NIVEL_AGUA + 1

var c: Construcao
var f: Fabrica

func _rodar(m: Maquina, segundos: float, ligada := true) -> void:
	for i in roundi(segundos * 20):
		m.processar(0.05, ligada)

func _nova(tipo: String, entra: Dictionary, fogo := {}) -> Maquina:
	var m := Maquina.new(tipo)
	for id: StringName in entra:
		m.inserir(id, entra[id], &"entra")
	for id: StringName in fogo:
		m.inserir(id, fogo[id], &"fogo")
	return m

func _diz(certo: bool, o_que: Variant) -> bool:
	if not certo:
		print(o_que)
	return certo

func test_funde_com_madeira() -> bool:
	var m := _nova("fornalha", {&"cobre": 4}, {&"madeira": 1})
	_rodar(m, 3.8)
	var certo := m.saida.is_empty() and m.trabalhando
	_rodar(m, 0.4)
	certo = certo and m.saida == {&"lingote_cobre": 1} and m.combustivel.is_empty()
	_rodar(m, 4.0)  # a mesma madeira ainda dá pro segundo
	return _diz(certo and m.saida == {&"lingote_cobre": 2} and m.conteudo() == {&"lingote_cobre": 2}, m.salvar())

# [combustível, quantos lingotes um deles faz]
func test_carvao_dura_bem_mais() -> bool:
	var certo := true
	for caso: Array in [[&"madeira", 2], [&"carvao", 8], [&"carvao_pedra", 12]]:
		var m := _nova("fornalha", {&"cobre": 30}, {caso[0]: 1})
		_rodar(m, 80.0)
		certo = _diz(m.saida == {&"lingote_cobre": caso[1]} and m.entrada == {&"cobre": 30 - caso[1] * 2} and not m.trabalhando
			and m.motivo(true).contains("carvão"), [caso, m.salvar()]) and certo
	return certo

func test_o_fogo_espera_o_minerio() -> bool:
	var m := _nova("fornalha", {}, {&"madeira": 2})
	_rodar(m, 60.0)
	var certo := m.combustivel == {&"madeira": 2} and not m.trabalhando and m.motivo(true).contains("fundir")
	m.inserir(&"cobre", 2)
	_rodar(m, 4.1)
	certo = certo and m.saida == {&"lingote_cobre": 1} and m.combustivel == {&"madeira": 1}
	_rodar(m, 60.0)  # meia madeira ainda acesa
	m.inserir(&"cobre", 2)
	_rodar(m, 4.1)
	return _diz(certo and m.saida == {&"lingote_cobre": 2} and m.combustivel == {&"madeira": 1}, m.salvar())

func test_madeira_vira_carvao() -> bool:
	var m := _nova("fornalha", {&"madeira": 10}, {&"madeira": 1})
	_rodar(m, 30.0)
	var certo := m.saida == {&"carvao": 2} and m.entrada == {&"madeira": 6}
	# e compensa: o carvão que sai funde mais que a madeira que entrou
	var funde := func(id: StringName) -> float: return Dados.item(id)["queima"]
	return _diz(certo and funde.call(&"carvao") > 2.0 * funde.call(&"madeira") + 0.5 and funde.call(&"carvao_pedra") > funde.call(&"carvao"), m.salvar())

func test_bronze_leva_dois_lingotes() -> bool:
	var m := _nova("fornalha", {&"lingote_cobre": 4}, {&"carvao": 1})
	_rodar(m, 5.0)
	var certo := m.saida.is_empty() and m.motivo(true) == "Falta lingote de estanho"
	m.inserir(&"lingote_estanho", 2)
	_rodar(m, 9.0)
	return _diz(certo and m.saida == {&"bronze": 2} and m.entrada.is_empty(), m.salvar())

func test_cada_coisa_no_seu_lugar() -> bool:
	var m := Maquina.new("fornalha")
	# sem dizer onde, como a esteira faz
	var certo := m.inserir(&"madeira", 3) == 0 and m.inserir(&"ferro", 4) == 0 and m.inserir(&"carvao", 1) == 0 and m.inserir(&"terra", 1) == 1
	certo = certo and m.combustivel == {&"madeira": 3, &"carvao": 1} and m.entrada == {&"ferro": 4} and m.proximo() == &""
	# e com o lugar certo, como a tela faz
	certo = certo and m.inserir(&"ferro", 1, &"fogo") == 1 and m.inserir(&"carvao", 1, &"entra") == 1 and m.inserir(&"madeira", 2, &"entra") == 0
	certo = certo and m.tirar(&"madeira", 9, &"fogo") == 3 and m.lugar(&"entra") == {&"ferro": 4, &"madeira": 2} and m.tirar(&"madeira", 9, &"sai") == 0
	certo = certo and m.inserir(&"madeira", Maquina.CABE + 5) == 5 and not m.aceita(&"madeira") and m.aceita(&"cobre")
	_rodar(m, 4.2)
	return _diz(certo and m.proximo() == &"lingote_ferro" and m.conteudo()[&"madeira"] == Maquina.CABE + 2, m.salvar())

func test_eletrica_so_pede_energia() -> bool:
	var m := _nova("fornalha_eletrica", {&"ferro": 4})
	_rodar(m, 10.0, false)
	var certo := m.saida.is_empty() and m.motivo(false).contains("energia") and m.motivo(true) == ""
	_rodar(m, 2.1)
	certo = certo and m.saida == {&"lingote_ferro": 1}
	_rodar(m, 2.0)
	certo = certo and m.saida == {&"lingote_ferro": 2} and m.combustivel.is_empty()
	return _diz(certo and m.inserir(&"madeira", 1, &"fogo") == 1 and m.inserir(&"carvao", 1, &"fogo") == 1, m.salvar())

# Uma linha montada quando ela pedia madeira continua andando: nada que chega fica parado na porta.
func test_eletrica_nao_entope_com_madeira() -> bool:
	var m := Maquina.new("fornalha_eletrica")
	for k in 40:
		for id: StringName in [&"madeira", &"ferro", &"madeira", &"ferro", &"carvao"]:
			if m.inserir(id, 1) > 0:
				return _diz(false, ["recusou", id, "na volta", k, m.salvar()])
			_rodar(m, 0.8)  # um lingote de ferro a cada 4 s era o que ela fazia
			while m.proximo() != &"":
				m.tirar(m.proximo(), 1)
	return _diz(m.entrada.get(&"madeira", 0) < 12 and m.entrada.get(&"ferro", 0) < 6, m.salvar())

func test_guarda_o_fogo_no_save() -> bool:
	var m := _nova("fornalha", {&"cobre": 6}, {&"madeira": 1})
	_rodar(m, 5.0)
	var n := Maquina.new("fornalha")
	n.carregar(JSON.parse_string(JSON.stringify(m.salvar())))
	_rodar(n, 3.1)
	var certo := n.saida == {&"lingote_cobre": 2} and n.motivo(true).contains("carvão")
	return _diz(certo and Maquina.new("serraria").salvar().keys() == ["entrada", "saida", "fazendo", "andou"], n.salvar())

func test_gerador_queima_carvao() -> bool:
	var certo := true
	for id: StringName in [&"madeira", &"carvao", &"carvao_pedra"]:
		var m := Maquina.new("gerador")
		m.inserir(id, 1)
		var dura: float = Maquina.QUEIMA_S * float(Dados.item(id)["queima"])
		_rodar(m, dura - 1.0)
		certo = certo and m.trabalhando
		_rodar(m, 2.0)
		certo = _diz(certo and not m.trabalhando and m.conteudo().is_empty(), [id, m.salvar()])
	# madeira que chega no meio não apaga o carvão que já está queimando
	var g := Maquina.new("gerador")
	g.inserir(&"carvao", 1)
	_rodar(g, Maquina.QUEIMA_S * 4.0 - 10.0)
	g.inserir(&"madeira", 1)
	_rodar(g, 11.0)
	return _diz(certo and g.conteudo() == {&"madeira": 1}, g.salvar())

func test_lingote_nao_se_faz_mais_a_mao() -> bool:
	var inv := Inventario.new()
	for id: StringName in [&"cobre", &"ferro", &"estanho", &"madeira", &"lingote_cobre", &"lingote_estanho"]:
		inv.adicionar(id, 50)
	var certo := true
	for r: Dictionary in Dados.receitas():
		if r["estacao"] == "furn":
			certo = certo and Craft.motivo(r, inv, [&"furn"]).contains("fornalha") and not Craft.fabricar(r, inv, [&"furn"])
			certo = certo and (r["saida"] == "carvao" or not r["custo"].has("madeira"))
	return certo

func _montar() -> void:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	c = Construcao.new()
	c.montar(m)
	Jogo.construcao = c
	f = Fabrica.new()
	f.montar(c)
	Jogo.fabrica = f

func _limpar() -> void:
	f.free()
	c.free()
	Jogo.fabrica = null
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()

func _por(id: StringName, x: int, z: int, giro := 0) -> Estrutura:
	c.colocar(id, Vector3i(x, Y, z), giro)
	return c.em(Vector3i(x, Y, z))

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 20):
		f.passo(0.05)

func test_a_comum_trabalha_sem_fio_e_nao_aceita_um() -> bool:
	_montar()
	var forno := _por(&"fornalha", 60, 60)
	var poste := _por(&"poste", 63, 60)
	f.peca(forno).inserir(&"cobre", 2)
	f.peca(forno).inserir(&"madeira", 1)
	_andar(1.0)
	var certo := f.trabalhando(forno) and f.motivo(forno) == "" and f.energia.pode_ligar(poste, forno).contains("kit")
	_andar(3.2)
	certo = certo and f.peca(forno).saida == {&"lingote_cobre": 1} and not f.trabalhando(forno)
	certo = _diz(certo and not c.estacoes_perto(forno.position).has(&"furn"), [f.peca(forno).salvar(), f.motivo(forno)])
	_limpar()
	return certo

# Baú de minério e madeira de um lado, baú vazio do outro: ninguém carrega nada.
func test_esteira_enche_o_lugar_certo() -> bool:
	_montar()
	var g := _por(&"gerador", 60, 63)
	f.peca(g).inserir(&"carvao_pedra", 3)
	var de := _por(&"bau", 60, 60)
	_por(&"esteira", 61, 60, 1)
	var forno := _por(&"fornalha", 62, 60)
	var sai := _por(&"esteira", 63, 60, 1)
	var ate := _por(&"bau", 64, 60)
	f.ligar(g, sai)
	f.ligar(g, c.em(Vector3i(61, Y, 60)))
	for id: StringName in [&"madeira", &"cobre"]:
		f.peca(de).inserir(id, 2 if id == &"madeira" else 8)
	_andar(60.0)
	var certo := _diz(f.peca(ate).conteudo() == {&"lingote_cobre": 4} and f.peca(de).conteudo().is_empty() and f.peca(forno).conteudo().is_empty(),
		[f.peca(de).conteudo(), f.peca(forno).salvar(), f.peca(ate).conteudo()])
	_limpar()
	return certo

func test_eletrica_no_fio_e_quebrada_volta_inteira() -> bool:
	_montar()
	var g := _por(&"gerador", 60, 63)
	var forno := _por(&"fornalha_eletrica", 66, 60)
	f.peca(g).inserir(&"madeira", 1)
	f.peca(forno).inserir(&"cobre", 6)
	_andar(3.0)
	var certo := not f.trabalhando(forno) and f.energia.pode_ligar(g, forno) == ""
	f.ligar(g, forno)
	_andar(4.2)
	certo = certo and f.peca(forno).saida == {&"lingote_cobre": 2} and f.trabalhando(forno)
	c.quebrar(Vector3i(66, Y, 60))
	var caiu := {}
	for d in Jogo.drops.lista():
		caiu[d.id] = caiu.get(d.id, 0) + d.n
	certo = _diz(certo and caiu == {&"fornalha_eletrica": 1, &"lingote_cobre": 2, &"cobre": 2, &"fio_cobre": 1}, caiu)
	_limpar()
	return certo

# Apagada não tem luz, fumaça nem barulho; acesa, a luz não faz sombra (no celular, sombra de luz pesa mais que tudo).
func test_fogo_so_trabalhando_e_sem_sombra() -> bool:
	_montar()
	var raiz: Node = Engine.get_main_loop().root
	raiz.add_child(c)
	raiz.add_child(f)
	f.set_physics_process(false)  # quem manda no aceso aqui é o teste
	var certo := true
	for tipo: StringName in [&"fornalha", &"fornalha_eletrica"]:
		var forno := _por(tipo, 60 if tipo == &"fornalha" else 66, 60)
		var luz: OmniLight3D = forno.find_children("*", "OmniLight3D", true, false)[0]
		for aceso: bool in [false, true, false]:
			f.peca(forno).trabalhando = aceso
			for k in 60:
				await Engine.get_main_loop().process_frame
			certo = _diz(luz.is_visible_in_tree() == aceso and not luz.shadow_enabled, [tipo, aceso, luz.is_visible_in_tree()]) and certo
			for p: CPUParticles3D in forno.find_children("*", "CPUParticles3D", true, false):
				certo = _diz(p.emitting == aceso, [tipo, aceso, "fumaça", p.emitting]) and certo
			for s: AudioStreamPlayer3D in forno.find_children("*", "AudioStreamPlayer3D", true, false):
				certo = _diz((s.playing and not s.stream_paused) == aceso, [tipo, aceso, "som", s.playing, s.stream_paused]) and certo
	raiz.remove_child(f)
	raiz.remove_child(c)
	_limpar()
	return certo
