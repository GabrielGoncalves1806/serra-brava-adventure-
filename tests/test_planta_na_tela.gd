extends RefCounted
# As chaves na tela e a dungeon no minimapa (tarefa W15): só lá dentro, e só o que a pessoa já viu.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func test_so_aparece_la_dentro() -> bool:
	var d := t.montar(3)
	Jogo.caidos = Caidos.new()
	Jogo.caidos.montar(t.mundo)
	Jogo.mapa = Mapa.new()
	var mini := Minimapa.new(t.j)
	var chaves := ChavesNaTela.new(t.j)
	var certo := []
	t.ir(t.dentro(Planta.ENTRADA))
	mini._process(0.1)
	chaves._process(0.1)
	certo.append_array([PlantaNaTela.de(t.j) == d, mini._planta.visible, not mini._folha.visible, chaves.visible])
	# no vão de uma porta e no meio da escada também é lá dentro
	t.j._pular_pra(Trilha.meio(d.no_mundo(Alvenaria.centro_do_vao(d.planta.portas[0]))))
	certo.append(PlantaNaTela.de(t.j) == d)
	t.j._pular_pra(Trilha.meio(d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, 6, 5))))
	certo.append(PlantaNaTela.de(t.j) == d)
	t.j._pular_pra(Trilha.meio(d.porta_de_fora() + Vector3i(6, 0, 6)))
	mini._process(0.1)
	chaves._process(0.1)
	certo.append_array([PlantaNaTela.de(t.j) == null, not mini._planta.visible, mini._folha.visible, not chaves.visible])
	mini.free()
	chaves.free()
	Jogo.mapa.free()
	Jogo.mapa = null
	Jogo.caidos.free()
	Jogo.caidos = null
	t.limpar()
	return _deu(certo)

func test_conta_as_chaves_e_as_salas_vistas() -> bool:
	var d := t.montar(3)
	var chaves := ChavesNaTela.new(t.j)
	var certo := [d.estado.vistas.keys() == [Planta.ENTRADA]]
	chaves._process(0.1)
	certo.append_array([chaves._chaves == 0, not chaves._mestra])
	t.ir(t.dentro(Planta.CENTRO))
	certo.append(d.estado.vistas.size() == 2 and not d.estado.vistas.has(Planta.CHEFE))
	for s in d.planta.salas.size():
		if d.planta.salas[s].guarda != "":
			d.estado.pegos[s] = true
	chaves._process(0.1)
	certo.append_array([chaves._chaves == int(d.dados()["chaves"]), chaves._mestra, chaves._pula > 0.0])
	chaves.free()
	t.limpar()
	return _deu(certo)

# Norte pra cima e na mesma escala do resto: o que está a leste fica à direita, e a sala sai do tamanho dela.
func test_o_desenho_bate_com_o_mundo() -> bool:
	var certo := []
	for giro in 4:
		var d := t.montar(3, giro)
		var na_tela := PlantaNaTela.new()
		na_tela.size = Vector2(176, 176)
		na_tela.olhar(d, t.j)
		var aqui := t.j.corpo.position
		certo.append(na_tela.na_tela(aqui).distance_to(na_tela.size / 2.0) < 0.01)
		certo.append(na_tela.na_tela(aqui + Vector3(10, 0, 0)).x > 88.0 and na_tela.na_tela(aqui + Vector3(0, 0, -10)).y < 88.0)
		var r := na_tela._caixa(d.miolo(Planta.CENTRO))
		certo.append(absf(r.size.x - 25.0 * 176.0 / PlantaNaTela.METROS) < 0.1 and absf(r.size.x - r.size.y) < 0.1)
		na_tela.free()
		t.limpar()
	return _deu(certo)
