extends RefCounted
# A planta que cresce (tarefa W34): a árvore oca cabe em ilha de verdade, desviando de caverna; toda ela fecha, se termina em qualquer ordem, e ninguém pula raiz. A escada roda por dentro do tronco.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Resolvedor := preload("res://tests/resolvedor.gd")
const Confere := preload("res://tests/confere_planta.gd")
const JANELA := Rect2i(30, 30, 196, 196)

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _perto_do_meio(l: Dictionary) -> float:
	return -Vector2(l["porta"].x, l["porta"].z).distance_to(Vector2(128, 128))

# Numa ilha chata, só de pedra: rápido.
func _no_chato(m: Mundo, semente: int) -> Array:
	return Raizame.achar(Lote.new(m, JANELA), "arvore_oca", semente, _perto_do_meio)

func test_se_termina_em_qualquer_ordem_e_ninguem_pula() -> bool:
	var m := Dungeon.chato()
	var certo := []
	for s in 6:
		var achou := _no_chato(m, s * 71 + 3)
		if achou.is_empty():
			m.free()
			push_error("semente %d: não coube no chato" % s)
			return false
		var p: Planta = achou[0]
		var problema := Confere.problema(p)
		var deu := Resolvedor.jogar(p)
		var guardam := range(p.salas.size()).filter(func(k: int) -> bool: return p.salas[k].guarda == "chave")
		var c := [problema == "", not deu["presa"], deu["chega"] == p.salas.size() - 1, guardam.size() == 3, p.salas.size() >= 14, p.salas.any(func(q: Planta.Sala) -> bool: return q.tipo == "tesouro")]
		# cada uma das três raízes abertas guarda uma chave, e sem qualquer uma delas não se chega na mestra
		for k: int in guardam:
			p.salas[k].guarda = ""
			c.append(Resolvedor.jogar(p)["presa"])
			p.salas[k].guarda = "chave"
		# a mesma ilha dá sempre a mesma, e ela vai inteira no save
		if s < 2:
			c.append(JSON.stringify(_no_chato(m, s * 71 + 3)[0].salvar()) == JSON.stringify(p.salvar()))
			var volta := Planta.ler(JSON.parse_string(JSON.stringify(p.salvar())))
			c.append(volta.caracol and JSON.stringify(volta.salvar()) == JSON.stringify(p.salvar()))
		certo.append(_deu(c, "semente %d: %s" % [s, problema]))
	m.free()
	return not certo.has(false)

# Com caverna de verdade em volta: rocha inteira em toda célula dela, perto do terreiro, e longe do que é de alguém.
func test_cabe_em_ilha_de_verdade() -> bool:
	var certo := []
	for semente: int in [777, 4242]:
		var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]
		var ilha := Ilha.new(info, semente).levantar()
		var terra := TerraDeIlha.new(ilha)
		var meio: Vector3i = ilha.terreiros[0]["pos"]
		var lote := Lote.new(terra, Rect2i(meio.x - 110, meio.z - 110, 220, 220))
		var dele := meio + Vector3i(0, -1, 0)  # um bloco de alguém no meio do terreiro: a árvore vai pro lado
		lote.proibir(dele)
		var alvo := Vector2(meio.x, meio.z)
		var achou := Raizame.achar(lote, "arvore_oca", semente, func(l: Dictionary) -> float: return -Vector2(l["porta"].x, l["porta"].z).distance_to(alvo))
		certo.append(not achou.is_empty())
		if achou.is_empty():
			continue
		var p: Planta = achou[0]
		var canto: Vector3i = achou[1]["canto"]
		certo.append_array([Confere.problema(p) == "", Vector2(canto.x, canto.z).distance_to(alvo) < 80.0, Vector2(canto.x, canto.z).distance_to(alvo) > 8.0])
		var furos := 0
		for c: Vector3i in Confere.ar(p):
			for l: Vector3i in [Vector3i.ZERO, Vector3i.UP * 2, Vector3i.DOWN * 2, Vector3i.LEFT * 2, Vector3i.RIGHT * 2, Vector3i.FORWARD * 2, Vector3i.BACK * 2]:
				var q := canto + c + l
				var b := terra.linha(q.x, q.y, q.z, 1)[0]
				furos += 1 if b == Mundo.Bloco.AR or b == Mundo.Bloco.AGUA else 0
		certo.append(furos == 0)
		# em cima, o chão em que se sai é o da ilha
		var porta: Vector3i = achou[1]["porta"]
		certo.append(absi(terra.nasceu(porta.x, porta.z) + 1 - porta.y) <= 1)
	return _deu(certo)

# Da rua ao salão pelos degraus, em toda fundura que ela pode ter: sobe de um em um, a cabeça passa, e o pé da escada não tapa a saída.
func test_o_caracol() -> bool:
	var certo := []
	var desenho := ChaoDaSala.de("tronco oco")
	var eixo := Vector2i(4, 4)
	var celulas: Array[Vector2i] = []
	for z in desenho.tam.z:
		for x in desenho.tam.x:
			if desenho.chao(x, z) != ChaoDaSala.FORA:
				celulas.append(Vector2i(x, z) - eixo)
	for desce in range(8, 34):
		var degraus := {}
		for c in Caracol.degraus(celulas, desce):
			degraus[c] = true
		var livre := func(c: Vector3i) -> bool: return celulas.has(Vector2i(c.x, c.z)) and range(3).all(func(y: int) -> bool: return not degraus.has(c + Vector3i(0, y, 0)))
		var visto := {}
		var fila: Array[Vector3i] = []
		for c in celulas:
			if livre.call(Vector3i(c.x, 0, c.y)):
				visto[Vector3i(c.x, 0, c.y)] = true
				fila.append(Vector3i(c.x, 0, c.y))
		var topo := false
		var lado := Caracol.rumo(desce)
		while not fila.is_empty():
			var c: Vector3i = fila.pop_back()
			topo = topo or c.y == desce + 1 and Vector2(c.x, c.z).normalized().dot(Vector2(lado)) > 0.9
			for l in Trilha.LADOS:
				for y in range(-1, 2):
					var q := c + l + Vector3i(0, y, 0)
					if not visto.has(q) and livre.call(q) and degraus.has(q + Vector3i.DOWN):
						visto[q] = true
						fila.append(q)
		for x in range(-1, 2):  # a saída pro salão, no norte
			certo.append(livre.call(Vector3i(x, 0, -4)) and livre.call(Vector3i(x, 0, -3)))
		certo.append_array([topo, livre.call(Vector3i.ZERO)])
		if certo.has(false):
			push_error("desce %d" % desce)
			return false
	return true

# De pé no mundo: entra-se pela porta do tronco, chega-se em toda sala, e não tem furo na casca.
func test_de_pe_no_mundo() -> bool:
	var m := Dungeon.chato()
	var achou := _no_chato(m, 5)
	var ms := Masmorras.new()
	ms.montar(m)
	var d := ms.por(achou[0], achou[1])
	d.estado.vitorias = 1
	for k in d.planta.salas.size():  # com a ponte de casulo no lugar
		d.estado.feitas[k] = true
	d.vivas.refazer()
	var chao := Trilha.chao(m, d.no_mundo(d.planta.acorda()), 1500, 20000)
	var pisa := {}
	for c: Vector3i in chao:
		pisa[d.sala_em(Vector3(c) + Vector3.ONE * 0.5)] = true
	var certo := [range(d.planta.salas.size()).all(func(k: int) -> bool: return pisa.has(k)), chao.has(d.porta_de_fora())]
	for p in d.pecas:
		certo.append(not m.solido(p["onde"]) and m.solido(p["onde"] + Vector3i.DOWN) and Trilha.LADOS.any(func(l: Vector3i) -> bool: return chao.has(p["onde"] + l)))
	var furos := 0
	for c: Vector3i in chao:
		if c.y >= Dungeon.CHAO - 1:
			continue
		for l: Vector3i in [Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			for longe in range(0, Alvenaria.CASCA + 1):
				furos += 1 if not d.dela(c + l * longe) and c.y + l.y * longe < Dungeon.CHAO else 0
	# no meio da escada é dentro dela, na sala da entrada; e de cima o corte sobe junto
	var na_escada: Vector3i = chao.keys().filter(func(c: Vector3i) -> bool: return c.y == d.canto.y + 9 and d.sala_em(Vector3(c) + Vector3.ONE * 0.5) == -1)[0]
	certo.append_array([furos == 0, d.em_volta(Vector3(na_escada) + Vector3.ONE * 0.5) == [Planta.ENTRADA], d.dela(na_escada)])
	certo.append(d.corte_em(Vector3(na_escada)) >= na_escada.y + Masmorras.PAREDE and d.corte_em(Vector3(na_escada)) <= na_escada.y + Masmorras.PAREDE + Masmorra.DEGRAU)
	ms.free()
	m.free()
	return _deu(certo, "furos %d" % furos)
