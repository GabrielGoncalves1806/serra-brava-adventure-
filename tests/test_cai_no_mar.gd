extends RefCounted
# O que cai onde não dá pé boia (tarefa L65): dá pra buscar o que se largou no mar. Quem desmaia deixa o corpo: test_caido.gd.

func _abrir() -> Principal:
	Jogo.semente = 777
	Jogo.tempo = 0.0
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.mapa]:
		no.set_process(false)
		no.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _passar(segundos: float) -> void:
	for k in int(segundos * 60):
		for d in Jogo.drops.lista():
			d._physics_process(1.0 / 60.0)

func test_o_que_se_larga_no_mar_fundo_se_busca() -> bool:
	var p := _abrir()
	var j := p.jogador
	var onde := Vector3(330.5, Nado.BOIA, 128.5)
	j.inventario.slots[0] = {"id": &"lingote_ferro", "n": 10}
	j.corpo.position = Jogo.mundo.comeco()
	Jogo.drops.soltar(&"lingote_ferro", 10, onde)
	_passar(5.0)
	var certo := [Jogo.mundo.mar_aberto(onde), Jogo.drops.lista().size() == 1]
	var d := Jogo.drops.lista()[0]
	certo.append(absf(d.position.y - Mundo.NIVEL_AGUA) < 1.0)
	# do barco também se alcança
	var b := Jogo.barcos.por(Vector2(d.position.x + 0.8, d.position.z), 0.0)
	j.embarcar(b)
	_passar(2.0)
	certo.append(j.inventario.contar(&"lingote_ferro") == 20)
	_fechar(p)
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func test_o_que_ja_estava_no_fundo_sobe_e_em_terra_nada_muda() -> bool:
	var p := _abrir()
	p.jogador.corpo.position = Vector3(128.5, 60, 128.5)
	Jogo.drops.soltar(&"madeira", 3, Vector3(330.5, 28.0, 128.5))
	var x := 100
	var chao := Jogo.mundo.altura(x, 100)
	Jogo.drops.soltar(&"pedra", 3, Vector3(x + 0.5, chao + 3.0, 100.5))
	_passar(6.0)
	var y := {}
	for d in Jogo.drops.lista():
		y[d.id] = d.position.y
	var certo := [absf(y[&"madeira"] - Mundo.NIVEL_AGUA) < 1.0, is_equal_approx(y[&"pedra"], chao)]
	_fechar(p)
	if certo.has(false):
		print("   ", certo, y)
	return not certo.has(false)

func test_entrar_no_barco_para_a_batida() -> bool:
	var p := _abrir()
	var j := p.jogador
	j._golpe = 0.8
	j.embarcar(Jogo.barcos.por(Vector2(330.5, 128.5), 0.0))
	var certo := j.barulho() == 0.0
	_fechar(p)
	return certo

# Uma sala seca embaixo do mar, como as da raiz da árvore oca que passam da praia (tarefa W42): lá não se boia, não se cansa nem se afoga, e o que cai fica no chão.
func test_embaixo_do_mar_nao_e_mar() -> bool:
	var p := _abrir()
	var j := p.jogador
	var chao := 8
	for x in range(326, 335):
		for z in range(124, 133):
			for y in range(chao - 1, chao + 5):
				Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == chao - 1 or y == chao + 4 else Mundo.Bloco.AR)
	var la := Vector3(330.5, chao, 128.5)
	j.corpo.position = la
	j.estamina = j.estamina_max
	var vida := j.status.vida
	Jogo.drops.soltar(&"pedra", 3, la + Vector3(3, 1, 0))
	for k in 60 * 4:
		Nado.passar(j, 4.0, 1.0 / 60.0)
		j.corpo.mover(Vector3.ZERO, 1.0 / 60.0)
	_passar(4.0)
	var d := Jogo.drops.lista()[0]
	var alturas := [j.corpo.position.y, d.position.y]
	var certo := [Jogo.mundo.mar_aberto(Vector3(330.5, Nado.BOIA, 128.5)), not Jogo.mundo.mar_aberto(la), absf(j.corpo.position.y - chao) < 0.05, j.estamina == j.estamina_max, j.status.vida == vida, absf(d.position.y - chao) < 0.3]
	_fechar(p)
	if certo.has(false):
		print("   ", certo, alturas)
	return not certo.has(false)
