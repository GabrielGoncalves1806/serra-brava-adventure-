extends RefCounted
# O que se acha na ilha do cânion (Y3): a aldeia no paredão, os três baús, a turquesa e o azulejo, e as duas quests.

const SEMENTES := [777, 12345, 31, 92848, 4, 58]

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _ilha(semente: int) -> Ilha:
	return Ilha.new(Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "canion")[0], semente).levantar()

# Cinco baús, cada um no seu canto, em cima de chão firme e com ar em volta. No da aldeia se entra a pé, pela porta.
func test_os_cinco_baus() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var m := Mundo.new()
		m.por_terra(ilha.trecho)
		certo.append(ilha.baus.size() == 5)
		for b: Dictionary in ilha.baus:
			var p: Vector3i = b["pos"]
			var bom: bool = m.bloco(p) == Mundo.Bloco.AR and m.bloco(p + Vector3i.UP) == Mundo.Bloco.AR and m.solido(p + Vector3i.DOWN) and b["giro"] in [0, 1, 2, 3]
			bom = bom and b["tem"].keys().all(func(id: String) -> bool: return Dados.item(StringName(id)).has("n")) and b["tem"].has("turquesa")
			certo.append(bom)
			if not bom:
				print("   semente ", semente, " baú em ", p, " no bloco ", m.bloco(p), ", em cima ", m.bloco(p + Vector3i.UP), ", embaixo ", m.bloco(p + Vector3i.DOWN))
		var tapado := {}
		for o: Dictionary in ilha.objetos.values():
			for k in int(ObjetoMundo.TIPOS[o["tipo"]].get("altura", 0)):
				tapado[o["pos"] + Vector3i(0, k, 0)] = true
		var circulo: Vector3i = ilha.baus[1]["pos"]  # do outro lado da ponte: o círculo de barro não pode fechar o baú
		certo.append([Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK].any(func(d: Vector3i) -> bool: return not tapado.has(circulo + d) and not m.solido(circulo + d)))
		var leito := ilha.pra_local(AldeiaDoParedao.U, Canion.eixo(AldeiaDoParedao.U)) + ilha.origem
		var de := Vector3i(leito.x, m.altura(leito.x, leito.y), leito.y)
		var meta: Vector3i = ilha.baus[0]["pos"]
		var visto := {de: true}
		var fila: Array[Vector3i] = [de]
		while not fila.is_empty():
			var c: Vector3i = fila.pop_back()
			for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
				for sobe: int in [1, 0, -1]:
					var n := c + d + Vector3i(0, sobe, 0)
					if not visto.has(n) and n.distance_squared_to(de) < 1600 and not tapado.has(n) and not m.solido(n) and not m.solido(n + Vector3i.UP) and m.solido(n + Vector3i.DOWN):
						visto[n] = true
						fila.append(n)
		certo.append(visto.has(meta))
		if not visto.has(meta):
			print("   semente ", semente, ": não se chega no baú da aldeia ", meta, " saindo de ", de)
		m.free()
	return _certo(certo)

# A casa tem que parecer casa: parede, teto, porta aberta. E o nicho recebe a luz do dia.
func test_a_aldeia_esta_de_pe() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var barro := 0
		for p: Vector3i in ilha._blocos_a_mais:
			if ilha._blocos_a_mais[p] == Mundo.Bloco.AREIA and p.y > Ilha.NIVEL + AldeiaDoParedao.PISO:
				barro += 1
		var tipos := ilha.objetos.values().map(func(o: Dictionary) -> String: return o["tipo"])
		certo.append_array([barro > 120, tipos.count("pote") >= 4, tipos.count("fogueira_velha") == 1])
		var bau: Vector3i = ilha.baus[0]["pos"] - Vector3i(ilha.origem.x, 0, ilha.origem.y)
		certo.append(ilha.trecho.topo[bau.x + bau.z * ilha.lado] == Ilha.NIVEL + AldeiaDoParedao.PISO)
		if certo.slice(-4).has(false):
			print("   semente ", semente, ": barro ", barro, ", potes ", tipos.count("pote"), ", fogueira ", tipos.count("fogueira_velha"))
	return _certo(certo)

# A pedra azul: só lá, no pé dos paredões, o bastante pra uns 80 azulejos.
func test_a_turquesa_so_tem_la() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var veios := ilha.objetos.values().filter(func(o: Dictionary) -> bool: return o["tipo"] == "veio_turquesa")
		certo.append(veios.size() >= 9 and veios.size() <= Canion.TURQUESAS + 2)  # mais as duas da gruta do mar
		if not certo[-1]:
			print("   semente ", semente, ": ", veios.size(), " veios")
	certo.append(Gerador.NATUREZA.values().all(func(n: Array) -> bool: return not str(n).contains("turquesa")))
	certo.append_array([Regua.golpes("cobre", &"picareta1") == 0, Regua.golpes("cobre", &"picareta2") > 0, ObjetoMundo.TIPOS["veio_turquesa"]["dureza"] == "cobre"])
	var r: Dictionary = Dados.receitas().filter(func(x: Dictionary) -> bool: return x["id"] == "azulejo")[0]
	certo.append_array([r["custo"] == {"turquesa": 1.0, "areia": 2.0}, int(r["qtd"]) == 4, Acoes.SOLTOS[&"azulejo"] == Mundo.Bloco.AZULEJO, Formas.de_obra(Mundo.Bloco.AZULEJO), Formas.parte(Mundo.Bloco.AZULEJO) == "parede"])
	return _certo(certo)

func test_as_duas_quests() -> bool:
	var certo := []
	var canion := Caminhos.no("canion")
	var turquesa := Caminhos.no("turquesa")
	certo.append_array([canion["pede"] == ["farol"], turquesa["pede"] == ["canion"], Caminhos.do_ramo("ilhas").has(canion)])
	Ilhas.tirar(["canion"] as Array[String])  # partida em que a ilha não coube: a quest dela não pode ficar lá, sem ter como cumprir
	Caminhos.de_novo()
	certo.append_array([not Caminhos.do_ramo("ilhas").has(canion), not Caminhos.depois("farol").has(canion), not Caminhos.depois("canion").has(turquesa)])
	Ilhas.tirar([] as Array[String])
	Caminhos.de_novo()
	certo.append(Caminhos.do_ramo("ilhas").has(turquesa))
	certo.append(not Berco.dizer(canion["como"]).contains("{"))
	return _certo(certo)

# A gruta do mar: do barco se vê a boca, nela o barco entra, e lá dentro é escuro, com cristal pra clarear. A ramada fica no alto, em cima de quem chega no mirante.
func test_os_dois_segredos() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var m := Mundo.new()
		m.por_terra(ilha.trecho)
		var bau: Vector3i = ilha.baus[4]["pos"]
		var de := ilha.pra_local(SegredosDoCanion.GRUTA_U, Canion.eixo(SegredosDoCanion.GRUTA_U)) + ilha.origem
		var visto := {de: true}
		var fila: Array[Vector2i] = [de]
		var perto := 99.0
		while not fila.is_empty():
			var c: Vector2i = fila.pop_back()
			perto = minf(perto, Vector2(c).distance_to(Vector2(bau.x, bau.z)))
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not visto.has(c + d) and Vector2(c + d - de).length() < 30.0 and Barco.cabe(m, Vector2(c + d) + Vector2.ONE * 0.5):
					visto[c + d] = true
					fila.append(c + d)
		var cristais := ilha.objetos.values().filter(func(o: Dictionary) -> bool: return o["tipo"] == "cristal_luz" and Vector3(o["pos"]).distance_to(Vector3(bau)) < 12.0).size()
		certo.append_array([perto < 8.0, m.altura(bau.x, bau.z) - bau.y > Mundo.ESCURO, cristais >= 2])
		var alto := Vector3i(ilha.mirante.floor())
		certo.append_array([m.bloco(alto) == Mundo.Bloco.AR, m.bloco(alto + Vector3i(2, 0, 2)) == Formas.PILAR, m.bloco(alto + Vector3i(0, SegredosDoCanion.ESTEIO, 0)) == Formas.VIGA + 1, Vector3(ilha.baus[3]["pos"]).distance_to(ilha.mirante) < 4.0])
		if certo.slice(-7).has(false):
			print("   semente ", semente, ": o barco chega a ", perto, " m do baú, ", cristais, " cristais; ", certo.slice(-7))
		m.free()
	return _certo(certo)
