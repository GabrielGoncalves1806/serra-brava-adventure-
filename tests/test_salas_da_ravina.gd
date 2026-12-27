extends RefCounted
# O que a ravina tem dentro da rocha (tarefa T3): as salas que couberam vão no save, a rocha em volta é inteira, o baú entra uma vez só, e a parede que sopra tapa a sala dela até alguém quebrar.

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

func _a_da_grande() -> Ravina:
	return Jogo.ravinas.lista.filter(func(r: Ravina) -> bool: return not Mundo.em_casa(r.meio.x, r.meio.y))[0]

# A pé, do fundo da ravina, se chega a uma destas células?
func _chega(r: Ravina, alvos: Array) -> bool:
	for u in range(0, 8):
		var c := r.coluna(u, 0.0)
		for y in range(Ravina.FUNDO, Ravina.FUNDO + 3):
			var pe := Vector3i(c.x, y, c.y)
			if not Jogo.mundo.barra(pe) and not Jogo.mundo.barra(pe + Vector3i.UP) and Jogo.mundo.solido(pe + Vector3i.DOWN):
				var chao := Trilha.chao(Jogo.mundo, pe, 170, 20000)
				return alvos.any(func(a: Vector3i) -> bool: return chao.has(a))
	return false

func test_as_quatro_salas_com_save() -> bool:
	var p := _abrir(12345, true)
	Jogo.arquipelago.garantir("grande")
	var r := _a_da_grande()
	var quais := r.salas.map(func(s: Array) -> String: return s[0])
	var certo := [quais.has("acampamento"), quais.has("geodo"), quais.has("lago"), quais.has("sopro")]
	if certo.has(false):
		_fechar(p)
		return _deu(certo, "salas %s" % [quais])
	var parede: ParedeQueSopra
	for no in Jogo.ravinas.get_children():
		if no is ParedeQueSopra and not Mundo.em_casa(no._face.x, no._face.z):
			parede = no
	for s: Array in r.salas:
		var ar := SalasDaRavina.vazio(r, s)
		var chao := ar.keys().filter(func(c: Vector3i) -> bool: return not ar.has(c + Vector3i.DOWN) and not Jogo.mundo.barra(c) and Jogo.mundo.solido(c + Vector3i.DOWN) and absf(r.daqui(c.x, c.z).y) > Ravina.LARGO + 2.0)
		certo.append(_chega(r, chao) == (s[0] != "sopro"))   # na que sopra, só depois de quebrar
		if s[0] == "lago":
			for c: Vector3i in SalasDaRavina.agua(r, s):
				certo.append(Jogo.mundo.bloco(c) == Mundo.Bloco.AGUA)
				for d in Ravina.PRA_TODO_LADO:   # não vaza: ou é rocha, ou é mais água, ou é o ar de cima
					certo.append(Jogo.mundo.bloco(c + d) != Mundo.Bloco.AR or d == Vector3i.UP)
			# e dá peixe de caverna em quase todo ele: é o lago que o Diário promete
			var de_cima := SalasDaRavina.agua(r, s).keys().filter(func(c: Vector3i) -> bool: return Jogo.mundo.bloco(c + Vector3i.UP) == Mundo.Bloco.AR)
			var pesca := de_cima.filter(func(c: Vector3i) -> bool: return Peixes.lugar(Jogo.mundo, c) == "caverna")
			certo.append(de_cima.size() > 20 and pesca.size() > de_cima.size() * 0.8)
		if s[0] == "sopro":
			certo.append_array([parede != null and not parede.aberta and parede.visible, parede._tampa.size() in [2, 4]])
			for c: Vector3i in parede._tampa:
				Jogo.mundo.definir_bloco(c, Mundo.Bloco.AR)
			certo.append_array([parede.aberta, not parede.visible, _chega(r, chao)])
	# o baú: só quando alguém chega, uma vez, e o que se tirou dele não volta
	var baus: Array = Jogo.ravinas._baus.keys()
	certo.append_array([baus.size() >= 2, baus.all(func(b: Vector3i) -> bool: return Jogo.construcao.em(b) == null)])
	for b: Vector3i in baus:
		Jogo.jogador.corpo.position = Trilha.meio(b + Vector3i.UP)
		Jogo.ravinas._olha_em = 0.0
		Jogo.ravinas._physics_process(0.1)
		certo.append(Jogo.construcao.em(b) != null and Jogo.construcao.em(b).tipo == "bau")
	var quantos := Jogo.construcao.todas().size()
	Jogo.ravinas._olha_em = 0.0
	Jogo.ravinas._physics_process(0.1)
	certo.append(Jogo.construcao.todas().size() == quantos)
	var levou: Vector3i = baus[0]
	Jogo.construcao.quebrar(levou)
	var salas := JSON.stringify(r.salas)
	certo.append(Salvar.salvar() == OK)
	_fechar(p)
	p = _abrir(12345, true)
	r = _a_da_grande()
	Jogo.jogador.corpo.position = Trilha.meio(levou + Vector3i.UP)
	Jogo.ravinas._olha_em = 0.0
	Jogo.ravinas._physics_process(0.1)
	certo.append_array([JSON.stringify(r.salas) == salas, Jogo.construcao.em(levou) == null, Jogo.construcao.em(baus[1]) != null])
	for no in Jogo.ravinas.get_children():
		if no is ParedeQueSopra and not Mundo.em_casa(no._face.x, no._face.z):   # a de casa ninguém quebrou
			certo.append(no.aberta)
	_fechar(p, true)
	return _deu(certo, "salas")

# Partida gravada com a ravina, antes de as salas existirem: ela ganha as dela, no mesmo lugar. Com coisa de alguém ali perto, fica como estava.
func test_a_ravina_gravada_sem_salas_ganha_as_dela() -> bool:
	var p := _abrir(777, true)
	Jogo.arquipelago.garantir("grande")
	var inteira := _a_da_grande().salvar()
	var certo := [Salvar.salvar() == OK]
	_fechar(p)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Salvar.caminho))
	for com_casa: bool in [false, true]:
		var antiga: Dictionary = d.duplicate(true)
		for r: Array in antiga["sistemas"]["ravinas"]["lista"]:
			r.resize(6)
		if com_casa:
			antiga["sistemas"]["construcoes"]["lista"].append(["cerca", int(inteira[1]) + Mundo.MEIO + 3, 40, int(inteira[2]) + Mundo.MEIO + 3, 0, "", 0.0])
			antiga["versao"] = Salvar.COM_MAR
		var f := FileAccess.open(Salvar.caminho, FileAccess.WRITE)
		f.store_string(JSON.stringify(antiga))
		f.close()
		p = _abrir(777, true)
		Jogo.arquipelago.garantir("grande")
		var agora := _a_da_grande().salvar()
		certo.append_array([agora.slice(0, 6) == inteira.slice(0, 6), agora[6].is_empty() if com_casa else agora[6].size() >= inteira[6].size() and agora[6].size() > 2])
		_fechar(p, com_casa)
	return _deu(certo, "gravada sem salas")

# Rocha furada, ou de alguém: aquela sala não entra, e a ravina fica sem ela.
func test_onde_nao_cabe_nao_entra() -> bool:
	var r := Ravina.new(Vector2i(400, 400), 0.3, 78, 77)
	var terra := _Terra.new()
	r.obra(terra)
	var todo := func(_c: Vector2i) -> bool: return true
	var salas := SalasDaRavina.escolher(r, terra, todo)
	var certo := [salas.size() == 4]
	for s: Array in salas:
		var ar := SalasDaRavina.vazio(r, s)
		for c: Vector3i in ar:
			if absf(r.daqui(c.x, c.z).y) > Ravina.LARGO + 3.0:
				terra.furos[c] = true
				break
	var de_novo := SalasDaRavina.escolher(r, terra, todo)
	certo.append(de_novo.all(func(s: Array) -> bool: return not salas.has(s)))
	certo.append(SalasDaRavina.escolher(r, _Terra.new(), func(_c: Vector2i) -> bool: return false).is_empty())
	return _deu(certo, "%s" % [salas])

# Terra lisa, de rocha até o y 36.
class _Terra:
	var furos := {}

	func nasceu(_x: int, _z: int) -> int:
		return 36

	func linha(x: int, y: int, z: int, n: int) -> PackedByteArray:
		var l := PackedByteArray()
		for k in n:
			l.append(Mundo.Bloco.AR if y > 36 or furos.has(Vector3i(x + k, y, z)) else Mundo.Bloco.PEDRA)
		return l
