extends RefCounted
# A árvore oca no jogo (tarefa W40): nasce sozinha na mata da Terra Grande, uma vez só, com a quest que diz pra que lado, e a partida antiga também ganha a dela.

const SEMENTES := [777, 12345]   # na segunda, o melhor chão plano tem uma ruína em cima

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func test_os_dados_dela() -> bool:
	var d := Dados.masmorra("arvore_oca")
	var certo := [not d.get("fora_do_jogo", false), d["nasce"]["ilha"] == "grande", not Berco.QUAIS.has("arvore_oca"), Berco.dizer("pro {arvore_oca}, e {mina}") == "pro horizonte, e horizonte"]
	# as quests, na ordem, e cada item que elas citam existe
	var ids := Dados.objetivos().map(func(o: Dictionary) -> String: return o["id"])
	for id: String in ["arvore_oca", "arvore_porta", "arvore_rainha", "arvore_de_novo"]:
		certo.append(ids.has(id))
		var o: Dictionary = Dados.objetivos()[ids.find(id)]
		certo.append(o["ramo"] == "exploracao" and o["pede"].all(func(p: String) -> bool: return ids.has(p)))
		certo.append(o["recompensa"].keys().all(func(i: String) -> bool: return not Dados.item(StringName(i)).is_empty()))
		certo.append(ResourceLoader.exists("res://assets/icones/%s.png" % o["icone"]))
	return _deu(certo)

# A Terra Grande levanta com ela de pé, na mata, com a porta pra fora; e a quest aponta pra lá.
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
	Berco.ligado = false
	p.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return _deu(certo, "semente %d" % semente)

# Onde o chão em volta do tronco é um degrau mais alto que o piso dele, a terra sai do vão da porta (tarefa W41): três de largo, até onde se fica de pé lá fora.
func test_o_vao_da_porta_sem_terra() -> bool:
	var info: Dictionary = Ilhas.lista(1000).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
	var ilha := Ilha.new(info, 1000).levantar()
	Berco.construir(ilha, {"semente": 1000, "de_pe": [], "novas": ["arvore_oca"], "de_alguem": [] as Array[Vector3i]})
	var lugar: Dictionary = ilha.dungeons[0]["lugar"]
	var pra := Caracol.rumo(lugar["desce"])
	var piso: Vector3i = (lugar["canto"] as Vector3i) + (ilha.dungeons[0]["planta"] as Planta).pe + Vector3i(0, lugar["desce"], 0)
	var alto := 0
	var tapado := []
	for longe in range(5, Caracol.PORTA + 1):
		for n in range(-1, 2):
			var c := piso + Vector3i(pra.x * longe + absi(pra.y) * n, 0, pra.y * longe + absi(pra.x) * n)
			alto = maxi(alto, ilha.trecho.topo[ilha.trecho.coluna(c.x, c.z)] - piso.y)
			for y in range(1, 4):
				if ilha.trecho.blocos[ilha.trecho.indice(c + Vector3i.UP * y)] != Mundo.Bloco.AR:
					tapado.append(c + Vector3i.UP * y)
	return _deu([ilha.dungeons.size() == 1, alto == 1, tapado.is_empty()], "tapado %s" % [tapado])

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
