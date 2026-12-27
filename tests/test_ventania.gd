extends RefCounted
# O corredor do vento (tarefa L132): a onda apaga o fogo de quem está no caminho, o pilar protege, e quem espera a onda passar chega do outro lado com ele aceso.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const ANDA := 4.2        # m/s, o passo dele
const CORRE := 7.0

var t := Dungeon.new()
var v: Ventania
var g: GeloDoVao

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(semente := 5, giro := 0) -> void:
	t.montar(semente, giro, {}, "gelada")
	v = t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is Ventania)[0]
	g = t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is GeloDoVao and t.d.planta.portas[m.porta].ate == Planta.CENTRO)[0]
	t.ir(_na_porta())
	v.passar(Dungeon.DT)

# Do lado de cá da parede de gelo do fim.
func _na_porta() -> Vector3i:
	var p: Planta.Vao = t.d.planta.portas[g.porta]
	return t.d.no_mundo(p.onde - Vector3i(p.lado.x, 0, p.lado.y) * 2)

# O caminho do braseiro mais perto até a parede do fim.
func _caminho() -> Array[Vector3]:
	var veio := Trilha.chao(t.mundo, _na_porta(), 200, 6000)
	var melhor: Array[Vector3] = []
	for b: MovelDeMasmorra in t.d.vivas.moveis:
		var onde: Variant = t.do_lado(veio, b.celula) if b.tipo == "braseiro" else null
		if onde != null:
			var c := Trilha.ate(veio, onde)
			if melhor.is_empty() or c.size() < melhor.size():
				melhor = c
	melhor.reverse()
	return melhor

# Os abrigos entre o braseiro e a parede: atrás de cada pilar, um lugar.
func _abrigos(de: int) -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	var bons := v._longe.keys().filter(func(q: Vector3i) -> bool: return v._longe[q] < de - 2 and v._longe[q] > 6 and v.abrigado(Trilha.meio(q)) and not t.mundo.barra(q + Vector3i.UP))
	bons.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return v._longe[a] > v._longe[b])
	for q: Vector3i in bons:
		if lista.is_empty() or v._longe[lista[-1]] - v._longe[q] >= 6:
			lista.append(q)
	return lista

# Leva o fogo do braseiro à parede, com o vento soprando. esperto = de abrigo em abrigo: chega num, espera a onda que vem e só sai depois dela. O outro anda reto, sem olhar. Devolve se chegou com ele aceso.
func _levar(caminho: Array[Vector3], fase: float, esperto: bool) -> bool:
	v._hora = fase
	v._frente = -1.0
	v._antes.clear()
	var j := t.j
	var paradas: Array[Vector3i] = [Vector3i(caminho[0].floor())]
	if esperto:
		paradas.append_array(_abrigos(v._longe[paradas[0]]))
	paradas.append(Vector3i(caminho[-1].floor()))
	j._pular_pra(caminho[0])
	j.chama.pegar()
	for k in paradas.size() - 1:
		var trecho := Trilha.ate(Trilha.chao(t.mundo, paradas[k], 120, 6000), paradas[k + 1])
		trecho.push_front(Trilha.meio(paradas[k]))
		var dura := trecho.size() / CORRE
		# dá tempo até o próximo abrigo? Senão espera a onda passar; no braseiro, com o fogo renovado
		while esperto and (v._frente >= 0.0 and v._frente < v._longe[paradas[k]] or Ventania.CADA - v._hora + v._longe[paradas[k + 1]] / Ventania.CORRE < dura):
			_passo()
			if k == 0:
				j.chama.pegar()
			if not j.chama.acesa():
				return false
		var aqui := 0.0
		while aqui < trecho.size() - 1:
			j._pular_pra(trecho[int(aqui)].lerp(trecho[int(aqui) + 1], fposmod(aqui, 1.0)))
			aqui += (CORRE if esperto else ANDA) * Dungeon.DT
			_passo()
			if not j.chama.acesa():
				return false
		j._pular_pra(trecho[-1])
	return true

func _passo() -> void:
	v.passar(Dungeon.DT)
	t.j.chama.passar(Dungeon.DT)

func test_a_onda_apaga_e_o_pilar_protege() -> bool:
	_montar()
	var c := _caminho()
	var certo := [v._longe.size() > 300, c.size() > 34, c.size() < 60, _abrigos(v._longe[Vector3i(c[0].floor())]).size() >= 3]
	# parado no meio do caminho, no aberto: uma onda basta. Encostado atrás de um pilar: nenhuma
	var aberto := c.filter(func(p: Vector3) -> bool: return not v.abrigado(p))
	certo.append(aberto.size() > c.size() / 3)
	var protegidos: Array = v._longe.keys().filter(func(q: Vector3i) -> bool: return v.abrigado(Trilha.meio(q)))
	certo.append(protegidos.size() > 12)
	for onde: Vector3 in [aberto[aberto.size() / 2], Trilha.meio(protegidos[protegidos.size() / 2])]:
		v._hora = 0.0
		v._frente = -1.0
		v._antes.clear()
		t.j._pular_pra(onde)
		t.j.chama.pegar()
		for passo in int((Ventania.CADA * 2.0 + 1.0) * 60.0):
			v.passar(Dungeon.DT)
			if t.j.chama.acesa():
				t.j._pular_pra(onde)
		certo.append(t.j.chama.acesa() == (onde != aberto[aberto.size() / 2]))
		certo.append(t.j.status.vida == 100.0)
	t.limpar()
	return _deu(certo)

# Em qualquer hora do vento, quem se protege e corre depois da onda passa; quem só anda, quase nunca.
func test_quem_espera_a_onda_passa() -> bool:
	var certo := []
	for giro in 2:
		_montar(5 + giro, giro)
		var c := _caminho()
		var esperto := 0
		var distraido := 0
		for k in 14:
			esperto += int(_levar(c, k * 0.5, true))
			distraido += int(_levar(c, k * 0.5, false))
		certo.append_array([esperto == 14, distraido <= 4])
		if certo.has(false):
			push_error("de 14: esperto %d, distraído %d, caminho de %d" % [esperto, distraido, c.size()])
		t.limpar()
	return _deu(certo)

# Sem ninguém no corredor ele não sopra; e a onda não entra na sala do lado.
func test_so_sopra_com_gente_e_so_ali() -> bool:
	_montar()
	t.ir(t.dentro(Planta.ENTRADA))
	t.j.chama.pegar()
	for passo in 60 * 15:
		v.passar(Dungeon.DT)
	var certo := [t.j.chama.acesa(), v._frente < 0.0]
	for q: Vector3i in v._longe:
		certo.append(t.d.sala_em(Trilha.meio(q)) == v.sala)
	t.limpar()
	return _deu([not certo.has(false)])
