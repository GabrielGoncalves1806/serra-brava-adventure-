extends RefCounted
# A fornalha com energia funde sozinha (tarefa A6). Sem energia, continua como sempre foi.

func _rodar(m: Maquina, segundos: float, ligada := true) -> void:
	for i in int(segundos * 20):
		m.processar(0.05, ligada)

func _encher(m: Maquina, coisas: Dictionary) -> void:
	for id: StringName in coisas:
		m.inserir(id, coisas[id])

func test_as_mesmas_receitas_de_fundir_a_mao() -> bool:
	var certo := true
	for r: Dictionary in Dados.receitas():
		if r["estacao"] != "furn":
			continue
		var m := Maquina.new("fornalha")
		for id: String in r["custo"]:
			m.inserir(StringName(id), int(r["custo"][id]))
		_rodar(m, 10.0, false)
		certo = certo and m.saida.is_empty()
		_rodar(m, 3.8)
		certo = certo and m.saida.is_empty()
		_rodar(m, 0.4)
		if not certo or m.saida != {StringName(r["saida"]): int(r["qtd"])} or not m.entrada.is_empty():
			print(r["id"], ": ", m.entrada, " -> ", m.saida)
			certo = false
	return certo

func test_tudo_misturado_nao_perde_nada() -> bool:
	var m := Maquina.new("fornalha")
	_encher(m, {&"cobre": 8, &"estanho": 4, &"ferro": 2, &"madeira": 20})
	_rodar(m, 60.0)
	var certo := m.saida == {&"lingote_cobre": 4, &"lingote_estanho": 2, &"lingote_ferro": 1} and m.entrada == {&"madeira": 12}
	# o lingote que volta pra dentro vira bronze
	_encher(m, {&"lingote_cobre": m.tirar(&"lingote_cobre", 4), &"lingote_estanho": m.tirar(&"lingote_estanho", 2)})
	_rodar(m, 20.0)
	certo = certo and m.saida == {&"lingote_ferro": 1, &"bronze": 2}
	if not certo:
		print(m.entrada, " -> ", m.saida)
	return certo

func test_diz_o_que_falta() -> bool:
	var m := Maquina.new("fornalha")
	var certo := m.motivo(true).contains("minério")
	m.inserir(&"cobre", 2)
	certo = certo and m.motivo(true) == "Falta madeira"
	m.inserir(&"madeira", 1)
	certo = certo and m.motivo(true) == "" and m.motivo(false).contains("energia")
	return certo

# Sem energia e vazia, E abre as receitas, como desde o M4. Com fio, abre a máquina.
func test_e_abre_a_tela_certa() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var m := Jogo.mundo
	var y := 45
	for x in range(60, 72):
		for z in range(60, 70):
			m.definir_bloco(Vector3i(x, y - 1, z), Mundo.Bloco.TERRA)
	p.jogador._pular_pra(Vector3(64.5, y, 64.5))
	Jogo.construcao.colocar(&"fornalha", Vector3i(64, y, 62), 0)
	var e := Jogo.construcao.em(Vector3i(64, y, 62))
	e.interagir(p.jogador)
	var certo := p.mochila.visible and not p.tela_maquina.visible
	p.mochila.fechar()
	# roda numa poça que corre, só pra dar energia
	for x in range(66, 69):
		m.definir_bloco(Vector3i(x, Mundo.NIVEL_AGUA, 64), Mundo.Bloco.AGUA)
	Jogo.construcao.colocar(&"roda_agua", Vector3i(66, y, 64), 0)
	Jogo.fabrica.ligar(Jogo.construcao.em(Vector3i(66, y, 64)), e)
	Jogo.fabrica.passo(0.05)
	e.interagir(p.jogador)
	certo = certo and p.tela_maquina.visible and not p.mochila.visible and p.tela_maquina.a_mao.visible
	# e dela ainda dá pra ir fundir à mão
	p.tela_maquina.a_mao.pressed.emit()
	certo = certo and p.mochila.visible and not p.tela_maquina.visible
	p.mochila.fechar()
	p.free()
	return certo
