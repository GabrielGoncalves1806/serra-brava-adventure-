extends RefCounted
# A Terra Grande (L59): bem maior que a de casa, com rios, cavernas ligadas, minério e bando pelas mesmas regras, lugar guardado pras ruínas grandes, e tudo volta do save.

const SEMENTES := [777, 12345, 92848]
static var _prontas: Dictionary = {}

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _da(semente: int) -> Ilha:
	if not _prontas.has(semente):
		var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
		_prontas[semente] = Ilha.new(info, semente).levantar()
	return _prontas[semente]

# Três de uma vez, cada uma numa linha: é assim que o jogo faz.
func _levantar_todas() -> void:
	var falta := SEMENTES.filter(func(s: int) -> bool: return not _prontas.has(s))
	var ilhas := falta.map(func(s: int) -> Ilha: return Ilha.new(Ilhas.lista(s).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0], s))
	var tarefas := ilhas.map(func(i: Ilha) -> int: return WorkerThreadPool.add_task(i.levantar))
	for k in tarefas.size():
		WorkerThreadPool.wait_for_task_completion(tarefas[k])
		_prontas[falta[k]] = ilhas[k]

func test_e_grande_e_tem_de_tudo() -> bool:
	_levantar_todas()
	var certo := []
	for semente: int in SEMENTES:
		var t := _da(semente).trecho
		var conta := {}
		var alto := 0
		for i in t.area():
			conta[t.bioma[i]] = conta.get(t.bioma[i], 0) + 1
			alto = maxi(alto, t.topo[i])
		var terra: int = t.area() - conta[Terreno.Bioma.MAR]
		var de_casa := Terreno.da(semente).bioma
		var terra_de_casa := de_casa.size() - de_casa.count(Terreno.Bioma.MAR)
		certo.append_array([terra > terra_de_casa * 2.8, alto >= 54, alto <= 60])
		for b: int in [Terreno.Bioma.CAMPO, Terreno.Bioma.MATA, Terreno.Bioma.SERRA, Terreno.Bioma.PANTANO]:
			certo.append(conta.get(b, 0) > terra * 0.05)
		var no_mar := [0, 0]  # os dois rios chegam na praia, um de cada lado da serra
		for c: Vector2i in _da(semente).rio:
			var d := Vector2(c - (_da(semente).info["centro"] as Vector2i)).rotated(-_da(semente).info["giro"])
			if d.length() > 150.0 and t.topo[t.coluna(c.x, c.y)] == 0:
				no_mar[0 if d.y > 0 else 1] += 1
		certo.append(no_mar.min() > 60)
		if certo.has(false):
			print("   ", semente, " ", conta, " alto ", alto, " de casa ", terra_de_casa, " rio ", _da(semente).rio.size())
	return _certo(certo)

func test_na_linha_principal_ou_fora_da_o_mesmo() -> bool:
	_levantar_todas()
	var info: Dictionary = Ilhas.lista(777).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
	var aqui := Ilha.new(info, 777).levantar()
	return _certo([aqui.trecho.blocos == _da(777).trecho.blocos, hash(str(aqui.objetos)) == hash(str(_da(777).objetos)), str(aqui.baus) == str(_da(777).baus)])

func test_caverna_minerio_e_bau_pelas_mesmas_regras() -> bool:
	_levantar_todas()
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _da(semente)
		var t := ilha.trecho
		certo.append(ilha.janelas.size() == 2 and ilha.janelas.all(func(j: Dictionary) -> bool: return (j["cavernas"] as Cavernas).inteira()))
		# nada boiando nem enterrado: cada coisa em chão firme, com ar no lugar dela
		var ruins := 0
		var tipos := {}
		for o: Dictionary in ilha.objetos.values():
			var p: Vector3i = o["pos"]
			tipos[o["tipo"]] = tipos.get(o["tipo"], 0) + 1
			if t.blocos[t.indice(p)] != Mundo.Bloco.AR or t.blocos[t.indice(p + Vector3i.DOWN)] in [Mundo.Bloco.AR, Mundo.Bloco.AGUA]:
				ruins += 1
		certo.append(ruins < ilha.objetos.size() * 0.004)
		certo.append_array([tipos.keys().all(func(k: String) -> bool: return not k.ends_with("_pobre") and not k.begins_with("pagina_")), tipos.get("veio_ferro_rico", 0) + tipos.get("veio_ferro", 0) > 8])
		var metais := {}
		for id: int in [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.CARVAO]:
			metais[id] = t.blocos.count(id)
		certo.append(metais.values().all(func(n: int) -> bool: return n > 50))
		certo.append(ilha.baus.size() >= 4)
		if certo.has(false):
			print("   ", semente, " ruins ", ruins, " de ", ilha.objetos.size(), " metais ", metais, " baús ", ilha.baus.size())
	return _certo(certo)

# O lugar das ruínas grandes: chão plano, longe de água, e rocha inteira embaixo até o fundo.
func test_lugar_guardado_pra_ruina_grande() -> bool:
	_levantar_todas()
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _da(semente)
		certo.append(ilha.terreiros.size() == 2)
		for lugar in ilha.terreiros:
			var c: Vector3i = lugar["pos"]
			var plano := true
			var macico := true
			for x in range(-16, 17):
				for z in range(-16, 17):
					var r := Vector2(x, z).length()
					var p := Vector3i(c.x + x, c.y - 1, c.z + z)
					if r <= lugar["raio"] - 0.5:
						plano = plano and ilha.trecho.topo[ilha.trecho.coluna(p.x, p.z)] == c.y - 1
					if r <= lugar["rocha"] - 1.0:
						for y in range(2, mini(c.y - 5, ilha.trecho.topo[ilha.trecho.coluna(p.x, p.z)] - 4)):
							macico = macico and ilha.trecho.blocos[ilha.trecho.indice(Vector3i(p.x, y, p.z))] != Mundo.Bloco.AR
			certo.append(plano and macico)
	return _certo(certo)

func _abrir() -> Principal:
	Jogo.semente = 777
	Jogo.tempo = 0.0
	Salvar.caminho = "user://grande_%d.json" % OS.get_process_id()
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.mapa]:
		no.set_process(false)
		no.set_physics_process(false)
	return p

# Goblin mora nas cavernas de lá, e o bando que caiu continua caído depois de salvar e abrir num jogo novo.
func test_os_bandos_de_la_vao_no_save() -> bool:
	var p := _abrir()
	var de_casa := Jogo.tocas.lista.size()
	Jogo.arquipelago.garantir("grande")
	var de_la := Jogo.tocas.lista.slice(de_casa)
	var certo := [de_la.size() >= 6, de_la.all(func(t: Tocas.Toca) -> bool: return not Mundo.em_casa(floori(t.lugar.x), floori(t.lugar.z)))]
	de_la[0].vivos = 0
	de_la[0].volta_em = 700.0
	var lugar: Vector3 = de_la[0].lugar
	certo.append(Salvar.salvar() == OK)
	p.free()
	p = _abrir()
	certo.append(Jogo.arquipelago.prontas.has("grande") and not Jogo.arquipelago.prontas.has("farol"))
	var essa: Array = Jogo.tocas.lista.filter(func(t: Tocas.Toca) -> bool: return t.lugar.is_equal_approx(lugar))
	certo.append(essa.size() == 1 and essa[0].vivos == 0 and essa[0].volta_em == 700.0)
	p.free()
	for fim: String in [".json", ".tmp"]:
		var a := Salvar.caminho.get_basename() + fim
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return _certo(certo)
