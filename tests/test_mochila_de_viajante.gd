extends RefCounted
# A mochila das costas (tarefas O27 e O28): seis lugares a mais enquanto está vestida, e nada do que está neles some, de jeito nenhum.

const ELA := &"mochila_de_viajante"
const COSTAS := Inventario.COSTAS
const B0 := Inventario.TAMANHO  # só pra ler: do 0 até aqui é a mochila de sempre
const TELAS := [Vector2i(1600, 720), Vector2i(1480, 720), Vector2i(1350, 720), Vector2i(1280, 720), Vector2i(1280, 960)]

var p: Principal
var j: Jogador

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("falhou o item ", lista.find(false), " de ", lista, " ", extra)
	return not lista.has(false)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _abrir(dedo := false, tela := Vector2i(1280, 720)) -> void:
	Engine.get_main_loop().root.size = tela
	Toque.usando = dedo
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.concluidos = Dados.objetivos_arr.map(func(n: Dictionary) -> String: return n["id"])
	j = p.jogador
	await _quadros(3)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Jogo.pausar(false)

func _ida_e_volta(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))

func _soma(invs: Array) -> Dictionary:
	var tudo := {}
	for inv: Inventario in invs:
		for s: Variant in inv.slots + [inv.preso]:
			if s != null:
				for id in Armadura.repartida(s["id"]):  # a inteira de antes conta como as três peças dela
					tudo[id] = tudo.get(id, 0) + s["n"]
	return tudo

func _por(inv: Inventario, i: int, id: StringName, n := 1) -> void:
	inv.slots[i] = {"id": id, "n": n}

# Vestida, com `cheios` lugares da mochila tomados por pilhas inteiras, e uma coisa em cada um dos seis.
func _vestida(cheios: int) -> Inventario:
	var inv := Inventario.do_jogador()
	_por(inv, COSTAS, ELA)
	for i in cheios:
		_por(inv, B0 - 1 - i, &"terra", 99)
	var dentro := [&"pedra", &"madeira", &"cobre", &"pele", &"espada_ferro", &"cipo"]
	for k in 6:
		_por(inv, Inventario.BOLSO[k], dentro[k], 1 if dentro[k] == &"espada_ferro" else 10 + k)
	return inv

func test_os_seis_so_valem_com_ela_vestida() -> bool:
	var inv := Inventario.do_jogador()
	var certo := [Inventario.BOLSO.size() == 6, not inv.bolso_aberto(), inv.adicionar(&"tocha", 99 * 27) == 99, not inv.cabe(&"tocha", 1)]
	inv = Inventario.do_jogador()
	_por(inv, 9, ELA)  # guardada não vale
	certo.append(not inv.bolso_aberto())
	_por(inv, 3, &"pedra", 5)
	inv.mover(3, Inventario.BOLSO[0])
	certo.append(inv.no(3) == &"pedra")
	inv.trocar_de_fileira(9)
	certo.append(inv.no(COSTAS) == ELA and inv.bolso_aberto())
	certo.append(inv.adicionar(&"tocha", 99 * 31) == 0 and inv.contar(&"tocha") == 99 * 31 and not inv.cabe(&"tocha", 1))
	certo.append(Inventario.BOLSO.all(func(i: int) -> bool: return inv.slots[i] == {"id": &"tocha", "n": 99}))
	certo.append(inv.remover(&"tocha", 99 * 31) and inv.contar(&"tocha") == 0)
	inv.mover(3, Inventario.BOLSO[0])
	certo.append(inv.no(Inventario.BOLSO[0]) == &"pedra" and inv.contar(&"pedra") == 5)
	inv.trocar_de_fileira(Inventario.BOLSO[0])  # como da mochila: vai pra barra
	certo.append(inv.no(0) == &"pedra")
	_por(inv, Inventario.BOLSO[3], &"chapeu_de_pena")
	inv.trocar_de_fileira(Inventario.BOLSO[3])  # e o que se veste, veste
	certo.append(inv.no(Inventario.CABECA) == &"chapeu_de_pena")
	return _certo(certo)

# Todo jeito de ela sair das costas, com lugar e sem.
func test_tirar_passa_o_que_tem_ou_nao_deixa() -> bool:
	var certo := []
	for cabe: bool in [true, false]:
		for jeito: String in ["shift", "mouse", "dedo", "pro bau", "troca com a capa", "capa do bolso", "capa do bau", "mouse com a capa", "pro bolso dela"]:
			var inv := _vestida(18 if cabe else 24)  # com 24 sobram dois, e ela mesma quer um
			var bau := Inventario.new()
			match jeito:
				"troca com a capa": _por(inv, 0, &"capa_de_morcego")
				"capa do bolso": _por(inv, Inventario.BOLSO[2], &"capa_de_morcego")
				"capa do bau": _por(bau, 5, &"capa_de_morcego")
				"mouse com a capa": inv.preso = {"id": &"capa_de_morcego", "n": 1}
			var antes := _soma([inv, bau])
			var disse: String = ""
			match jeito:
				"shift": disse = inv.trocar_de_fileira(COSTAS)
				"mouse", "mouse com a capa": disse = inv.clicar(COSTAS)
				"dedo": disse = inv.levar(COSTAS, inv, 1, 99)
				"pro bau": disse = inv.levar(COSTAS, bau, 3, 99)
				"troca com a capa": disse = inv.trocar_de_fileira(0)
				"capa do bolso": disse = inv.trocar_de_fileira(Inventario.BOLSO[2])
				"capa do bau": disse = bau.levar(5, inv, COSTAS, 99)
				"pro bolso dela":
					inv.slots[Inventario.BOLSO[5]] = null
					antes = _soma([inv, bau])
					disse = inv.levar(COSTAS, inv, Inventario.BOLSO[5], 99)
			var bom := _soma([inv, bau]) == antes
			if cabe:
				bom = bom and disse == "" and inv.no(COSTAS) != ELA and Inventario.BOLSO.all(func(i: int) -> bool: return inv.slots[i] == null)
			else:
				bom = bom and disse == Inventario.NAO_SAI and inv.no(COSTAS) == ELA and Inventario.BOLSO.filter(func(i: int) -> bool: return inv.slots[i] != null).size() >= 5
			if not bom:
				print(jeito, " com lugar" if cabe else " sem lugar", ": \"", disse, "\" ", antes, " virou ", _soma([inv, bau]), inv.slots.slice(26))
			certo.append(bom)
	return _certo(certo)

# Vinte mil mexidas ao acaso entre mochila, corpo, bolso e baú: a soma não muda, pilha não passa do limite, e sem ela não fica nada no bolso.
func test_mexida_ao_acaso_nunca_perde_nem_dobra() -> bool:
	var sorte := RandomNumberGenerator.new()
	for semente in 9:
		sorte.seed = semente
		var inv := _vestida(semente * 3)
		var bau := Inventario.new()
		for id: StringName in [&"capa_de_morcego", &"bota_de_mola", &"nadadeira", &"lampiao", &"armadura_couro", ELA]:
			bau.adicionar(id, 1)
		bau.adicionar(&"pedra", 150)
		var antes := _soma([inv, bau])
		for vez in 2500:
			var i := sorte.randi_range(0, inv.slots.size() - 1) if sorte.randf() < 0.7 else COSTAS
			var k := sorte.randi_range(0, inv.slots.size() - 1)
			var b := sorte.randi_range(0, bau.slots.size() - 1)
			match sorte.randi_range(0, 6):
				0: inv.clicar(i, sorte.randf() < 0.5)
				1: inv.clicar(b, sorte.randf() < 0.5, bau)
				2: inv.trocar_de_fileira(i)
				3: inv.levar(i, inv, k, sorte.randi_range(1, 99))
				4: inv.levar(i, bau, b, sorte.randi_range(1, 99))
				5: bau.levar(b, inv, k, sorte.randi_range(1, 99))
				6: bau.passar(b, inv)
			if inv.preso != null and sorte.randf() < 0.2:
				var sobra := inv.devolver_preso()  # fechou a tela; o que não coube cairia no chão: aqui, fica na mão
				inv.preso = null if sobra.is_empty() else sobra
			var bom := _soma([inv, bau]) == antes and (inv.usa(ELA) or Inventario.BOLSO.all(func(q: int) -> bool: return inv.slots[q] == null))
			for q in inv.slots.size():
				bom = bom and (inv.slots[q] == null or inv.slots[q]["n"] > 0 and inv.slots[q]["n"] <= Inventario.limite(q, inv.no(q)))
			if not bom:
				print("semente ", semente, ", vez ", vez, ": ", antes, " virou ", _soma([inv, bau]), inv.slots)
				return false
	return true

func test_grava_abre_e_desmaia() -> bool:
	await _abrir()
	var sem: Dictionary = _ida_e_volta(j.salvar())
	var certo := [not sem.has("bolso")]
	j.inventario.slots = _vestida(20).slots
	Eventos.inventario_mudou.emit()
	var antes := j.inventario.slots.duplicate(true)
	var d: Dictionary = _ida_e_volta(j.salvar())
	certo.append(d["bolso"].size() == 6 and d["inventario"].size() == 24)
	j.carregar(sem)
	certo.append(not j.inventario.bolso_aberto())
	j.carregar(d)
	certo.append(j.inventario.slots == antes)
	# o save que diz que há coisa no bolso, sem ela vestida: aparece do mesmo jeito, e dá pra tirar
	d["corpo"] = [null, null]
	d.erase("lugares")
	j.carregar(d)
	certo.append(j.inventario.bolso_aberto() and j.inventario.contar(&"cobre") == 12)
	certo.append(j.inventario.levar(Inventario.BOLSO[2], j.inventario, 1, 99) == "" and j.inventario.no(1) == &"cobre")
	j.inventario.slots = antes.duplicate(true)
	var soma := _soma([j.inventario])
	j.renascer()
	var c: Caido = Jogo.caidos.lista[0]
	for s: Dictionary in c.tem:
		soma[s["id"]] -= s["n"]
	certo.append(j.inventario.no(COSTAS) == ELA and _soma([j.inventario]) == soma and c.tem.any(func(s: Dictionary) -> bool: return s["id"] == &"cobre" and s["n"] == 6))
	certo.append(c._boneco.enfeites.a_vista() == ([ELA] as Array[StringName]))
	_fechar()
	return _certo(certo)

func test_receita_oficina_e_baus_contam_com_os_seis() -> bool:
	await _abrir()
	var r: Array = Dados.receitas().filter(func(q: Dictionary) -> bool: return q["saida"] == String(ELA))
	var certo := [r.size() == 1 and r[0]["custo"] == {"pele": 8.0, "cipo": 6.0, "lingote_cobre": 2.0} and r[0]["estacao"] == ""]
	var inv := j.inventario
	for id: String in r[0]["custo"]:
		inv.adicionar(StringName(id), int(r[0]["custo"][id]))
	certo.append(Craft.fabricar(r[0], inv) and inv.contar(ELA) == 1 and inv.contar(&"pele") == 0)
	inv.trocar_de_fileira(range(B0).filter(func(i: int) -> bool: return inv.no(i) == ELA)[0])
	certo.append(Craft.superada(r[0], inv))
	_por(inv, Inventario.BOLSO[4], &"pele", 30)
	certo.append(Craft.tem(&"pele", inv) == 30)
	var chao := Vector3i(130, 50, 127)
	for x in range(-3, 6):
		for z in range(-6, 4):
			for y in range(-1, 5):
				Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 128 + z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(128.5, 50, 127.5))
	Jogo.construcao.colocar(&"bau", chao, 0)
	var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(chao))
	bau.aberto = true
	bau.inserir(&"pele", 2)
	j.interacao.guardar_perto()
	certo.append(bau.slots.contar(&"pele") == 32 and inv.slots[Inventario.BOLSO[4]] == null)
	# no baú, os seis aparecem, e Shift + clique manda deles
	_por(inv, Inventario.BOLSO[1], &"pedra", 7)
	Eventos.peca_aberta.emit(Jogo.construcao.em(chao))
	await _quadros(3)
	var g: GradeItens = p.tela_maquina._grade
	certo.append(g.bolso.size() == 6 and g.bolso.all(func(s: Slot) -> bool: return s.is_visible_in_tree()) and g.bolso[1].item == &"pedra")
	g.bolso[1].clicado.emit(false, true)
	certo.append(bau.slots.contar(&"pedra") == 7 and inv.slots[Inventario.BOLSO[1]] == null)
	# largada no chão: o que está nela fica com a pessoa
	_por(inv, Inventario.BOLSO[1], &"madeira", 9)
	certo.append(j.interacao.levar(null, {"slot": COSTAS}, {"chao": true}, ELA, 0) == "" and inv.contar(&"madeira") == 9 and not inv.bolso_aberto() and Jogo.drops.lista().any(func(d: Drop) -> bool: return d.id == ELA))
	certo.append(j.interacao.levar(null, {"slot": 0}, {"slot": Inventario.BOLSO[0]}, inv.no(0), 0) != "")  # fechado, ninguém põe
	_fechar()
	return _certo(certo)

func test_na_tela_as_duas_colunas_vem_e_vao() -> bool:
	var raiz: Window = Engine.get_main_loop().root
	var era := raiz.size
	var certo := []
	for caso: Array in [[false, Vector2i(1280, 720)]] + TELAS.map(func(t: Vector2i) -> Array: return [true, t]):
		await _abrir(caso[0], caso[1])
		var m := p.mochila
		m.abrir()
		await _quadros(3)
		var guardar := m.guardar.get_global_rect()
		certo.append(m._grade.bolso.all(func(s: Slot) -> bool: return not s.is_visible_in_tree()))
		_por(j.inventario, COSTAS, ELA)
		Eventos.inventario_mudou.emit()
		await _quadros(3)
		var tela := raiz.get_visible_rect()
		var todos: Array = m.find_children("*", "Slot", true, false).filter(func(s: Slot) -> bool: return s.is_visible_in_tree())
		certo.append(todos.size() == 39 + 6 + int(caso[0]))
		certo.append(m.guardar.get_global_rect().is_equal_approx(guardar))  # o botão não pula de lugar
		var caixas: Array = todos.map(func(s: Slot) -> Rect2: return s.get_global_rect()) + [guardar, m._dica.get_global_rect(), m._retrato.get_global_rect()]
		for a in caixas.size():
			if not tela.encloses(caixas[a]):
				print(caso, " sai da tela: ", caixas[a])
				certo.append(false)
			for b in a:
				if caixas[a].intersects(caixas[b]):
					print(caso, " encosta: ", caixas[a], caixas[b])
					certo.append(false)
		for k in 6:  # duas colunas, na ponta das três fileiras
			var r: Rect2 = m._grade.bolso[k].get_global_rect()
			certo.append(is_equal_approx(r.position.y, m.slots[Inventario.BARRA + k / 2 * 6].get_global_rect().position.y) and r.position.x > m.slots[Inventario.BARRA + 5].get_global_rect().end.x)
		if caso[0]:  # o dedo leva pra lá
			_por(j.inventario, 9, &"pedra", 8)
			Eventos.inventario_mudou.emit()
			await _quadros(2)
			m.escolha.marcar(m.slots[9])
			m.escolha._mandar_pra(m._grade.bolso[2])
			certo.append(j.inventario.slots[Inventario.BOLSO[2]] == {"id": &"pedra", "n": 8})
		# sem lugar, o jogo diz por que ela não sai
		for i in B0:
			_por(j.inventario, i, &"terra", 99)
		_por(j.inventario, Inventario.BOLSO[2], &"pedra", 8)
		Eventos.inventario_mudou.emit()
		m.slots[COSTAS].clicado.emit(false, true)
		certo.append(m._dica.text == Inventario.NAO_SAI and j.inventario.no(COSTAS) == ELA)
		_fechar()
	raiz.size = era
	return _certo(certo)

func test_no_boneco_ela_toma_o_lugar_da_mochilinha() -> bool:
	await _abrir()
	var b := j.boneco
	var tronco: MeshInstance3D = b.tronco.get_child(0)
	var com: float = tronco.mesh.get_aabb().position.z
	var certo := [com < -0.2]
	for armadura: StringName in [&"", &"armadura_couro", &"armadura_ferro", &"armadura_ogro", &"armadura_escama"]:
		for casaco: StringName in [&"", &"casaco"]:
			_por(j.inventario, COSTAS, ELA)
			j.inventario.slots[Inventario.ARMADURA] = {"id": armadura, "n": 1} if armadura != &"" else null
			j.inventario.slots[Inventario.CASACO] = {"id": casaco, "n": 1} if casaco != &"" else null
			Eventos.inventario_mudou.emit()
			certo.append(b.enfeites.a_vista() == ([ELA] as Array[StringName]))
			var no: MeshInstance3D = b.enfeites._nos[ELA]["tronco"]
			var fundo := (no.transform * no.mesh.get_aabb()).position.z
			certo.append(fundo < -0.35 and fundo < tronco.mesh.get_aabb().position.z)  # é ela que aparece atrás
			certo.append(tronco.mesh.get_aabb().position.z > -0.32)
	j.inventario.slots[Inventario.ARMADURA] = null
	j.inventario.slots[Inventario.CASACO] = null
	Eventos.inventario_mudou.emit()
	certo.append(tronco.mesh.get_aabb().position.z > -0.15)  # a mochilinha saiu
	j.inventario.slots[COSTAS] = null
	Eventos.inventario_mudou.emit()
	certo.append(is_equal_approx(tronco.mesh.get_aabb().position.z, com) and b.enfeites.a_vista().is_empty())
	var malha: ArrayMesh = Modelos.partes("enfeite_mochila_de_viajante")["tronco"]["malha"]
	certo.append(malha.get_faces().size() / 3 <= 2000 and Dados.icone(ELA) != null)  # no celular fraco, menos que uma armadura
	certo.append(not Caminhos.no("mochila_de_viajante").is_empty())
	_fechar()
	return _certo(certo)
