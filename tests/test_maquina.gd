extends RefCounted
# A serraria (tarefa A5): só anda com energia, e nada some nem aparece do nada.

const Y := Mundo.NIVEL_AGUA + 1

func _rodar(m: Maquina, segundos: float, ligada := true) -> void:
	for i in int(segundos * 20):
		m.processar(0.05, ligada)

func test_tres_viram_cinco_so_com_energia() -> bool:
	var m := Maquina.new("serraria")
	var certo := m.inserir(&"madeira", 7) == 0 and m.motivo(false) != ""
	_rodar(m, 10.0, false)
	certo = certo and m.entrada == {&"madeira": 7} and m.saida.is_empty()
	_rodar(m, 2.4)
	certo = certo and m.saida.is_empty() and m.motivo(true) == ""  # ainda serrando, e nada foi gasto
	certo = certo and m.entrada == {&"madeira": 7}
	_rodar(m, 0.3)
	certo = certo and m.saida == {&"tabua": 5} and m.entrada == {&"madeira": 4}
	_rodar(m, 10.0)
	certo = certo and m.saida == {&"tabua": 10} and m.entrada == {&"madeira": 1} and m.motivo(true) != ""
	if not certo:
		print(m.entrada, m.saida, " '", m.motivo(true), "'")
	return certo

func test_saida_cheia_nao_perde() -> bool:
	var m := Maquina.new("serraria")
	var gastou := 0
	for k in 10:
		gastou += 30 - m.inserir(&"madeira", 30)
		_rodar(m, 40.0)
	var tabuas: int = m.saida[&"tabua"]
	var certo: bool = m.motivo(true) == "Saída cheia" and (gastou - m.entrada[&"madeira"]) * 5 == tabuas * 3 and tabuas <= Maquina.CABE_PRONTO
	# tirou, volta a andar
	certo = certo and m.proximo() == &"tabua" and m.tirar(&"tabua", 99) == tabuas and m.proximo() == &""
	_rodar(m, 3.0)
	certo = certo and m.saida == {&"tabua": 5}
	return certo

func test_so_aceita_o_que_usa_e_ate_encher() -> bool:
	var m := Maquina.new("serraria")
	return not m.aceita(&"pedra") and m.inserir(&"pedra", 3) == 3 and m.aceita(&"madeira") \
		and m.inserir(&"madeira", Maquina.CABE + 8) == 8 and not m.aceita(&"madeira") and m.conteudo() == {&"madeira": Maquina.CABE}

func test_salva_no_meio_do_servico() -> bool:
	var m := Maquina.new("serraria")
	m.inserir(&"madeira", 6)
	_rodar(m, 4.0)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(m.salvar()))
	var n := Maquina.new("serraria")
	n.carregar(salvo)
	_rodar(n, 1.2)
	return n.saida == {&"tabua": 10} and n.entrada.is_empty()

func _montar() -> Jogador:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			var molhado := absi(z - 65) <= 1
			m.blocos[Mundo.indice(Vector3i(x, Y - 2, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = Vector2i.RIGHT
	Jogo.mundo = m
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	Jogo.fabrica = Fabrica.new()
	Jogo.fabrica.montar(Jogo.construcao)
	var j := Jogador.new()
	j.montar(m)
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	j._pular_pra(Vector3(60.5, Y, 57.5))
	Jogo.construcao.colocar(&"roda_agua", Vector3i(60, Y - 1, 65), 0)
	Jogo.construcao.colocar(&"serraria", Vector3i(60, Y, 59), 0)
	Jogo.fabrica.ligar(Jogo.construcao.em(Vector3i(60, Y, 65)), _serra())
	return j

func _serra() -> Estrutura:
	return Jogo.construcao.em(Vector3i(60, Y, 59))

func _limpar(j: Jogador) -> void:
	Jogo.fabrica.free()
	Jogo.fabrica = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.jogador = null
	j.free()
	Jogo.mundo.free()

func _andar(segundos: float) -> void:
	for i in int(segundos * 20):
		Jogo.fabrica.passo(0.05)

func test_da_mochila_pra_mochila() -> bool:
	var j := _montar()
	j.inventario.adicionar(&"madeira", 10)
	j.inventario.adicionar(&"pedra", 5)
	var certo := j.interacao.guardar(_serra(), &"madeira", 99) == "" and j.inventario.contar(&"madeira") == 0
	certo = certo and j.interacao.guardar(_serra(), &"pedra", 5) != "" and j.inventario.contar(&"pedra") == 5
	_andar(10.0)
	certo = certo and j.interacao.retirar(_serra(), &"tabua", 99) == "" and j.inventario.contar(&"tabua") == 15
	certo = certo and j.interacao.retirar(_serra(), &"madeira", 99) == "" and j.inventario.contar(&"madeira") == 1
	# longe não mexe
	j._pular_pra(Vector3(75.5, Y, 75.5))
	certo = certo and j.interacao.guardar(_serra(), &"madeira", 1) != "" and j.inventario.contar(&"madeira") == 1
	_limpar(j)
	return certo

func test_mochila_cheia_nao_perde() -> bool:
	var j := _montar()
	j.inventario.adicionar(&"madeira", 3)
	j.interacao.guardar(_serra(), &"madeira", 3)
	_andar(3.0)
	j.inventario.adicionar(&"tabua", 97)
	for i in Inventario.TAMANHO:
		if j.inventario.slots[i] == null:
			j.inventario.slots[i] = {"id": &"pedra", "n": 99}
	var certo := j.interacao.retirar(_serra(), &"tabua", 5) == "" and j.inventario.contar(&"tabua") == 99
	certo = certo and (Jogo.fabrica.peca(_serra()) as Maquina).saida == {&"tabua": 3}
	certo = certo and j.interacao.retirar(_serra(), &"tabua", 5) != ""
	_limpar(j)
	return certo

func test_quebrar_solta_tudo_e_o_save_guarda() -> bool:
	var j := _montar()
	(Jogo.fabrica.peca(_serra()) as Maquina).inserir(&"madeira", 5)
	_andar(3.0)
	var obras: Dictionary = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(Jogo.fabrica.salvar()))
	Jogo.construcao.quebrar(Vector3i(61, Y, 60))
	var caiu := {}
	for d in Jogo.drops.lista():
		caiu[d.id] = caiu.get(d.id, 0) + d.n
	var certo := caiu == {&"serraria": 1, &"tabua": 5, &"madeira": 2, &"fio_cobre": 1}
	Jogo.construcao.carregar(obras)
	Jogo.fabrica.carregar(dentro)
	certo = certo and Jogo.fabrica.peca(_serra()).conteudo() == {&"tabua": 5, &"madeira": 2}
	certo = certo and Jogo.drops.lista().size() == 4  # carregar não derruba nada
	_limpar(j)
	return certo

# A tela de verdade: abre com o jogo, clica e fecha.
func test_tela() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var y := 45
	for x in range(60, 70):
		for z in range(60, 70):
			Jogo.mundo.definir_bloco(Vector3i(x, y - 1, z), Mundo.Bloco.TERRA)
	p.jogador._pular_pra(Vector3(64.5, y, 64.5))
	Jogo.construcao.colocar(&"serraria", Vector3i(64, y, 61), 0)
	var e := Jogo.construcao.em(Vector3i(64, y, 61))
	p.jogador.inventario.adicionar(&"madeira", 8)
	e.interagir(p.jogador)
	var certo := p.tela_maquina.visible and Jogo.pausado and e.texto_acao() != ""
	p.tela_maquina.mochila[0].clicado.emit(false, true)  # shift + clique manda direto
	var m: Maquina = Jogo.fabrica.peca(e)
	certo = certo and m.entrada == {&"madeira": 8} and p.jogador.inventario.contar(&"madeira") == 0
	p.tela_maquina.dentro[0].clicado.emit(false, true)
	certo = certo and m.entrada.is_empty() and p.jogador.inventario.contar(&"madeira") == 8
	p.tela_maquina.fechar()
	certo = certo and not p.tela_maquina.visible and not Jogo.pausado
	p.free()
	return certo
