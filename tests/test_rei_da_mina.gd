extends RefCounted
# O Rei da mina (tarefa W21): a ordem dos golpes, a lanterna que só abre depois deles, a trombada, a dinamite e a volta no trilho.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var t := Dungeon.new()
var rei: ReiDaMina

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# Na arena, trancado com ele. onde = a posição da pessoa, em células, contada do meio da sala.
func _arena(onde := Vector3i(0, 0, 9)) -> void:
	var d := t.montar(5, 0, {}, "mina")
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	_ir(onde)
	t.olhar()
	t.olhar()
	rei = d.vivas.salas[Planta.CHEFE].bichos[0]
	rei.atencao.fase = Atencao.Fase.BRAVO

func _ir(onde: Vector3i) -> void:
	var m := t.d.miolo(Planta.CHEFE)
	t.j._pular_pra(Vector3(m.get_center().x, m.position.y, m.get_center().z) + Vector3(onde))

func _passar(s: float, ate := Callable()) -> float:
	for k in int(s * 60.0):
		rei._physics_process(Dungeon.DT)
		for no in rei.get_parent().get_children():
			if no is Dinamite and not no.is_queued_for_deletion():
				no.passar(Dungeon.DT)
		if ate.is_valid() and ate.call():
			return k / 60.0
	return INF

func test_a_ordem_dos_golpes_e_a_lanterna_no_fim_de_cada_um() -> bool:
	_arena()
	var ordem := []
	var certo := []
	for vez in 4:
		certo.append(_passar(12.0, func() -> bool: return rei.ataque.fase == Ataque.Fase.AVISA) < INF)
		ordem.append(rei.golpe_atual)
		var vida := rei.vida
		rei.apanhar(10.0, t.j.corpo.position)
		certo.append(rei.vida == vida and not rei.ponto.aberto)
		t.j.status.vida = 100.0
		certo.append(_passar(12.0, func() -> bool: return rei.ponto.aberto) < INF)
		rei.apanhar(10.0, t.j.corpo.position)
		certo.append(rei.vida == vida - 10.0)
		if vez == 0:
			_ir(Vector3i(roundi(rei.corpo.position.x - t.d.miolo(1).get_center().x), 0, roundi(rei.corpo.position.z - t.d.miolo(1).get_center().z) - 2))
		certo.append(_passar(6.0, func() -> bool: return not rei.ponto.aberto) < INF)
	certo.append(ordem == ["disparada", "picaretada", "dinamite", "disparada"])
	t.limpar()
	return _deu(certo, str(ordem))

# Bateu de frente em pedra: a lanterna fica aberta mais tempo do que quando ele para sozinho.
func test_a_trombada_abre_por_mais_tempo() -> bool:
	_arena(Vector3i(0, 0, 9))
	rei.corpo.position = t.d.miolo(1).get_center() * Vector3(1, 0, 1) + Vector3(0, t.d.miolo(1).position.y, 6.0)
	rei._bater("disparada")
	_passar(8.0, func() -> bool: return rei.ponto.aberto)
	var trombou := rei.ponto.resta
	var certo := [rei.bateu]
	rei.ataque.largar()
	rei.ponto._fechar()
	rei.bateu = false
	rei.ataque.tonto = 0.0
	rei.ataque.golpe = rei.dados()["golpes"]["disparada"]
	rei.ponto._abrir()
	certo.append(trombou > rei.ponto.resta * 1.3)
	t.limpar()
	return _deu(certo)

# Passa por cima de quem fica na frente, uma vez só; quem saiu da linha não leva nada.
func test_a_disparada_atropela_so_quem_fica() -> bool:
	var certo := []
	for sai: bool in [false, true]:
		_arena(Vector3i(0, 0, 8))
		rei._bater("disparada")
		_passar(5.0, func() -> bool: return rei.ataque.preso())
		if sai:
			_ir(Vector3i(3, 0, 8))
		_passar(6.0, func() -> bool: return rei.ataque.fase == Ataque.Fase.DESCANSA)
		var tirou := 100.0 - t.j.status.vida
		certo.append(is_equal_approx(tirou, 0.0 if sai else rei.dados()["golpes"]["disparada"]["dano"]))
		t.limpar()
	return _deu(certo)

func test_a_dinamite() -> bool:
	var certo := []
	for longe: float in [0.0, 5.0]:
		_arena(Vector3i(0, 0, 9))
		rei._bater("dinamite")
		_passar(3.0, func() -> bool: return rei.ataque.fase == Ataque.Fase.BATE)
		_passar(0.3)
		_ir(Vector3i(int(longe), 0, 9))
		var chao := t.mundo.diferencas.size()
		certo.append(not rei.ponto.aberto and t.j.status.vida == 100.0)
		var abriu := _passar(4.0, func() -> bool: return rei.ponto.aberto)
		certo.append_array([abriu < INF, is_equal_approx(100.0 - t.j.status.vida, rei.dados()["golpes"]["dinamite"]["dano"] if longe == 0.0 else 0.0), t.mundo.diferencas.size() == chao])
		t.limpar()
	var golpe: Dictionary = Animal.ESPECIES["rei_da_mina"]["golpes"]["dinamite"]
	certo.append(golpe["bate"] > Dinamite.VOO_S + Dinamite.PAVIO_S)  # a lanterna só abre depois do estouro
	return _deu(certo)

# Da metade da vida em diante ele vai pro trilho, dá a volta inteira em cima dele, e acaba na outra ponta de lanterna aberta.
func test_a_volta_no_trilho() -> bool:
	_arena(Vector3i(0, 0, 0))
	rei.ponto.aberto = true
	rei.apanhar(rei.vida_cheia() * 0.55, t.j.corpo.position)
	rei.ponto.aberto = false
	var certo := [rei.furia, rei.proximo() == "volta"]
	certo.append(_passar(9.0, func() -> bool: return rei.golpe_atual == "volta" and rei.ataque.fase == Ataque.Fase.BATE) < INF)
	var linha := Recheio.trilho_de(t.d, Planta.CHEFE)
	var saiu := Vector3i(rei.corpo.position.floor())
	var fora := 0
	for k in 60 * 9:
		rei._physics_process(Dungeon.DT)
		t.j.status.vida = 100.0
		if rei.ataque.fase != Ataque.Fase.BATE:
			break
		fora += 0 if linha.has(Vector3i(rei.corpo.position.floor())) else 1
	var chegou := Vector3i(rei.corpo.position.floor())
	certo.append_array([fora < 6, rei.ponto.aberto, rei.bateu, (chegou - saiu).length() > 10.0, linha.get(chegou, "") in ["F", "="]])
	t.limpar()
	return _deu(certo, "fora %d" % fora)
