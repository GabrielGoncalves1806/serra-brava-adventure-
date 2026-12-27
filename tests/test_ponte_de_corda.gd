extends RefCounted
# O que tem na ilha do cânion (Y2): a ponte de corda se atravessa a pé, ninguém quebra, e o que nasce lá não tapa caminho nenhum.

const SEMENTES := [777, 12345, 31, 92848, 4, 38, 263, 757]  # na 38 e na 263 a varanda já foi estreita demais na cabeça da ponte; na 757 a trilha nascia num barranco
const DE_LA := ["palmeira", "cacto", "cacto_bola", "agave", "arbusto_seco", "pedra_vermelha"]

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _ilha(semente: int) -> Ilha:
	return Ilha.new(Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "canion")[0], semente).levantar()

# Com o corpo de verdade, de uma ponta à outra e de volta: nunca cai, e nunca precisa pular.
func test_se_atravessa_andando() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		certo.append(ilha.pontes.size() == 1)
		var ponte: Dictionary = ilha.pontes[0]
		var comprida: float = ponte["de"].distance_to(ponte["ate"])
		certo.append(comprida > 12.0 and comprida < 34.0)
		var m := Mundo.new()
		m.por_terra(ilha.trecho)
		var corpo := CorpoVoxel.new()
		corpo.mundo = m
		for ida: Array in [[ponte["de"], ponte["ate"]], [ponte["ate"], ponte["de"]]]:
			var rumo: Vector3 = (ida[1] - ida[0]).normalized()
			corpo.position = ida[0] - rumo * 1.5 + Vector3.UP * 0.2
			var baixou := 99.0
			for k in 60 * 12:
				corpo.mover(rumo * 4.0, 1.0 / 60.0)
				baixou = minf(baixou, corpo.position.y)
				if (corpo.position - ida[0]).dot(rumo) > comprida + 1.5:
					break
			var chegou: bool = (corpo.position - ida[0]).dot(rumo) > comprida + 1.0
			certo.append(chegou and baixou > ponte["de"].y - ponte["cai"] - 0.6 and baixou < ponte["de"].y - 0.9)
			if not certo[-1]:
				print("   semente ", semente, " comprida ", comprida, " parou em ", (corpo.position - ida[0]).dot(rumo), " e baixou até ", baixou - ponte["de"].y)
		corpo.free()
		m.free()
	return _certo(certo)

func test_ninguem_quebra_a_ponte() -> bool:
	return _certo([Acoes.quebra(Formas.CORDA).is_empty(), Acoes.quebra(Formas.CORDA + 1).is_empty(), not Acoes.quebra(Formas.PILAR).is_empty(),
		PonteDeCorda.piso(Vector3(0, 50, 0), Vector3(20, 50, 0), 1.5).values().all(func(id: int) -> bool: return id in [Formas.CORDA, Formas.CORDA + 1])])

# Da praia de dentro se chega, desviando de tudo que é sólido, na varanda, no topo, e pela ponte na outra mesa.
func test_nada_nasce_no_caminho() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var m := Mundo.new()
		m.por_terra(ilha.trecho)
		var tapado := {}
		var conta := {}
		for o: Dictionary in ilha.objetos.values():
			conta[o["tipo"]] = conta.get(o["tipo"], 0) + 1
			for k in int(ObjetoMundo.TIPOS[o["tipo"]].get("altura", 0)):
				tapado[o["pos"] + Vector3i(0, k, 0)] = true
		for tipo: String in DE_LA:
			certo.append(conta.get(tipo, 0) >= 3)
			if conta.get(tipo, 0) < 3:
				print("   semente ", semente, ": ", tipo, " ", conta.get(tipo, 0))
		certo.append(ilha.objetos.size() > 90 and ilha.objetos.size() < 900)
		var livre := func(p: Vector3i) -> bool: return not tapado.has(p) and (not m.solido(p) or m.bloco(p) in [Formas.CORDA, Formas.CORDA + 1])
		var pisa := func(p: Vector3i) -> bool: return livre.call(p) and livre.call(p + Vector3i.UP) and (m.solido(p + Vector3i.DOWN) or m.bloco(p) == Formas.CORDA)
		var pe := func(u: float, v: float) -> Vector3i:
			var c := ilha.pra_local(u, v) + ilha.origem
			return Vector3i(c.x, ilha.trecho.topo[ilha.trecho.coluna(c.x, c.y)] + 1, c.y)
		var comeco := ilha.pra_local(Canion.AGUA_ATE - 5.0, Canion.eixo(Canion.AGUA_ATE - 5.0)) + ilha.origem
		var de := Vector3i(comeco.x, ilha.trecho.topo[ilha.trecho.coluna(comeco.x, comeco.y)] + 1, comeco.y)
		var visto := {de: true}
		var fila: Array[Vector3i] = [de]
		while not fila.is_empty():
			var c: Vector3i = fila.pop_back()
			for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
				for sobe: int in [1, 0, -1]:
					var n := c + d + Vector3i(0, sobe, 0)
					if not visto.has(n) and n.y < 62 and n.y > Mundo.NIVEL_AGUA and pisa.call(n):
						visto[n] = true
						fila.append(n)
		var onde := {"topo": pe.call(Canion.ALTA.x + 4, Canion.ALTA.y + 4), "varanda": pe.call(Canion.VARANDA.x, Canion.VARANDA.y + 1.0), "outra mesa": pe.call(Canion.OUTRA.x, Canion.OUTRA.y - 4.0), "chapada": pe.call(-40, 25)}
		for nome: String in onde:
			var chega := range(-1, 2).any(func(dx: int) -> bool: return range(-1, 2).any(func(dz: int) -> bool: return visto.has(onde[nome] + Vector3i(dx, 0, dz))))
			certo.append(chega)
			if not chega:
				print("   semente ", semente, ": não se chega: ", nome, " ", onde[nome])
		m.free()
	return _certo(certo)

func test_o_que_nasce_la_tem_desenho_som_e_serventia() -> bool:
	var certo := []
	for tipo: String in DE_LA:
		var t: Dictionary = ObjetoMundo.TIPOS[tipo]
		for nome: String in ObjetoMundo.VARIANTES.get(tipo, [tipo]):
			var faces := Modelos.malha(nome).get_faces().size() / 3
			certo.append(faces > 40 and faces < 550)
		if not t.has("pega"):
			certo.append_array([Lascas.DE_OBJETO.has(tipo), Sons.MATERIAL.has(tipo)])
		for item: String in t.get("solta", {}).keys() + ([t["pega"]] if t.has("pega") else []):
			certo.append(Dados.item(StringName(item)).has("n") and Dados.icone(StringName(item)) != null)
	certo.append_array([FolhasDoMapa.COPAS.has("palmeira"), Dados.item(&"figo_cacto").get("food", 0) == 2, Moitas.malha().get_faces().size() > 0])
	return _certo(certo)
