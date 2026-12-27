extends RefCounted
# A ravina em mundo novo (tarefa T1): uma na ilha de casa e outra na Terra Grande, sem mudar o lugar de nenhuma dungeon.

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

# Mundo novo: as dungeons escolhem o lugar delas como antes, uma ravina menor nasce na ilha de casa, e a da Terra Grande vem com a ilha.
func test_no_mundo_novo() -> bool:
	var p := _abrir(4242, true)
	var mina := Jogo.masmorras.lista[0].canto
	var de_casa := Jogo.ravinas.lista.filter(func(r: Ravina) -> bool: return Mundo.em_casa(r.meio.x, r.meio.y))
	var certo := [de_casa.size() == 1]
	for r: Ravina in de_casa:
		certo.append_array([_da_pra_ir(r), Vector2(r.meio - Vector2i.ONE * Mundo.MEIO).length() < 105.0, Jogo.mundo.diferencas.is_empty()])
		for k in Jogo.ravinas.ocupadas():
			certo.append(Jogo.masmorras.em(k) == null)
	Jogo.arquipelago.garantir("grande")
	var la := Jogo.ravinas.lista.filter(func(r: Ravina) -> bool: return not Mundo.em_casa(r.meio.x, r.meio.y))
	certo.append(la.size() == 1)
	for r: Ravina in la:
		certo.append_array([_da_pra_ir(r), Jogo.ravinas.feitas.has(r)])
	var cantos := Jogo.masmorras.lista.map(func(m: Masmorra) -> Vector3i: return m.canto)
	_fechar(p)
	# sem ravina nenhuma, as três dungeons ficam no mesmo lugar
	Jogo.semente = 4242
	Berco.ligado = false
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Berco.ligado = true
	Berco.nascer()
	certo.append(Jogo.masmorras.lista[0].canto == mina)
	Jogo.ravinas.tentou = Ravinas.PARTIDAS
	Jogo.arquipelago.garantir("grande")
	certo.append_array([Jogo.ravinas.lista.is_empty(), Jogo.masmorras.lista.map(func(m: Masmorra) -> Vector3i: return m.canto) == cantos])
	_fechar(p)
	return _deu(certo, "mundo novo")
