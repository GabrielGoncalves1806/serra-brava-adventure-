extends RefCounted
# O fogo que se leva do braseiro e a parede fina de gelo (tarefa L131), na geleira de verdade.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const ANDA := 4.0        # m/s: mais devagar que o passo dele, sem correr
const SOBRA := 0.7       # do tempo do fogo, no caminho reto; o resto é pra quem erra

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _braseiros() -> Array:
	return t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.tipo == "braseiro")

func _paredes() -> Array:
	return t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is GeloDoVao)

# Encosta a pessoa na parede, do lado em que se chega nela.
func _encostar(g: GeloDoVao) -> void:
	var v: Planta.Vao = t.d.planta.portas[g.porta]
	t.ir(t.d.no_mundo(v.onde - Vector3i(v.lado.x, 0, v.lado.y) * 2))

func test_pega_no_braseiro_e_dura_pouco() -> bool:
	t.montar(5, 0, {}, "gelada")
	var j := t.j
	j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_ferro", "n": 1}
	var b: MovelDeMasmorra = _braseiros().filter(func(m: MovelDeMasmorra) -> bool: return m.sala == Planta.ENTRADA)[0]
	var certo := [b.texto_acao() == "Pegar fogo", not j.chama.acesa(), j.segunda() == &"escudo_ferro"]
	b.interagir(j)
	certo.append_array([j.chama.acesa(), j.segunda() == ChamaViva.ITEM, j.alumia(), j.inventario.contar(ChamaViva.ITEM) == 0, j.inventario.no(Inventario.SEGUNDA) == &"escudo_ferro"])
	certo.append(not JSON.stringify(j.salvar()).contains(String(ChamaViva.ITEM)))
	for k in int((ChamaViva.DURA_S - 1.0) * 60.0):
		j.chama.passar(Dungeon.DT)
	certo.append(j.chama.acesa())
	b.interagir(j)   # pegou outra vez: conta do começo
	for k in int((ChamaViva.DURA_S - 1.0) * 60.0):
		j.chama.passar(Dungeon.DT)
	certo.append(j.chama.acesa())
	for k in 90:
		j.chama.passar(Dungeon.DT)
	certo.append_array([not j.chama.acesa(), j.segunda() == &"escudo_ferro"])
	# fora da dungeon ele se apaga
	b.interagir(j)
	j._pular_pra(Vector3(20, Dungeon.CHAO, 20))
	for k in 40:
		j.chama.passar(Dungeon.DT)
	certo.append(not j.chama.acesa())
	t.limpar()
	return _deu(certo)

func test_so_o_braseiro_da_geleira_da_fogo() -> bool:
	t.montar(5)
	var b: MovelDeMasmorra = _braseiros()[0]
	b.interagir(t.j)
	var certo := [b.texto_acao() == "", not t.j.chama.acesa()]
	t.limpar()
	return _deu(certo)

func test_so_esse_fogo_derrete_e_nao_volta() -> bool:
	var certo := []
	for giro in 4:
		var d := t.montar(5, giro, {}, "gelada")
		certo.append(_paredes().size() == 3)
		var g: GeloDoVao = _paredes().filter(func(m: GeloDoVao) -> bool: return d.planta.portas[m.porta].de == Planta.ENTRADA)[0]
		var fecha := func() -> bool: return g.celulas().all(func(c: Vector3i) -> bool: return t.mundo.barra(c))
		_encostar(g)
		certo.append_array([fecha.call(), not t.salas_de(t.chao()).has(d.planta.portas[g.porta].ate)])
		# sem fogo, de tocha e de espada: nada, e a fala diz do que ele precisa
		t.j.inventario.slots[Inventario.SEGUNDA] = {"id": &"tocha", "n": 1}
		for k in 120:
			g.passar(Dungeon.DT)
		certo.append_array([g._p == 0.0, g.golpear(&"tocha", t.j).contains("dragão"), g.golpear(&"espada_ferro", t.j).contains("dragão"), g._p == 0.0])
		# com ele, de longe não; de perto sim, e o vão se abre
		t.j.chama.pegar()
		t.ir(t.dentro(Planta.ENTRADA))
		var longe: bool = g.encosta(t.j.corpo.position)
		_encostar(g)
		certo.append_array([not longe, g.encosta(t.j.corpo.position)])
		var celulas := g.celulas()
		for k in int(GeloDoVao.DERRETE_S * 60.0) + 2:
			if is_instance_valid(g):
				g.passar(Dungeon.DT)
		certo.append_array([celulas.all(func(c: Vector3i) -> bool: return not t.mundo.barra(c)), t.salas_de(t.chao()).has(_nome("corredor")), _paredes().size() == 2])
		# do save, ela continua derretida
		var salvo := t.salvo()
		t.limpar()
		t.montar(5, giro, salvo, "gelada")
		certo.append(_paredes().size() == 2)
		t.limpar()
	return _deu(certo)

func _nome(qual: String) -> int:
	return Dados.planta("gelada")["salas"].find_custom(func(s: Dictionary) -> bool: return s["nome"] == qual)

# De algum braseiro se chega andando em cada parede, com o fogo ainda aceso e com folga pra errar.
func test_o_fogo_chega_em_cada_parede() -> bool:
	var certo := []
	var d := t.montar(5, 0, {}, "gelada")
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	for g: GeloDoVao in _paredes():
		_encostar(g)
		var veio := Trilha.chao(t.mundo, Vector3i(t.j.corpo.position.floor()), int(ChamaViva.DURA_S * ANDA), 6000)
		var perto := INF
		for b in _braseiros():
			var onde: Variant = t.do_lado(veio, b.celula)
			if onde != null:
				perto = minf(perto, Trilha.ate(veio, onde).size())
		certo.append(perto / ANDA < ChamaViva.DURA_S * SOBRA)
		if not certo[-1]:
			push_error("a parede da porta %d fica a %.0f passos do braseiro mais perto" % [g.porta, perto])
	t.limpar()
	return _deu(certo)
