extends RefCounted
# As quests da ravina (tarefa T4): dizem onde fica a mais perto, e cada uma se cumpre andando até o lugar.

func test_achar_descer_e_entrar() -> bool:
	Jogo.semente = 4242
	Berco.ligado = true
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.concluidos = []
	var j := Jogo.jogador
	var pegadas: Pegadas = p.get_children().filter(func(n: Node) -> bool: return n is Pegadas)[0]
	var pr := Jogo.progressao
	pegadas.olhar()
	var certo := [Berco.dizer("fica {ravina}.").contains("na sua ilha, pro "), not pr.feito("achou:ravina")]
	var r: Ravina = Jogo.ravinas.lista[0]
	var beira := r.coluna(0.0, Ravina.LARGO + 3.0)
	j.corpo.position = Vector3(beira.x + 0.5, Jogo.mundo.altura(beira.x, beira.y), beira.y + 0.5)
	pegadas.olhar()
	certo.append_array([pr.feito("achou:ravina"), not pr.feito("desceu:ravina")])
	var fundo := r.coluna(4.0, 0.0)
	j.corpo.position = Vector3(fundo.x + 0.5, Ravina.FUNDO + 1, fundo.y + 0.5)
	pegadas.olhar()
	certo.append_array([pr.feito("desceu:ravina"), not pr.feito("achou:geodo")])
	Jogo.arquipelago.garantir("grande")
	var la: Ravina = Jogo.ravinas.lista[-1]
	for s: Array in la.salas:
		if s[0] == "geodo":
			j.corpo.position = SalasDaRavina.meio_do_geodo(la, s) + Vector3.DOWN * 2.0
			pegadas.olhar()
			certo.append(pr.feito("achou:geodo"))
	certo.append(certo.size() == 7 and Berco.dizer("{ravina}").begins_with("na Terra Grande, pro "))
	p.free()
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
