extends RefCounted
# O que morde em cada água (tarefa X1): o lugar certo, a hora certa, e a chance do raro é a que está escrita.

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func test_todo_peixe_esta_inteiro() -> bool:
	var ruins := []
	var usados := {}
	for onde: String in Peixes.LUGARES:
		var l: Dictionary = Peixes.LUGARES[onde]
		var ids: Array = l["peixes"].map(func(x: Array) -> StringName: return x[0]) + [l["raro"]]
		for id: StringName in ids:
			usados[id] = true
			if not Peixes.PEIXES.has(id) or Dados.icone(id) == null or not ResourceLoader.exists("res://assets/modelos/%s.glb" % id):
				ruins.append(id)
			elif Peixes.e_raro(id) != (id == l["raro"]) or Dados.itens.has(String(id)) != (id == l["raro"]):
				ruins.append("%s: raro ou item" % id)
		for noite: bool in [false, true]:
			if l["peixes"].filter(func(x: Array) -> bool: return Peixes.aparece(x[0], noite)).is_empty():
				ruins.append("%s sem peixe, noite=%s" % [onde, noite])
	for id: StringName in Peixes.DIZ:
		if not Dados.itens.has(String(id)) or Peixes.DIZ[id].is_empty():
			ruins.append(id)
	return _certo([ruins.is_empty(), usados.size() == Peixes.PEIXES.size()], ruins)

# Até quatro desvios: com a sorte fixa, não falha por azar.
func test_vinte_mil_fisgadas_batem_com_a_chance_escrita() -> bool:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 28
	var certo := []
	for onde: String in Peixes.LUGARES:
		var l: Dictionary = Peixes.LUGARES[onde]
		for vezes: float in [1.0, 2.0]:
			var conta := {}
			for i in 20000:
				var id := Peixes.sortear(onde, i % 2 == 0, sorte, vezes)
				conta[id] = conta.get(id, 0) + 1
				if Peixes.PEIXES.has(id) and not Peixes.aparece(id, i % 2 == 0):
					return _certo([false], "%s na hora errada" % id)
			var espera: float = l["chance"] * vezes * 20000
			certo.append(absf(conta.get(l["raro"], 0) - espera) < 4.0 * sqrt(espera) + 1.0)
			certo.append(conta.size() == l["peixes"].size() + 1 + Peixes.DIZ.size())
	return _certo(certo)

func _poco(m: Mundo, meio: Vector3i, raio: int) -> void:
	for x in range(-raio, raio + 1):
		for z in range(-raio, raio + 1):
			m.definir_bloco(meio + Vector3i(x, 0, z), Mundo.Bloco.AGUA)

func test_cada_agua_no_seu_lugar() -> bool:
	var t := Terreno.da(777)
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(777), t.rio, t.bioma, t.topo)
	var vistos := {}
	for x in range(4, 252, 3):
		for z in range(4, 252, 3):
			var c := Vector3i(x, Mundo.NIVEL_AGUA, z)
			if m.agua(c) == Mundo.FONTE:
				var onde := Peixes.lugar(m, c)
				if onde != "":
					vistos.get_or_add(onde, []).append(t.bioma[x + z * Mundo.TAM.x])
	var certo := [vistos.has("mar"), vistos.has("rio"), vistos.has("pantano"), not vistos.has("caverna")]
	for par: Array in [["mar", Terreno.Bioma.MAR], ["pantano", Terreno.Bioma.PANTANO]]:
		certo.append(vistos.get(par[0], [-1]).all(func(b: int) -> bool: return b == par[1]))
	certo.append(not vistos.get("rio", [Terreno.Bioma.MAR]).has(Terreno.Bioma.MAR))
	m.free()
	return _certo(certo, vistos.keys())

func test_agua_que_nao_tem_peixe() -> bool:
	var m := Mundo.new()
	var a := Vector3i(40, 40, 40)
	for y in range(36, 60):
		for x in range(-6, 7):
			for z in range(-6, 7):
				m.definir_bloco(a + Vector3i(x, y - 40, z), Mundo.Bloco.PEDRA if y < 41 else Mundo.Bloco.AR)
	_poco(m, a, 0)
	var certo := [Peixes.lugar(m, a) == "", Peixes.porque_nao(m, a).contains("de menos")]
	_poco(m, a, 1)
	certo.append(Peixes.lugar(m, a) == "rio")  # mundo sem ilha: não é mar nem pântano
	m.por_agua(a, 5)
	certo.append(Peixes.lugar(m, a) == "")     # correndo
	m.por_agua(a, Mundo.LAGO, true)
	certo.append(Peixes.lugar(m, a) == "")     # da bomba
	m.por_agua(a, Mundo.FONTE)
	m.selo = func(p: Vector3i) -> bool: return p == a
	certo.append(Peixes.lugar(m, a) == "")     # de dungeon
	m.selo = Callable()
	for x in range(-6, 7):
		for z in range(-6, 7):
			for y in range(4, 10):
				m.definir_bloco(a + Vector3i(x, y, z), Mundo.Bloco.PEDRA)
	certo.append(Peixes.lugar(m, a) == "caverna")
	m.free()
	return _certo(certo)
