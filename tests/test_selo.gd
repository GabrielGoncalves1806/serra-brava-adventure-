extends RefCounted
# Pedra selada (tarefa W13): até o chefe daquela dungeon cair, nada dela se quebra, se cobre nem se molha, por dentro, por fora ou por baixo.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _dela(d: Masmorra) -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for x in range(int(d.caixa.position.x), int(d.caixa.end.x)):
		for y in range(int(d.caixa.position.y), int(d.caixa.end.y)):
			for z in range(int(d.caixa.position.z), int(d.caixa.end.z)):
				if d.dela(Vector3i(x, y, z)):
					lista.append(Vector3i(x, y, z))
	return lista

func _quebrar(c: Vector3i, item: StringName) -> String:
	return t.j.acoes._aplicar_pedido({"tipo": &"quebrar", "celula": c, "face": Vector3i.UP, "item": item, "quem": t.j})

# Todo bloco e todo vazio dela, um por um: a melhor picareta não tira, e nenhum bloco nem móvel entra.
func test_nada_cede_por_dentro() -> bool:
	var picareta := &""
	for id: String in Dados.itens:
		if Dados.item(id).get("tool") == "pick" and Dados.item(id)["tier"] > Dados.item(picareta).get("tier", -1):
			picareta = StringName(id)
	for semente: int in [3, 41]:  # a varredura larga se faz fora da trava
		var d := t.montar(semente, semente % 4)
		var antes := t.mundo.blocos.duplicate()
		var certo := [picareta != &""]
		var solidos := 0
		var vazios := 0
		for c in _dela(d):
			if t.mundo.solido(c):
				solidos += 1
				for golpe in 14 if solidos % 40 == 0 else 1:
					if _quebrar(c, picareta) == "":
						certo.append(false)
				if t.j.acoes.rachado() > 0.0:
					certo.append(false)
			else:
				vazios += 1
				if t.j.acoes.cabe(c, Mundo.Bloco.PEDRA, t.j) == "":
					certo.append(false)
				if vazios % 7 == 0:
					for id: StringName in [&"tocha", &"cama", &"fogueira", &"bau", &"cerca", &"porta", &"poste", &"canteiro"]:
						if Jogo.construcao.pode_colocar(id, c, 0) == "":
							certo.append(false)
					for dir in range(4, 8):
						if Jogo.construcao.pode_colocar(&"tocha", c, dir) == "":
							certo.append(false)
		certo.append_array([solidos > 10000, vazios > 3000, t.mundo.blocos == antes, t.mundo.diferencas.is_empty(), Jogo.construcao.todas().is_empty()])
		t.limpar()
		if not _deu(certo.slice(0, 12), "semente %d" % semente):
			return false
	return true

# Cavaram tudo em volta, por cima e por baixo: a casca fica inteira, e lá dentro ninguém entra.
func test_por_fora_e_por_baixo_tambem_nao() -> bool:
	var d := t.montar(3, 1)
	var dela := {}
	for c in _dela(d):
		dela[c] = true
	var fora := {}
	for c: Vector3i in dela:
		for k in 27:  # também nas quinas, pra virar um túnel só, em volta de tudo
			var l := Vector3i(k % 3, k / 3 % 3, k / 9) - Vector3i.ONE
			if not dela.has(c + l) and t.mundo.solido(c + l) and c.y < Dungeon.CHAO - 8:
				fora[c + l] = true
	var quebrou := 0
	for c: Vector3i in fora:
		for golpe in 12:
			_quebrar(c, &"picareta4")
		quebrou += 1 if not t.mundo.solido(c) else 0
	var certo := [fora.size() > 2000, quebrou == fora.size()]
	# do buraco, tenta furar a casca de novo, e anda pelo ar até onde der
	var de: Vector3i = fora.keys()[0]
	var visto := {de: true}
	var fila: Array[Vector3i] = [de]
	while not fila.is_empty():
		var c: Vector3i = fila.pop_back()
		for l: Vector3i in [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			if dela.has(c + l) and t.mundo.solido(c + l):
				_quebrar(c + l, &"picareta4")
			if not visto.has(c + l) and not t.mundo.solido(c + l) and d.caixa.grow(2).has_point(Vector3(c + l)):
				visto[c + l] = true
				fila.append(c + l)
	var entrou := visto.keys().filter(func(c: Vector3i) -> bool: return dela.has(c))
	if not entrou.is_empty():
		push_error("andou por %d, entrou em %d: %s" % [visto.size(), entrou.size(), entrou.slice(0, 5)])
	certo.append(visto.size() > 2000 and entrou.is_empty())
	t.limpar()
	return _deu(certo)

func test_nao_inunda() -> bool:
	var d := t.montar(3)
	var agua := Agua.new()
	agua.montar(t.mundo)
	var topo := d.porta_de_fora()
	var frente := Lote.girar(Vector3i(0, 0, -1), d.giro)
	for x in range(-3, 4):  # um lago inteiro na boca da escada, e uma fonte no ar em cima dela
		t.mundo.definir_bloco(topo + Vector3i(x, 0, 1), Mundo.Bloco.AGUA)
	t.mundo.definir_bloco(topo + frente * 3 + Vector3i(0, 5, 0), Mundo.Bloco.AGUA)
	for passo in 120:
		agua.passo()
	var molhou := _dela(d).filter(func(c: Vector3i) -> bool: return t.mundo.bloco(c) == Mundo.Bloco.AGUA)
	var correu := t.mundo.agua(topo + Vector3i(0, 0, 2)) > 0 or t.mundo.agua(topo + Vector3i(4, 0, 1)) > 0
	agua.free()
	t.limpar()
	return _deu([molhou.is_empty(), correu])

# Duas dungeons: cai o chefe de uma, e só a pedra dela se solta. A sala do chefe, nunca.
func test_o_selo_cai_com_o_chefe_certo() -> bool:
	t.montar(3)
	Jogo.masmorras.lista[0].free()
	Jogo.masmorras.lista.clear()
	var a := Jogo.masmorras.por(Planta.gerar("prova", 3), {"canto": Vector3i(60, Dungeon.PE, 110), "giro": 0, "desce": 25})
	var b := Jogo.masmorras.por(Planta.gerar("prova", 4), {"canto": Vector3i(190, Dungeon.PE, 110), "giro": 0, "desce": 25})
	a.estado.vitorias = 1
	var parede := func(d: Masmorra, sala: int) -> Vector3i: return Vector3i(d.miolo(sala).position) + Vector3i(-1, 1, 1)
	var certo := []
	for passo in 12:
		_quebrar(parede.call(a, Planta.ENTRADA), &"picareta4")
		_quebrar(parede.call(a, Planta.CHEFE), &"picareta4")
		_quebrar(parede.call(b, Planta.ENTRADA), &"picareta4")
	certo.append_array([not t.mundo.solido(parede.call(a, Planta.ENTRADA)), t.mundo.solido(parede.call(a, Planta.CHEFE)), t.mundo.solido(parede.call(b, Planta.ENTRADA))])
	var chao := func(d: Masmorra, sala: int) -> Vector3i: return Vector3i(d.miolo(sala).position) + Vector3i(2, 0, 2)
	certo.append(t.j.acoes.cabe(chao.call(a, Planta.ENTRADA), Mundo.Bloco.TABUA, t.j) == "")
	certo.append(Jogo.construcao.pode_colocar(&"cama", chao.call(a, Planta.CENTRO), 0) == "")
	certo.append(t.j.acoes.cabe(chao.call(a, Planta.CHEFE), Mundo.Bloco.TABUA, t.j) != "")
	certo.append(Jogo.construcao.pode_colocar(&"cama", chao.call(b, Planta.CENTRO), 0) != "")
	certo.append(a.vivas.portas.values().all(func(p: PortaDeMasmorra) -> bool: return not p.fechada()) and b.vivas.portas.values().any(func(p: PortaDeMasmorra) -> bool: return p.fechada()))
	t.limpar()
	return _deu(certo)

# Quem tenta com a mão, de verdade, ouve o motivo, e o bloco não racha.
func test_quem_tenta_fica_sabendo() -> bool:
	var d := t.montar(3)
	var m := d.miolo(Planta.ENTRADA)
	var parede := Vector3i(m.position) + Vector3i(-1, 1, 2)
	t.ir(Vector3i(m.position) + Vector3i(0, 0, 2))
	t.j.inventario.slots[0] = {"id": &"picareta4", "n": 1}
	t.j.inventario.slots[1] = {"id": &"pedra", "n": 9}
	t.j.selecionar(0)
	var alvo := {"bloco": parede, "normal": Vector3i.RIGHT, "objeto": null}
	var certo := [t.j.acoes.golpear(alvo, t.j) == Selo.AVISO, t.j.acoes.rachado() == 0.0]
	t.j.selecionar(1)
	alvo = {"bloco": Vector3i(m.position) + Vector3i(3, -1, 3), "normal": Vector3i.UP, "objeto": null}
	certo.append_array([t.j.acoes.colocar(alvo, t.j) == Selo.AVISO, t.j.inventario.contar(&"pedra") == 9])
	d.estado.vitorias = 1
	certo.append_array([t.j.acoes.colocar(alvo, t.j) == "", t.j.inventario.contar(&"pedra") == 8])
	t.limpar()
	return _deu(certo)
