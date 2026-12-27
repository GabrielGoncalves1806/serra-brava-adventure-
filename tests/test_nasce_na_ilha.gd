extends RefCounted
# Dungeon que nasce sozinha em outra ilha (tarefa W33): vem com a ilha, já de pé, uma vez só; na partida antiga em que alguém mora lá, nasce ao abrir, sem encostar em nada dele.

const SEMENTE := 777
const DE_VERDADE := ["arvore_oca", "gelada"]
const NASCE := {"ilha": "grande", "alvo": "terreiro da mata", "raio": 80, "bioma": "mata", "degraus": [0, 30], "basta": -40}

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# A toca de prova, fingindo que é do jogo.
func _fingir(nasce := NASCE, ids := ["toca"]) -> void:
	for id: String in DE_VERDADE:   # as de verdade ficam de fora: aqui se conta a de prova
		Dados.masmorras_arr[id]["fora_do_jogo"] = true
	for id: String in ids:
		if id != "toca":
			Dados.masmorras_arr[id] = Dados.masmorras_arr["toca"].duplicate(true)
		Dados.masmorras_arr[id].erase("fora_do_jogo")
		Dados.masmorras_arr[id]["nasce"] = nasce

func _parar() -> void:
	for id: String in DE_VERDADE:
		Dados.masmorras_arr[id].erase("fora_do_jogo")
	Dados.masmorras_arr["toca"]["fora_do_jogo"] = true
	Dados.masmorras_arr["toca"].erase("nasce")
	Dados.masmorras_arr.erase("outra toca")
	Berco.ligado = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	Jogo.semente = 0
	Jogo.tempo = 0.0

# A mina de casa não nasce aqui: já foi tentada.
func _abrir() -> Principal:
	Jogo.semente = SEMENTE
	Jogo.tempo = 60.0
	Berco.ligado = false
	var p := Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.masmorras.tentou["mina"] = Berco.TENTA
	return p

func _blocos(d: Masmorra) -> int:
	var tudo := []
	for y in range(int(d.caixa.position.y), int(d.caixa.end.y)):
		for z in range(int(d.caixa.position.z), int(d.caixa.end.z)):
			tudo.append(hash(Jogo.mundo.linha(int(d.caixa.position.x), y, z, int(d.caixa.size.x))))
	return hash(tudo)

func _da_pra_entrar(d: Masmorra) -> bool:
	d.estado.vitorias = 1
	var chao := Trilha.chao(Jogo.mundo, d.porta_de_fora(), 60, 9000)
	d.estado.vitorias = 0
	return chao.has(d.no_mundo(d.planta.acorda()))

func test_vem_com_a_ilha_e_volta_do_save() -> bool:
	_fingir()
	var p := _abrir()
	var certo := [Jogo.masmorras.lista.is_empty()]
	Berco.ligado = true
	Jogo.arquipelago.garantir("grande")
	var ilha: Ilha = Jogo.arquipelago.prontas["grande"]
	var terreiro := Vector3(ilha.terreiros[0]["pos"])
	certo.append(Jogo.masmorras.lista.size() == 1)
	if certo.has(false):
		p.free()
		_parar()
		return _deu(certo)
	var d := Jogo.masmorras.lista[0]
	certo.append_array([d.planta.id == "toca", d.vivas != null, not d.pecas.is_empty(), Fauna._distancia(Vector3(d.porta_de_fora()), terreiro) < 90.0, Jogo.mundo.bioma(Vector3(d.porta_de_fora())) == Terreno.Bioma.MATA])
	# a pedra já está lá, e é da ilha: nada nas diferenças
	certo.append_array([Jogo.mundo.bloco(d.no_mundo(Vector3i(6, -1, 6))) == Mundo.Bloco.RUINA, Jogo.mundo.bloco(d.no_mundo(Vector3i(6, 0, 6))) == Mundo.Bloco.AR, Jogo.mundo.diferencas.is_empty()])
	# é a mesma pedra que a linha principal poria
	var obra := Masmorra.obra(d.planta, {"canto": d.canto, "giro": d.giro, "desce": d.desce}, Jogo.mundo)
	certo.append(obra["blocos"].keys().all(func(c: Vector3i) -> bool: return Jogo.mundo.bloco(c) == obra["blocos"][c]) and str(obra["pecas"]) == str(d.pecas))
	# a boca é a céu aberto, e nada do mapa nasce no ar em cima dela
	var degrau := d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, d.desce - 1, d.desce - 2))
	certo.append_array([Jogo.mundo.aberta(degrau), Jogo.mundo.topo_da_luz(degrau.x, degrau.z) == degrau.y - 1, _da_pra_entrar(d)])
	Berco.nascer()
	certo.append(Jogo.masmorras.lista.size() == 1)
	d.estado.vistas[2] = true
	var era := _blocos(d)
	var canto := d.canto
	certo.append(Salvar.salvar() == OK)
	p.free()
	# abriu de novo, longe de lá: ela espera a ilha, e quando a ilha vem, vem com ela no mesmo lugar
	p = _abrir()
	Berco.ligado = true
	certo.append_array([Jogo.masmorras.lista.size() == 1, not Jogo.arquipelago.prontas.has("grande")])
	d = Jogo.masmorras.lista[0]
	certo.append_array([d.canto == canto, d.vivas == null])
	Jogo.arquipelago.garantir("grande")
	certo.append_array([Jogo.masmorras.lista.size() == 1, d.vivas != null, _blocos(d) == era, d.estado.vistas.has(2), _da_pra_entrar(d), Jogo.mundo.diferencas.is_empty()])
	p.free()
	_parar()
	return _deu(certo)

# Quem já mora na Terra Grande: ela nasce ao abrir, e a casa em cima do terreiro fica como estava.
func test_na_partida_antiga_de_quem_mora_la() -> bool:
	var p := _abrir()
	Jogo.arquipelago.garantir("grande")
	var meio: Vector3i = Jogo.arquipelago.prontas["grande"].terreiros[0]["pos"]
	var dele := {}
	for x in range(-3, 4):
		for z in range(-3, 4):
			for y in [0, 4]:
				dele[meio + Vector3i(x, y, z)] = Mundo.Bloco.TABUA
	for y in range(1, 9):  # e um poço que ele cavou
		dele[meio + Vector3i(6, -y, 0)] = Mundo.Bloco.AR
	for c: Vector3i in dele:
		Jogo.mundo.definir_bloco(c, dele[c])
	var mudou: Dictionary = Jogo.mundo.diferencas.duplicate()
	var certo := [Salvar.salvar() == OK, Jogo.masmorras.lista.is_empty()]
	p.free()
	_fingir()
	p = _abrir()
	certo.append(Jogo.arquipelago.prontas.has("grande"))
	Berco.ligado = true
	Berco.nascer()
	certo.append(Jogo.masmorras.lista.size() == 1)
	if Jogo.masmorras.lista.size() == 1:
		var d := Jogo.masmorras.lista[0]
		certo.append_array([d.planta.id == "toca", d.vivas != null, Jogo.mundo.diferencas == mudou, _da_pra_entrar(d)])
		for c: Vector3i in dele:
			certo.append(Jogo.mundo.bloco(c) == dele[c] and not d.dela(c))
	p.free()
	_parar()
	return _deu(certo)

# Duas na mesma ilha não se encostam, e a que não cabe desiste depois de tentar em duas partidas, sem travar nada.
func test_duas_na_mesma_ilha_e_a_que_nao_cabe() -> bool:
	var larga := NASCE.duplicate()
	larga["raio"] = 110
	_fingir(larga, ["toca", "outra toca"])
	var info: Dictionary = Ilhas.lista(SEMENTE).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
	var ilha := Ilha.new(info, SEMENTE)
	var novas: Array = ["toca", "outra toca"]
	var tarefa := WorkerThreadPool.add_task(func() -> void:  # como no jogo: fora da linha principal
		ilha.levantar()
		Berco.construir(ilha, {"semente": SEMENTE, "de_pe": [], "novas": novas, "de_alguem": [] as Array[Vector3i]}))
	WorkerThreadPool.wait_for_task_completion(tarefa)
	var certo := [ilha.dungeons.size() == 2, ilha.sem_lugar.is_empty()]
	if ilha.dungeons.size() == 2:
		var caixas := ilha.dungeons.map(func(d: Dictionary) -> AABB: return Masmorra.caixa_de(d["planta"], d["lugar"]))
		certo.append(not caixas[0].intersects(caixas[1]))
	_parar()
	var apertada := NASCE.duplicate()
	apertada["raio"] = 12
	_fingir(apertada)
	for vez in 3:
		var p := _abrir()
		Berco.ligado = true
		certo.append(Berco.pedido(info).get("novas", []).is_empty() == (vez >= Berco.TENTA))
		Jogo.arquipelago.garantir("grande")
		certo.append_array([Jogo.masmorras.lista.is_empty(), Jogo.masmorras.tentou.get("toca", 0) == mini(vez + 1, Berco.TENTA), Salvar.salvar() == OK])
		p.free()
	_parar()
	return _deu(certo)

# O lugar se acha antes de alguém ir lá: vai pro save, espera a ilha, e quando ela chega já é a mesma, sem procurar de novo. Quem sai de barco no meio da conta fica com a ilha que ela estava fazendo.
func test_reconhece_antes_de_alguem_ir() -> bool:
	_fingir()
	var p := _abrir()
	Berco.ligado = true
	var a := Jogo.arquipelago
	a._paralelo = true
	for passo in int(Arquipelago.RECONHECE_EM / Arquipelago.OLHA_A_CADA) + 1:
		a._reconhecer()
	var certo := [a._reconhecendo.has("grande"), a._fazendo.is_empty()]
	while a._reconhecendo.has("grande"):
		OS.delay_msec(20)
		a._reconhecer()
	certo.append_array([Jogo.masmorras.lista.size() == 1, not a.prontas.has("grande")])
	var d := Jogo.masmorras.lista[0]
	certo.append_array([d.vivas == null, Jogo.masmorras.salvar()["lista"].size() == 1, Berco.pra_que_lado("toca") != ""])
	a._reconhecer()
	certo.append(a._reconhecendo.is_empty())  # já não falta nenhuma
	a.garantir("grande")
	certo.append_array([Jogo.masmorras.lista.size() == 1, d.vivas != null, _da_pra_entrar(d)])
	p.free()
	# a que não cabe é tentada uma vez por partida aberta, e não sem parar
	var apertada := NASCE.duplicate()
	apertada["raio"] = 12
	_fingir(apertada)
	p = _abrir()
	Berco.ligado = true
	a = Jogo.arquipelago
	a._paralelo = true
	a._aberta_ha = Arquipelago.RECONHECE_EM
	a._reconhecer()
	while a._reconhecendo.has("grande"):
		OS.delay_msec(20)
		a._reconhecer()
	a._reconhecer()
	certo.append_array([a._reconhecendo.is_empty(), Jogo.masmorras.tentou.get("toca", 0) == 1])
	p.free()
	_fingir()
	# no meio da conta alguém chega: é a mesma tarefa
	p = _abrir()
	Berco.ligado = true
	a = Jogo.arquipelago
	a._paralelo = true
	a._aberta_ha = Arquipelago.RECONHECE_EM
	a._reconhecer()
	var ilha: Ilha = a._reconhecendo["grande"]["ilha"]
	a.garantir("grande")
	certo.append_array([a.prontas["grande"] == ilha, a._reconhecendo.is_empty(), Jogo.masmorras.lista.size() == 1, Jogo.masmorras.lista[0].vivas != null])
	p.free()
	_parar()
	return _deu(certo)

# A conta do lugar: fora do bioma, longe do alvo e escada comprida demais valem menos. E a ilha responde ao Lote como o Mundo responderia, também na beirada.
func test_a_nota_e_a_terra() -> bool:
	var info: Dictionary = Ilhas.lista(SEMENTE).filter(func(i: Dictionary) -> bool: return i["id"] == "farol")[0]
	var ilha := Ilha.new(info, SEMENTE).levantar()
	var t := ilha.trecho
	var mata := Vector3i.ZERO
	var campo := Vector3i.ZERO
	for i in t.area():
		var c := Vector3i(t.origem.x + i % t.lado.x, 40, t.origem.y + i / t.lado.x)
		if t.bioma[i] == Terreno.Bioma.MATA:
			mata = c
		elif t.bioma[i] == Terreno.Bioma.CAMPO:
			campo = c
	var vale := func(porta: Vector3i, degraus: int, de: Vector3i) -> float:
		return Berco.nota_na_ilha(NASCE, Vector2(de.x, de.z), [] as Array[Vector2], t).call({"porta": porta, "desce": degraus})
	var certo := [vale.call(mata, 20, mata) == 0.0, vale.call(campo, 20, campo) == -Berco.FORA_DO_BIOMA, vale.call(mata, 40, mata) == -20.0, vale.call(mata, 20, mata + Vector3i(7, 0, 0)) == -7.0]
	var m := Mundo.new()
	m.por_terra(t)
	var terra := TerraDeIlha.new(ilha)
	for z in range(t.origem.y, t.origem.y + t.lado.y, 5):
		for y in range(28, 60, 3):
			certo.append(terra.linha(t.origem.x, y, z, t.lado.x) == m.linha(t.origem.x, y, z, t.lado.x))
	var beira := terra.linha(t.origem.x - 5, 20, t.origem.y + 40, 12)
	certo.append_array([beira.size() == 12, beira.slice(0, 5) == PackedByteArray([0, 0, 0, 0, 0]), beira.slice(5) == t.blocos.slice(t.indice(Vector3i(t.origem.x, 20, t.origem.y + 40)), t.indice(Vector3i(t.origem.x, 20, t.origem.y + 40)) + 7)])
	certo.append_array([terra.linha(t.origem.x + t.lado.x - 3, 20, t.origem.y + 40, 8).slice(3) == PackedByteArray([0, 0, 0, 0, 0]), terra.nasceu(t.origem.x - 1, t.origem.y) == 0])
	for i: int in ilha.objetos.keys().slice(0, 200):  # árvore barra a escada, flor não
		var o: Dictionary = ilha.objetos[i]
		certo.append(terra.barra_mesmo_longe(o["pos"]) == ObjetoMundo.TIPOS[o["tipo"]].has("altura"))
	m.free()
	return _deu([not certo.has(false)], "%d de %d" % [certo.count(false), certo.size()])

# As de prova nunca nascem no jogo.
func test_a_de_prova_nao_nasce() -> bool:
	Jogo.masmorras = Masmorras.new()
	Berco.ligado = true
	Dados.masmorras_arr["toca"]["nasce"] = NASCE
	var certo := [not Berco._de("grande").has("toca")]
	Dados.masmorras_arr["toca"].erase("fora_do_jogo")
	certo.append(Berco._de("grande").has("toca"))
	Jogo.masmorras.free()
	Jogo.masmorras = null
	_parar()
	for id: String in Dados.masmorras():
		var d := Dados.masmorra(id)
		certo.append(not (d.get("fora_do_jogo", false) and d.has("nasce")))
		if d.has("nasce"):
			certo.append_array([Ilhas.FORMAS.has(d["nasce"]["ilha"]), d["nasce"]["alvo"] in ["terreiro da mata", "terreiro do campo", "pico"], Terreno.Bioma.has(String(d["nasce"]["bioma"]).to_upper())])
	return _deu(certo)
