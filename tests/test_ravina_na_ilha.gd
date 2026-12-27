extends RefCounted
# A ravina na Terra Grande de quem já tem coisa lá (tarefa T1): nasce uma vez, longe do que é da pessoa, dá pra sair dela a pé, a luz chega no fundo, e volta do save igual.

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _abrir(semente: int, nasce: bool) -> Principal:
	Jogo.semente = semente
	Berco.ligado = nasce
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _fechar(p: Principal, apaga := false) -> void:
	if apaga:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	p.get_parent().remove_child(p)
	p.free()
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

# Os blocos da ravina e em volta, por cima e por baixo.
func _retrato(r: Ravina) -> int:
	var tudo := PackedByteArray()
	for x in range(r.meio.x - 48, r.meio.x + 49, 2):
		for y in range(4, 44, 2):
			tudo.append_array(Jogo.mundo.linha(x, y, r.meio.y - 20, 1))
			for z in range(r.meio.y - 48, r.meio.y + 49, 3):
				tudo.append(Jogo.mundo.bloco(Vector3i(x, y, z)))
	return hash(tudo)

# Da superfície se vai a pé até o fundo, e do fundo se volta, no mundo como ele ficou.
func _da_pra_ir(r: Ravina) -> bool:
	var pe := Vector3i.ZERO
	for u in range(0, 8):  # chão livre lá embaixo: pode ter pedra solta
		var c := r.coluna(u, 0.0)
		for y in range(Ravina.FUNDO, Ravina.FUNDO + 3):
			var p := Vector3i(c.x, y, c.y)
			if pe == Vector3i.ZERO and not Jogo.mundo.barra(p) and not Jogo.mundo.barra(p + Vector3i.UP) and Jogo.mundo.solido(p + Vector3i.DOWN):
				pe = p
	var veio := Trilha.chao(Jogo.mundo, pe, 150, 15000)
	for p: Vector3i in veio:
		if p.y > Mundo.NIVEL_AGUA and p.y > Jogo.mundo.nasceu(p.x, p.z):  # a primeira em que se vê o chão de cima: o caminho até ela é por dentro da ravina, e não por uma caverna
			return Trilha.ate(veio, p).all(func(q: Vector3) -> bool: return absf(r.daqui(int(q.x), int(q.z)).y) < Ravina.LARGO + 4.0)
	return false

# Alguém já tem casa lá: a ilha vem antes de abrir, e a ravina nasce longe. Depois, volta do save igual, com o que se mexeu nela por cima.
func test_na_terra_grande_com_casa_e_save() -> bool:
	var p := _abrir(777, false)
	Jogo.arquipelago.garantir("grande")
	var livre: Ravina = Ravinas.achar(Jogo.mundo, Rect2i(Jogo.arquipelago.prontas["grande"].origem, Vector2i.ONE * 512), Ravinas.NA_GRANDE, 5, [], Ravinas._nota(Jogo.arquipelago.prontas["grande"].info))
	var certo := [livre != null]
	var casa := Vector3i(livre.meio.x, Jogo.mundo.altura(livre.meio.x, livre.meio.y), livre.meio.y)
	for k in 3:
		Jogo.mundo.definir_bloco(casa + Vector3i(k, 0, 0), Mundo.Bloco.TABUA)   # bem onde ela gostaria de nascer
	Jogo.masmorras.tentou = {"mina": 2, "mata": 2, "gelada": 2}
	Jogo.masmorras.add_to_group("persistente")
	certo.append(Salvar.salvar() == OK)
	_fechar(p)
	p = _abrir(777, true)
	certo.append_array([Jogo.arquipelago.prontas.has("grande"), Jogo.ravinas.lista.size() == 1])
	if certo.has(false):
		_fechar(p, true)
		return _deu(certo, "não nasceu")
	var r := Jogo.ravinas.lista[0]
	certo.append(not Mundo.em_casa(r.meio.x, r.meio.y))
	for u in range(-int(r.metade()), int(r.metade()) + 1, 3):
		var c := r.coluna(u, 0.0)
		certo.append(maxi(absi(c.x - casa.x), absi(c.y - casa.z)) > Ravinas.DE_ALGUEM)
	certo.append_array([Jogo.mundo.bloco(casa) == Mundo.Bloco.TABUA, _da_pra_ir(r), Jogo.mundo.diferencas.size() == 3])
	# a luz do dia chega no fundo, mesmo embaixo da ponte
	var embaixo := r.coluna(r.ponte_do_alto(), 0.0)
	certo.append_array([Jogo.mundo.topo_da_luz(embaixo.x, embaixo.y) < Ravina.FUNDO + 3, Jogo.mundo.solido(Vector3i(embaixo.x, Jogo.mundo.nasceu(embaixo.x, embaixo.y), embaixo.y))])
	# nada do mapa ficou no ar em cima do buraco, e o que cresce no fundo está lá
	var no_fundo := 0
	for i: int in p.objetos._originais:
		var o: Dictionary = p.objetos._originais[i]
		if o.has("no_fundo"):
			no_fundo += 1
			certo.append(Jogo.mundo.solido(o["pos"] + Vector3i.DOWN) and p.objetos.ausente(o["pos"]) != "")
		elif Jogo.mundo.aberta(o["pos"]):
			certo.append(p.objetos.ausente(o["pos"]) == "")
	certo.append(no_fundo > 5)
	var c := r.coluna(0.0, 0.0)
	Jogo.mundo.definir_bloco(Vector3i(c.x, 20, c.y), Mundo.Bloco.TIJOLO)
	var era := _retrato(r)
	certo.append(Salvar.salvar() == OK)
	_fechar(p)
	p = _abrir(777, true)
	certo.append_array([Jogo.ravinas.lista.size() == 1, Jogo.ravinas.lista[0].salvar() == r.salvar(), _retrato(r) == era, Jogo.mundo.bloco(Vector3i(c.x, 20, c.y)) == Mundo.Bloco.TIJOLO, Jogo.mundo.diferencas.size() == 4])
	_fechar(p, true)
	return _deu(certo, "com casa lá")
