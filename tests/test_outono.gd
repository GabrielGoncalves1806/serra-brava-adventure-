extends RefCounted
# O bosque de outono (Y6, Y7): a ilha entra sem tirar nada do lugar, é macia de andar, as copas são douradas, e pelos cogumelos que quicam se chega no chapéu do gigante.

const SEMENTES := [777, 12345, 31, 92848, 4, 58]
const ANDA := 4.2  # m/s, sem correr

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

static func _info(semente: int) -> Dictionary:
	return Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "outono")[0]

func _ilha(semente: int) -> Ilha:
	return Ilha.new(_info(semente), semente).levantar()

func _em_todas(confere: Callable) -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var falta: Array = confere.call(_ilha(semente))
		if not falta.is_empty():
			print("   semente ", semente, ": ", falta)
			certo = false
	return certo

# Vizinha do Farol, e do outro lado do mundo em relação ao cânion ou ao lado dele, mas nunca em cima.
func test_fica_no_canto_do_farol() -> bool:
	var certo := []
	for s in range(1, 60):
		var onde := {}
		for i in Ilhas.lista(s):
			onde[i["id"]] = Vector2(i["centro"])
		certo.append(onde["outono"].distance_to(onde["farol"]) < onde["outono"].distance_to(onde["partida"]))
		certo.append(onde["outono"].distance_to(onde["farol"]) < 330.0)
	return _certo(certo)

# Morro manso: da praia se chega andando, sem pular mais que um degrau, na clareira, na beira do lago e nos fundos. E nada em pé tapa a alameda.
func test_se_anda_por_ela_toda() -> bool:
	return _em_todas(falta_andar)

static func falta_andar(ilha: Ilha) -> Array:
	var falta := []
	var l := ilha.lado
	var tapado := {}
	for o: Dictionary in ilha.objetos.values():
		if int(ObjetoMundo.TIPOS[o["tipo"]].get("altura", 0)) > 0:
			tapado[Vector2i(o["pos"].x, o["pos"].z) - ilha.origem] = true
	for c in ilha.cogumelos:
		tapado[Vector2i(c["pos"].x, c["pos"].z) - ilha.origem] = true
	var de := ilha.pra_local(47.0, Outono.eixo(47.0))
	if ilha.trecho.topo[de.x + de.y * l] == 0:
		falta.append("a alameda não começa em terra")
	var visto := {de: true}
	var fila: Array[Vector2i] = [de]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if visto.has(n) or tapado.has(n) or ilha.trecho.topo[n.x + n.y * l] == 0 or absi(ilha.trecho.topo[n.x + n.y * l] - ilha.trecho.topo[c.x + c.y * l]) > 1:
				continue
			visto[n] = true
			fila.append(n)
	for q: Vector2 in [Outono.CLAREIRA + Vector2(8, 0), Outono.CLAREIRA + Vector2(-9, -9), Vector2(-40, 10), Vector2(6, 36), Vector2(10, -36)]:
		var c := ilha.pra_local(q.x, q.y)
		if not [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return visto.has(c + d)):
			falta.append("não se chega em %s" % q)
	var terra := l * l - ilha.trecho.topo.count(0)
	if visto.size() <= terra * 0.93:
		falta.append("só se anda em %d de %d" % [visto.size(), terra])
	for u in range(-8, 44, 2):  # a alameda inteira, livre
		if tapado.has(ilha.pra_local(u, Outono.eixo(u))) and Vector2(u, Outono.eixo(u)).distance_to(Outono.CLAREIRA) > Outono.PLANO + 2.0:
			falta.append("a alameda está tapada em %d" % u)
	return falta

# O lago existe, é raso e parado, não encosta no mar, e é do bosque: a pesca, o ar e a cor da beirada perguntam o bioma.
func test_o_lago_e_agua_parada() -> bool:
	return _em_todas(falta_lago)

static func falta_lago(ilha: Ilha) -> Array:
	var visto := {ilha.pra_local(Outono.LAGO.x, Outono.LAGO.y): true}
	var fila: Array = visto.keys()
	while not fila.is_empty() and visto.size() < 2000:
		var c: Vector2i = fila.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not visto.has(c + d) and ilha.trecho.topo[c.x + d.x + (c.y + d.y) * ilha.lado] == 0:
				visto[c + d] = true
				fila.append(c + d)
	var falta := []
	if visto.size() < 180 or visto.size() > 900:
		falta.append("lago de %d colunas" % visto.size())
	elif not visto.keys().all(func(c: Vector2i) -> bool: return ilha.rio.get(ilha.origem + c, Vector2i.ONE) == Vector2i.ZERO):
		falta.append("o lago corre")
	elif not visto.keys().all(func(c: Vector2i) -> bool: return ilha.trecho.bioma[c.x + c.y * ilha.lado] == Terreno.Bioma.OUTONO):
		falta.append("o lago é mar: a pesca daria sardinha")
	return falta

# Seis em dez copas são douradas, com folga pro sorteio de cada ilha.
func test_as_copas_sao_douradas() -> bool:
	var soma := Vector2i.ZERO
	for semente: int in SEMENTES:
		soma += copas(_ilha(semente))
	var ouro := soma.x / float(soma.x + soma.y)
	if ouro < 0.52 or ouro > 0.72:
		print("   douradas: ", ouro)
	return _em_todas(falta_copas) and ouro > 0.52 and ouro < 0.72

# x = douradas, y = de bordo.
static func copas(ilha: Ilha) -> Vector2i:
	var tipos := ilha.objetos.values().map(func(o: Dictionary) -> String: return o["tipo"])
	return Vector2i(tipos.count("arvore_outono"), tipos.count("bordo"))

static func falta_copas(ilha: Ilha) -> Array:
	var c := copas(ilha)
	return [] if c.x + c.y > 200 and c.x + c.y < 460 and c.x > c.y * 1.1 and c.y > 25 else ["%d douradas e %d de bordo" % [c.x, c.y]]

# Com o corpo de verdade: quem pisa no primeiro e vai mirando no próximo chega no alto do chapéu, sem nunca precisar de pulo.
func test_quicando_se_chega_no_chapeu() -> bool:
	return _em_todas(falta_quicar)

static func falta_quicar(ilha: Ilha) -> Array:
	var m := Mundo.new()
	m.por_terra(ilha.trecho)
	var gigante: Dictionary = ilha.cogumelos.filter(func(c: Dictionary) -> bool: return c.has("gigante"))[0]
	var pe := Vector3(gigante["pos"]) + Vector3(0.5, 0, 0.5)
	var rota: Array = ilha.cogumelos.filter(func(c: Dictionary) -> bool: return not c.has("gigante") and Vector3(c["pos"]).distance_to(pe) < 18.0)
	rota.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["alto"] < b["alto"])
	var falta := []
	if rota.size() != 5 or rota[0]["alto"] != 1:
		falta.append("faltam cogumelos em volta do gigante")
	var meios: Array = rota.map(func(c: Dictionary) -> Vector3: return Vector3(c["pos"]) + Vector3(0.5, c["alto"], 0.5))
	var corpo := CorpoVoxel.new()
	corpo.mundo = m
	corpo.position = meios[0] + Vector3.UP * 0.3
	var alvo := 1
	var vinha := 0.0
	var erros := 0
	var chegou := false
	for k in 60 * 30:
		var pra: Vector3 = (meios[alvo] if alvo < meios.size() else pe) - corpo.position
		pra.y = 0.0
		corpo.mover(pra.normalized() * minf(ANDA, pra.length() * 6.0), 1.0 / 60.0)
		if corpo.no_chao:
			var em := -1
			for q in meios.size():
				if CogumeloMola.em_cima(corpo.position, meios[q], rota[q]["raio"]):
					em = q
			if em >= 0:
				corpo.velocidade_y = CogumeloMola.impulso(vinha)
				corpo.no_chao = false
				alvo = em + 1
			elif corpo.position.y > pe.y + CogumeloGigante.ALTO - 2.2:
				chegou = Vector2(corpo.position.x - pe.x, corpo.position.z - pe.z).length() < 4.0  # anda até o meio: a beirada também se sobe
				if chegou:
					break
			else:  # errou: volta pro primeiro
				erros += 1
				corpo.position = meios[0] + Vector3.UP * 0.3
				alvo = 1
		vinha = corpo.velocidade_y
	if not chegou or erros > 0:
		falta.append("errou %d saltos e parou em %s, indo pro %d" % [erros, corpo.position - pe, alvo])
	corpo.free()
	m.free()
	return falta

func test_ninguem_quebra_e_o_bau_esta_no_alto() -> bool:
	var ilha := _ilha(777)
	var bau: Vector3i = ilha.baus[0]["pos"]
	var m := Mundo.new()
	m.por_terra(ilha.trecho)
	var certo := [Acoes.quebra(Formas.COGUMELO).is_empty(), ilha.baus.size() == 1, m.bloco(bau) == Mundo.Bloco.AR, m.bloco(bau + Vector3i.DOWN) == Formas.COGUMELO,
		ilha.mirante.y == float(bau.y), bau.y > Mundo.NIVEL_AGUA + 20]
	for id: String in ilha.baus[0]["tem"]:
		certo.append(Dados.itens.has(id))
	m.free()
	return _certo(certo)

# A quest pede o Farol, some da partida em que a ilha não coube, e quem subiu cumpriu.
func test_a_quest() -> bool:
	var no := Caminhos.no("outono")
	var certo := [no["pede"] == ["farol"], no["ramo"] == "ilhas", Caminhos.do_ramo("ilhas").has(no), "subiu:cogumelo" in no["condicoes"]]
	Ilhas.tirar(["outono"] as Array[String])
	Caminhos.de_novo()
	certo.append(not Caminhos.do_ramo("ilhas").has(no))
	Ilhas.tirar([] as Array[String])
	Caminhos.de_novo()
	return _certo(certo)

func test_tem_som_proprio() -> bool:
	return _certo([Sons.LISTA.has("passo_folha"), Sons.OUTONO_DB < Sons.CANION_DB, ResourceLoader.exists("res://assets/sons/outono.ogg"), ResourceLoader.exists("res://assets/sons/passo_folha_1.wav")])
