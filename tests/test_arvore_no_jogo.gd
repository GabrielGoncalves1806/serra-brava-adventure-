extends RefCounted
# A árvore oca no jogo (tarefa W40): nasce sozinha na mata da Terra Grande, uma vez só, e a partida antiga também ganha a dela.

const SEMENTES := [777, 12345]   # na segunda, o melhor chão plano tem uma ruína em cima

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func test_os_dados_dela() -> bool:
	var d := Dados.masmorra("arvore_oca")
	var certo := [not d.get("fora_do_jogo", false), d["nasce"]["ilha"] == "grande", not Berco.QUAIS.has("arvore_oca"), Berco.dizer("pro {arvore_oca}, e {mina}") == "pro horizonte, e horizonte"]
	# as quests, na aba Dungeons, uma pedindo a outra, e cada item e desenho que elas citam existe
	var ids := Dados.objetivos().map(func(o: Dictionary) -> String: return o["id"])
	var antes := "entrada"
	for id: String in ["arvore_oca", "arvore_porta", "arvore_rainha", "arvore_de_novo"]:
		if not ids.has(id):
			return _deu([false], "falta a quest %s" % id)
		var o: Dictionary = Dados.objetivos()[ids.find(id)]
		certo.append(o["ramo"] == "dungeons" and o["pede"] == [antes])
		certo.append(o["recompensa"].keys().all(func(i: String) -> bool: return not Dados.item(StringName(i)).is_empty()))
		certo.append(ResourceLoader.exists("res://assets/icones/%s.png" % o["icone"]))
		antes = id
	return _deu(certo)

# A Terra Grande levanta com ela de pé, na mata, com a porta pra fora; e o jogo sabe dizer pra que lado ela fica.
func test_nasce_com_a_terra_grande() -> bool:
	return SEMENTES.all(_nasce_direito)

func _nasce_direito(semente: int) -> bool:
	Jogo.semente = semente
	Jogo.tempo = 60.0
	Berco.ligado = false
	var p := Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.masmorras.tentou["mina"] = Berco.TENTA
	Berco.ligado = true
	Jogo.arquipelago.garantir("grande")
	var dela := Jogo.masmorras.lista.filter(func(m: Masmorra) -> bool: return m.planta.id == "arvore_oca")
	var certo := [dela.size() == 1]
	if dela.size() == 1:
		var d: Masmorra = dela[0]
		var porta := Vector3(d.porta_de_fora())
		certo.append_array([Jogo.mundo.bioma(porta) == Terreno.Bioma.MATA, not Jogo.mundo.barra(d.porta_de_fora()), Berco.dizer("{arvore_oca}") != "horizonte", d.planta.salas.size() >= 11])
		certo.append(_entrada_livre(d))
		if semente == SEMENTES[0]:
			certo.append(_do_fundo_nao_se_ve_a_mata(p, d))
	Berco.ligado = false
	p.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return _deu(certo, "semente %d" % semente)

# Onde o chão em volta do tronco é mais alto que o piso dele, a terra sai do vão da porta (tarefa W41): três de largo, até onde se fica de pé lá fora. Dali em diante, se o morro continua, sai em degraus.
func test_o_vao_da_porta_sem_terra() -> bool:
	return _deu([_da_pra_sair(1000, 1), _da_pra_sair(119785, 2)])

# alto = quanto o chão de fora passa do piso, no máximo, logo depois da porta: é o que faz desta ilha uma prova.
func _da_pra_sair(semente: int, alto_que_tem: int) -> bool:
	var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
	var ilha := Ilha.new(info, semente).levantar()
	Berco.construir(ilha, {"semente": semente, "de_pe": [], "novas": ["arvore_oca"], "de_alguem": [] as Array[Vector3i]})
	var lugar: Dictionary = ilha.dungeons[0]["lugar"]
	var pra := Caracol.rumo(lugar["desce"])
	var piso: Vector3i = (lugar["canto"] as Vector3i) + (ilha.dungeons[0]["planta"] as Planta).pe + Vector3i(0, lugar["desce"], 0)
	var alto := 0
	var tapado := []
	var cheio := func(p: Vector3i) -> bool: return ilha.trecho.blocos[ilha.trecho.indice(p)] not in [Mundo.Bloco.AR, Mundo.Bloco.AGUA]
	for longe in range(5, Caracol.PORTA + 2):
		for n in range(-1, 2):
			var c := piso + Vector3i(pra.x * longe + absi(pra.y) * n, 0, pra.y * longe + absi(pra.x) * n)
			alto = maxi(alto, ilha.trecho.topo[ilha.trecho.coluna(c.x, c.z)] - piso.y)
			for y in range(1, 4):
				if longe <= Caracol.PORTA and cheio.call(c + Vector3i.UP * y):
					tapado.append(c + Vector3i.UP * y)
	for n in range(-1, 2):   # e em cada fileira se sai a pé, um degrau por vez, com altura pra passar
		var pisa := piso.y + 1
		for longe in range(5, Caracol.PORTA + 9):
			var c := Vector3i(piso.x + pra.x * longe + absi(pra.y) * n, pisa, piso.z + pra.y * longe + absi(pra.x) * n)
			c.y += 1 if cheio.call(c) else 0 if cheio.call(c + Vector3i.DOWN) else -1
			if cheio.call(c) or cheio.call(c + Vector3i.UP) or not cheio.call(c + Vector3i.DOWN):
				tapado.append("não passa em %s" % c)
			pisa = c.y
	return _deu([ilha.dungeons.size() == 1, alto == alto_que_tem, tapado.is_empty()], "ilha %d, alto %d, tapado %s" % [semente, alto, tapado])

# Nas salas de baixo, a mata, o mato e o horizonte não se desenham (tarefa W43). O chão de cima sim: o teto das salas é dele. Abriu buraco nela, depois da vitória, volta tudo.
func _do_fundo_nao_se_ve_a_mata(p: Principal, d: Masmorra) -> bool:
	var se_ve := func() -> bool:
		p._process(0.0)
		return p.objetos.visible and p.relva.visible and p.ao_longe.visible
	var certo := []
	for k in d.planta.salas.size():
		p.jogador._pular_pra(d.meio_da_sala(k))
		certo.append(se_ve.call() == (k == Planta.ENTRADA))
		certo.append(p.visao.visible and p.visao._chao.values().all(func(no: MeshInstance3D) -> bool: return no.visible))
	for n in d.planta.portas.size():   # no vão de uma porta também: só o do tronco deixa ver
		p.jogador._pular_pra(Vector3(d.no_mundo(d.planta.portas[n].onde)) + Vector3(0.5, 0, 0.5))
		certo.append(se_ve.call() == (Planta.ENTRADA in [d.planta.portas[n].de, d.planta.portas[n].ate]))
	p.jogador._pular_pra(Trilha.meio(d.porta_de_fora()))
	certo.append(se_ve.call())
	# venceu, e a pedra se soltou: enquanto está inteira, nada muda; com um buraco na casca, dá pra ver lá fora
	p.jogador._pular_pra(d.meio_da_sala(Planta.CENTRO))
	d.estado.vitorias = 1
	certo.append(not se_ve.call())
	var c := Vector3i(d.meio_da_sala(Planta.CENTRO).floor())
	while not Jogo.mundo.solido(c):
		c.y += 1
	var era := Jogo.mundo.bloco(c)
	Jogo.mundo.definir_bloco(c, Mundo.Bloco.AR)
	certo.append(se_ve.call())
	d._furo = 0   # como quem abre a partida com o buraco já feito
	certo.append(se_ve.call())
	Jogo.mundo.definir_bloco(c, era)
	certo.append(not se_ve.call())
	d.estado.vitorias = 0
	return _deu(certo)

# Da porta até o meio do tronco não tem bloco nenhum, nem baú de ruína dentro dele.
func _entrada_livre(d: Masmorra) -> bool:
	var porta := d.porta_de_fora()
	var eixo := d.no_mundo(d.planta.pe)
	var falta := Vector3(eixo - porta) * Vector3(1, 0, 1)
	for k in range(-4, int(falta.length()) - 3):
		for y in 3:
			var c := Vector3i((Vector3(porta) + Vector3(0.5, 0.5 + y, 0.5) + falta.normalized() * k).floor())
			if y > 0 and Jogo.mundo.barra(c) or y == 0 and k > 0 and Jogo.mundo.barra(c):
				print("tapado em ", c, " por ", Jogo.mundo.bloco(c), " ", Jogo.mundo.ocupados.get(c))
				return false
	return (Jogo.arquipelago.prontas["grande"] as Ilha).baus.all(func(b: Dictionary) -> bool: return Fauna._distancia(Vector3(b["pos"]), Vector3(eixo)) > 9.0)
