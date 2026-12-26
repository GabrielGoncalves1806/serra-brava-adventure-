extends RefCounted
# As ilhas do outro lado do mar (L58): cada semente tem as dela, longe umas das outras, dá pra chegar de barco e subir até o topo, e nada se perde no save.

const SEMENTES := [777, 12345, 31, 92848, 4]

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _quadrado(i: Dictionary) -> Rect2i:
	return Rect2i(i["origem"], Vector2i.ONE * int(i["lado"]))

func test_cada_ilha_no_seu_canto() -> bool:
	var certo := []
	var mundo := Rect2i(Mundo.DE, Mundo.DE, Mundo.ATE - Mundo.DE, Mundo.ATE - Mundo.DE)
	for semente in range(1, 60):
		var lista := Ilhas.lista(semente).duplicate(true)
		var todas: Array = [Ilhas.CASA] + lista
		for k in todas.size():
			var q := _quadrado(todas[k])
			certo.append(mundo.encloses(q) and q.position % Mundo.CHUNK == Vector2i.ZERO and q.size % Mundo.CHUNK == Vector2i.ZERO)
			for n in k:
				certo.append(not q.intersects(_quadrado(todas[n])))
				# mar de verdade entre as praias: a nado não se passa
				certo.append(Vector2(todas[k]["centro"]).distance_to(Vector2(todas[n]["centro"])) - todas[k]["raio"] - todas[n]["raio"] > 70.0)
		Ilhas.lista(semente + 1000)
		certo.append(Ilhas.lista(semente) == lista)
	return _certo(certo)

func test_mesma_semente_mesma_ilha() -> bool:
	var certo := []
	for info in Ilhas.lista(777).duplicate():
		if info["id"] == "grande":  # a dela está em test_a_terra_grande
			continue
		var a := Ilha.new(info, 777).levantar()
		var b := Ilha.new(info, 777).levantar()
		certo.append(a.trecho.blocos == b.trecho.blocos and hash(str(a.objetos)) == hash(str(b.objetos)) and a.baus == b.baus)
		certo.append(Ilha.new(info, 778).levantar().trecho.blocos != a.trecho.blocos)
	return _certo(certo)

func _mundo_de(semente: int) -> Mundo:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(semente), Gerador.rio(semente), Terreno.da(semente).bioma, Terreno.da(semente).topo)
	var ilhas := Ilhas.lista(semente).map(func(i: Dictionary) -> Ilha: return Ilha.new(i, semente))
	var tarefas := ilhas.map(func(i: Ilha) -> int: return WorkerThreadPool.add_task(i.levantar))
	for k in tarefas.size():
		WorkerThreadPool.wait_for_task_completion(tarefas[k])
		m.por_terra(ilhas[k].trecho)
	return m

# Em linha reta, da última terra de casa até a primeira da ilha, o barco passa.
func test_da_pra_chegar_de_barco_e_a_beirada_e_mar_fundo() -> bool:
	var certo := []
	for semente: int in SEMENTES.slice(0, 3):
		var m := _mundo_de(semente)
		for info in Ilhas.lista(semente):
			var de := Vector2(Ilhas.CASA["centro"])
			var rumo := (Vector2(info["centro"]) - de).normalized()
			var saiu := 0.0
			var chegou := de.distance_to(Vector2(info["centro"]))
			var total := int(chegou)
			for k in total:
				var p := de + rumo * k
				if m.altura(floori(p.x), floori(p.y)) > Mundo.NIVEL_AGUA:
					if k < 135:
						saiu = k
					else:
						chegou = minf(chegou, k)
			var livre := true
			var fundo := 0
			for k in range(int(saiu) + 4, int(chegou) - 3):
				var p := de + rumo * k
				livre = livre and Barco.cabe(m, p)
				fundo += 1 if m.mar_aberto(Vector3(p.x, 32, p.y)) else 0
			certo.append(livre and fundo > 55)
			# na beirada do quadrado dela o fundo já é o do mar aberto: sem degrau na emenda
			var q := _quadrado(info)
			for k in range(0, q.size.x, 7):
				for c: Vector2i in [q.position + Vector2i(k, 0), q.position + Vector2i(0, k), q.end - Vector2i(k + 1, 1), q.end - Vector2i(1, k + 1)]:
					certo.append(m.altura(c.x, c.y) == Mundo.NIVEL_AGUA - Ilhas.FUNDO + 1 and m.bioma(Vector3(c.x, 0, c.y)) == Terreno.Bioma.MAR)
		m.free()
	return _certo(certo)

# A pé, de um degrau por vez, da praia até o baú lá em cima.
func test_da_pra_subir_a_farol() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "farol")[0]
		var ilha := Ilha.new(info, semente).levantar()
		var t := ilha.trecho
		var em := func(x: int, y: int, z: int) -> int: return t.blocos[x + z * t.lado.x + y * t.area()]
		var alto := Vector3i(ilha.mirante.floor())
		var meta := Vector3i(alto.x - t.origem.x, alto.y, alto.z - t.origem.y)
		var visto := {meta: true}
		var fila := [meta]
		var na_praia := false
		var baixou := 99
		while not fila.is_empty() and not na_praia:
			var c: Vector3i = fila.pop_back()
			baixou = mini(baixou, c.y)
			na_praia = c.y <= Mundo.NIVEL_AGUA + 2
			for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
				for sobe in [0, -1]:  # descendo, um bloco por vez
					var n: Vector3i = c + d + Vector3i(0, sobe, 0)
					if not visto.has(n) and em.call(n.x, n.y, n.z) == Mundo.Bloco.AR and em.call(n.x, n.y + 1, n.z) == Mundo.Bloco.AR and em.call(n.x, n.y - 1, n.z) not in [Mundo.Bloco.AR, Mundo.Bloco.AGUA]:
						visto[n] = true
						fila.append(n)
		certo.append(na_praia and alto.y > 55 and ilha.baus.size() == 1)
		if not na_praia:
			print("   semente ", semente, " só desceu até ", baixou)
	return _certo(certo)

func test_quem_mora_em_cada_uma() -> bool:
	Jogo.semente = 777
	var farol: Dictionary = Ilhas.lista(777).filter(func(i: Dictionary) -> bool: return i["id"] == "farol")[0]
	var la := Vector3(farol["centro"].x, 40, farol["centro"].y)
	var casa := Vector3(128, 40, 128)
	var certo := [Ilhas.em(casa)["id"] == "casa", Ilhas.em(la)["id"] == "farol", Ilhas.em(Vector3(128, 32, -300)).is_empty() or Ilhas.em(Vector3(-300, 32, 128)).is_empty()]
	certo.append_array([Ilhas.mora("lobo", casa) > 0, Ilhas.mora("ogro", casa) == 1, Ilhas.mora("lobo", la) == 0, Ilhas.mora("ogro", la) == 0, Ilhas.mora("dragao", casa) == 0])
	certo.append(Ilhas.bichos(la, Terreno.Bioma.MATA).size() > 0 and Ilhas.bichos(casa, Terreno.Bioma.MATA).is_empty())
	for i in Ilhas.lista(777):  # quem está no barco, na beira dela, também chama só os de lá
		certo.append(Ilhas.bichos(Vector3(i["centro"].x, 33, i["centro"].y), Terreno.Bioma.MAR) == Ilhas.bichos(Vector3(i["centro"].x, 33, i["centro"].y), Terreno.Bioma.CAMPO))
	Jogo.semente = 0
	return _certo(certo)

func _abrir() -> Principal:
	Jogo.semente = 777
	Jogo.tempo = 0.0
	Salvar.caminho = "user://ilhas_%d.json" % OS.get_process_id()
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.mapa]:
		no.set_process(false)
		no.set_physics_process(false)
	return p

func _fechar(p: Principal, apaga := true) -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if not apaga:
		return
	for fim: String in [".json", ".tmp"]:
		var a := Salvar.caminho.get_basename() + fim
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()

# Barco parado lá, bloco posto, árvore derrubada, baú mexido: sai, salva, abre num jogo novo, e está tudo igual.
func test_o_que_fica_numa_ilha_vai_e_volta() -> bool:
	var p := _abrir()
	var j := p.jogador
	var certo := [Jogo.arquipelago.prontas.is_empty(), Jogo.barcos.lista.is_empty()]
	var info: Dictionary = Ilhas.lista(777)[0]
	Jogo.arquipelago.garantir(info["id"])
	var ilha: Ilha = Jogo.arquipelago.prontas[info["id"]]
	certo.append(Jogo.construcao.em(ilha.baus[0]["pos"]) == null)  # ninguém pisou lá: a partida ainda não tem nada fora de casa
	var c: Vector2i = info["centro"]
	j.corpo.position = Vector3(c.x + 20.5, Jogo.mundo.altura(c.x + 20, c.y), c.y + 0.5)
	Jogo.arquipelago._physics_process(1.0)
	var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(ilha.baus[0]["pos"]))
	certo.append(bau != null and bau.conteudo().get(&"lingote_ferro", 0) == 6)
	bau.tirar(&"lingote_ferro", 6)
	p.objetos._montar_ate(60.0)
	var arvore: ObjetoMundo = p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.tipo == "arvore_mata")[0]
	var caiu := arvore.celula
	for k in 40:
		if p.objetos.em(caiu) != null:
			p.objetos.em(caiu).golpear(&"machado4", j)
	var bloco := Vector3i(c.x + 25, Jogo.mundo.altura(c.x + 25, c.y), c.y)
	Jogo.mundo.definir_bloco(bloco, Mundo.Bloco.TIJOLO)
	var praia: Vector2 = Vector2(c) + Vector2.RIGHT * (info["raio"] + 8.0)
	Jogo.barcos.por(praia, 1.0)
	certo.append_array([p.objetos.em(caiu) == null, Salvar.salvar() == OK])
	_fechar(p, false)
	var de_novo := _abrir()
	certo.append_array([Jogo.arquipelago.prontas.has(info["id"]), Jogo.mundo.bloco(bloco) == Mundo.Bloco.TIJOLO, de_novo.objetos.copa_em(caiu) == ""])
	certo.append(Jogo.barcos.lista.size() == 1 and Vector2(Jogo.barcos.lista[0].position.x, Jogo.barcos.lista[0].position.z).distance_to(praia) < 0.01)
	bau = Jogo.fabrica.peca(Jogo.construcao.em(ilha.baus[0]["pos"]))
	certo.append(bau != null and bau.conteudo().get(&"lingote_ferro", 0) == 0 and bau.conteudo().get(&"bronze", 0) == 4)
	certo.append(de_novo.jogador.corpo.position.distance_to(Vector3(c.x + 20.5, 0, c.y + 0.5) * Vector3(1, 0, 1) + Vector3.UP * de_novo.jogador.corpo.position.y) < 0.01)
	var antes := JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string(Salvar.caminho))["sistemas"]["construcoes"])
	Salvar.salvar()
	certo.append(JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string(Salvar.caminho))["sistemas"]["construcoes"]) == antes)
	_fechar(de_novo)
	return _certo(certo)

# Quem fica em casa não levanta ilha nenhuma, e a partida continua abrindo no jogo de antes.
func test_quem_fica_em_casa_nao_paga_nada() -> bool:
	var p := _abrir()
	p.visao.ver_ate(68.0)
	for k in 4:
		Jogo.arquipelago._physics_process(1.0)
	var certo := [Jogo.arquipelago.prontas.is_empty(), Salvar.salvar() == OK]
	certo.append(int(JSON.parse_string(FileAccess.get_file_as_string(Salvar.caminho))["versao"]) == Salvar.VERSAO)
	var info: Dictionary = Ilhas.lista(777)[0]
	var rumo := (Vector2(info["centro"]) - Vector2(128, 128)).normalized()
	var praia := Vector2(128, 128) + rumo * 112.0
	p.jogador.corpo.position = Vector3(praia.x, 34, praia.y)
	Jogo.arquipelago._physics_process(1.0)
	certo.append(Jogo.arquipelago.prontas.is_empty())  # na praia ainda não: só quem entra no barco
	p.jogador.embarcar(Jogo.barcos.por(praia + rumo * 8.0, 0.0))
	Jogo.arquipelago._physics_process(1.0)
	certo.append(Jogo.arquipelago.prontas.has(info["id"]) and not Salvar._saiu_de_casa({"construcoes": Jogo.construcao.salvar()}))
	_fechar(p)
	return _certo(certo)

# Quem só viu a ilha de longe já tem a forma dela no mapa, e quando ela chega de verdade o mapa se acerta.
func test_o_mapa_mostra_a_ilha_vista_de_longe() -> bool:
	var p := _abrir()
	var certo := []
	var info: Dictionary = Ilhas.lista(777)[0]
	var c: Vector2i = info["centro"]
	Jogo.mapa.revelar(Vector2(c), 12.0)
	Jogo.mapa.terminar()
	var antes := Jogo.mapa.folhas.cor_em(c.x, c.y)
	certo.append_array([not Jogo.arquipelago.prontas.has(info["id"]), antes.a == 1.0 and antes.b < antes.r + 0.12])
	Jogo.arquipelago.garantir(info["id"])
	certo.append(Jogo.mapa.faltam() > 0 and Jogo.arquipelago.rascunho(c.x, c.y) == 0)
	Jogo.mapa.terminar()
	certo.append(Jogo.mapa.folhas.cor_em(c.x, c.y) != antes)
	_fechar(p)
	return _certo(certo)

# Abrir de novo a partida com alguém no barco não deixa ele preso num barco que já sumiu.
func test_abrir_a_partida_dentro_do_barco() -> bool:
	var p := _abrir()
	var j := p.jogador
	Salvar.salvar()
	j.embarcar(Jogo.barcos.por(Vector2(300.5, 128.5), 0.0))
	var certo := [Salvar.carregar(), j.barco == null, j.boneco.barco == null, Jogo.barcos.lista.is_empty()]
	_fechar(p)
	return _certo(certo)
