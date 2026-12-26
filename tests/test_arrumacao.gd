extends RefCounted
# As quests de uma aba se arrumam sozinhas (tarefa L97): ninguém em cima de ninguém, e linha nenhuma parece ligar quem não tem nada com ela.

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

# O que está errado no desenho destes nós.
func _defeitos(nos: Array, onde: Dictionary) -> Array:
	var ruins := []
	var por_lugar := {}
	for n: Dictionary in nos:
		var p: Vector2i = onde[n["id"]]
		if p.x < 0 or p.y < 0:
			ruins.append(n["id"] + " fora do desenho")
		if por_lugar.has(p):
			ruins.append("%s em cima de %s" % [n["id"], por_lugar[p]])
		por_lugar[p] = n["id"]
	var trechos := []  # [de quem sai, a, b]
	for n: Dictionary in nos:
		for antes: String in n["pede"].filter(func(id: String) -> bool: return onde.has(id)):
			if onde[antes].x >= onde[n["id"]].x:
				ruins.append("%s não vem depois de %s" % [n["id"], antes])
			var l := Arrumacao.linha(Vector2(onde[antes]), Vector2(onde[n["id"]]))
			for i in l.size() - 1:
				trechos.append([antes, l[i], l[i + 1]])
			for id: String in onde:
				if id != antes and id != n["id"]:
					for i in l.size() - 1:
						if Geometry2D.get_closest_point_to_segment(Vector2(onde[id]), l[i], l[i + 1]).distance_to(Vector2(onde[id])) < 0.45:
							ruins.append("a linha de %s até %s passa em %s" % [antes, n["id"], id])
	for i in trechos.size():
		for k in i:
			if trechos[i][0] != trechos[k][0]:
				var perto := Geometry2D.get_closest_points_between_segments(trechos[i][1], trechos[i][2], trechos[k][1], trechos[k][2])
				# encostar só pode no nó em que um chega e o outro sai
				if perto[0].distance_to(perto[1]) < 0.2 and not onde.values().any(func(p: Vector2i) -> bool: return Vector2(p).distance_to(perto[0]) < 0.01):
					ruins.append("a linha de %s encosta na de %s" % [trechos[i][0], trechos[k][0]])
	return ruins

func test_as_abas_de_hoje_cabem_na_tela() -> bool:
	var ruins := []
	for ramo: String in Caminhos.RAMOS:
		var nos := Caminhos.do_ramo(ramo)
		var onde := Arrumacao.da_aba(ramo)
		if onde.size() != nos.size():
			ruins.append(ramo + ": sobrou ou faltou quest")
		ruins.append_array(_defeitos(nos, onde))
		for id: String in onde:
			if onde[id].x > 5 or onde[id].y > 2:
				ruins.append("%s caiu em %s: não cabe sem arrastar" % [id, onde[id]])
	return _certo([ruins.is_empty()], ruins)

# Trezentas abas inventadas, de 1 a 24 quests: os próximos marcos acrescentam nós sem ninguém redesenhar.
func test_aceita_quest_nova_sem_redesenhar() -> bool:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 97
	var ruins := []
	for vez in 300:
		var nos := []
		for i in sorte.randi_range(1, 24):
			var pede := ["de_outra_aba"] if i == 0 or sorte.randf() < 0.08 else ["q%d" % maxi(0, i - 1 - int(absf(sorte.randfn(0.0, 2.0))))]
			nos.append({"id": "q%d" % i, "pede": pede})
		var erros := _defeitos(nos, Arrumacao.new().arrumar(nos))
		if not erros.is_empty():
			ruins.append([vez, nos.size(), erros.slice(0, 3)])
	return _certo([ruins.is_empty()], ruins.slice(0, 3))

# A mesma aba sai sempre igual, e a corrente mais comprida é a que vai reta.
func test_a_corrente_vai_reta() -> bool:
	var nos := []
	for par: Array in [["a", []], ["curto", ["a"]], ["b", ["a"]], ["c", ["b"]], ["d", ["c"]]]:
		nos.append({"id": par[0], "pede": par[1]})
	var onde := Arrumacao.new().arrumar(nos)
	var reta := ["a", "b", "c", "d"].map(func(id: String) -> int: return onde[id].y)
	return _certo([reta.count(reta[0]) == 4, onde["curto"].y != reta[0], onde["d"].x == 3, onde == Arrumacao.new().arrumar(nos)], onde)
