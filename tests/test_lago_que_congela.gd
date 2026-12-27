extends RefCounted
# O lago que congela (tarefa L133): a nado não se chega na outra margem, o gelo dá tempo a quem vai andando, quem cai volta pela rampa, e lá do outro lado se congela de vez.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const ANDA := 4.2

var t := Dungeon.new()
var de_ca: LagoQueCongela
var de_la: LagoQueCongela

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(giro := 0, salvo := {}) -> void:
	t.montar(5, giro, salvo, "gelada")
	for m: MovelDeMasmorra in t.d.vivas.moveis:
		if m is LagoQueCongela:
			if m.tipo == "alavanca_de_la":
				de_la = m
			else:
				de_ca = m
	t.ir(t.do_lado(_margem(), de_ca.celula))

func _margem() -> Dictionary:
	var porta: Planta.Vao = t.d.planta.portas[t.d.planta.portas.find_custom(func(p: Planta.Vao) -> bool: return p.ate == de_ca.sala)]
	return Trilha.chao(t.mundo, t.d.no_mundo(porta.onde + Vector3i(porta.lado.x, 0, porta.lado.y) * 2), 60, 3000)

func _passa(s: float) -> void:
	for k in int(s * 60.0):
		de_ca.passar(Dungeon.DT)

# Os pilares, um por passo do caminho, da margem de cá à de lá.
func _pedras() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for k in de_ca._celulas.size():
		if lista.is_empty() or de_ca._longe[k] > de_ca._longe[de_ca._qual[lista[-1]]]:
			lista.append(de_ca._celulas[k])
	return lista

func test_so_pelo_gelo_se_chega() -> bool:
	var certo := []
	for giro in 2:
		_montar(giro)
		certo.append_array([de_ca._celulas.size() > 40, _pedras().size() >= 18, t.do_lado(_margem(), de_la.celula) == null, de_ca.texto_acao() == "Soltar o frio"])
		de_ca.interagir(t.j)
		_passa(2.0)   # o começo está em pé, e já se anda por cima da água
		certo.append(_margem().has(_pedras()[4] + Vector3i.UP))
		_passa(14.0)
		certo.append_array([t.do_lado(_margem(), de_la.celula) == null, de_ca._t < 0.0])
		t.limpar()
	return _deu(certo)

# Correndo e pulando da beirada de cá, em qualquer direção, ninguém cai na ilha.
func test_nem_pulando_se_passa() -> bool:
	_montar()
	var chao := _margem()
	var certo := []
	var corpo := t.j.corpo
	for c: Vector3i in chao:
		if c.y != de_ca.celula.y or not Trilha.LADOS.any(func(l: Vector3i) -> bool: return not t.mundo.barra(c + l) and not chao.has(c + l)):
			continue
		var pra := (Trilha.meio(de_la.celula) - Trilha.meio(c)) * Vector3(1, 0, 1)
		if pra.length() > 16.0:
			continue
		t.j._pular_pra(Trilha.meio(c) - pra.normalized() * 1.5)
		var pulou := false
		for k in 150:
			if not pulou and (corpo.position - Trilha.meio(c)).dot(pra.normalized()) > 0.35:
				corpo.pular()
				pulou = true
			corpo.mover(pra.normalized() * 7.0, Dungeon.DT)
		certo.append(corpo.position.y < de_ca.celula.y - 1.0 or corpo.position.distance_to(Trilha.meio(de_la.celula)) > 4.5)
	t.limpar()
	return _deu([certo.size() > 8, not certo.has(false)], "%d de %d passaram" % [certo.count(false), certo.size()])

# Quem vai andando passa, mesmo demorando um pouco pra sair; quem fica olhando cai na água.
func test_o_gelo_da_tempo_a_quem_anda() -> bool:
	_montar()
	var certo := []
	var pedras := _pedras()
	for caso: Array in [[0.4, ANDA, true], [1.2, ANDA, true], [0.4, 1.8, false], [6.5, ANDA, false]]:
		_passa(20.0)
		de_ca.interagir(t.j)
		_passa(caso[0])
		var caiu := false
		for k in pedras.size():
			_passa(1.0 / caso[1])
			caiu = caiu or not t.mundo.barra(pedras[k])
		certo.append(caiu != caso[2])
	t.limpar()
	return _deu(certo, "%d pedras" % pedras.size())

# Com o corpo de verdade: na água, empurrando e pulando contra a outra margem, não sobe; contra a rampa, sobe.
func test_a_nado_so_se_sai_pela_rampa() -> bool:
	_montar()
	var certo := []
	var corpo := t.j.corpo
	var agua := func(c: Vector3i) -> bool: return t.mundo.bloco(c) == Mundo.Bloco.AGUA
	var de_ca_chao := _margem()
	var fundo: int = de_ca.celula.y - 5
	var encosta := {}   # "la" / "rampa" -> [água, pra onde]
	for x in range(int(t.d.miolo(de_ca.sala).position.x), int(t.d.miolo(de_ca.sala).end.x)):
		for z in range(int(t.d.miolo(de_ca.sala).position.z), int(t.d.miolo(de_ca.sala).end.z)):
			var c := Vector3i(x, fundo + 1, z)
			if not agua.call(c):
				continue
			for l in Trilha.LADOS:
				var margem := Vector3i(x + l.x, de_ca.celula.y, z + l.z)
				if not t.mundo.barra(margem) and t.mundo.barra(margem + Vector3i.DOWN) and not de_ca._qual.has(margem + Vector3i.DOWN) and not de_ca_chao.has(margem):
					encosta.get_or_add("la", []).append([c, l])
				if de_ca_chao.has(Vector3i(x + l.x, fundo + 2, z + l.z)):
					encosta.get_or_add("rampa", []).append([c, l])
	certo.append_array([encosta.get("la", []).size() > 6, not encosta.get("rampa", []).is_empty()])
	for onde: String in encosta:
		for par: Array in encosta[onde]:
			t.j._pular_pra(Trilha.meio(par[0]))
			var pisou := false
			var subiu := 0.0
			for k in 200:
				corpo.pular()
				corpo.mover(Vector3(par[1]) * ANDA, Dungeon.DT)
				pisou = pisou or corpo.no_chao and corpo.position.y >= fundo + 2
				subiu = maxf(subiu, corpo.position.y - fundo)
			certo.append(subiu < 4.5 if onde == "la" else pisou)   # a margem está a 5 do fundo
	t.limpar()
	return _deu([not certo.has(false)], "%d de %d errados; %s" % [certo.count(false), certo.size(), encosta.keys()])

func test_do_outro_lado_congela_de_vez() -> bool:
	_montar()
	var certo := [not t.d.estado.feitas.has(de_ca.sala), t.d.vivas.salas[de_ca.sala].chave == null]
	de_ca.interagir(t.j)
	_passa(1.0)
	de_la.interagir(t.j)
	certo.append_array([t.d.estado.feitas.has(de_ca.sala), t.d.vivas.salas[de_ca.sala].chave != null, de_ca.texto_acao() == "", de_la.texto_acao() == ""])
	_passa(30.0)
	certo.append(t.do_lado(_margem(), de_la.celula) != null)
	var salvo := t.salvo()
	t.limpar()
	_montar(0, salvo)
	certo.append(t.do_lado(_margem(), de_la.celula) != null)
	t.limpar()
	return _deu(certo)
