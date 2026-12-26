extends RefCounted
# Dormir passa o tempo de uma vez pra tudo (tarefa L69).

const ALTO := 58  # no céu, longe de tudo

func _abrir(tempo: float) -> Principal:
	Jogo.semente = 777
	Jogo.tempo = tempo
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, p.jogador.status, Jogo.fauna, Jogo.mapa, Jogo.fabrica, Jogo.covil, Jogo.tocas, Jogo.drops, Jogo.sono, Jogo.pomar, p.objetos]:
		no.set_process(false)
		no.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _diz(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

# Baú, quatro esteiras e uma fornalha a lenha, com um gerador do lado; e uma serraria no mesmo fio.
func _montar_fabrica() -> Array:
	var c := Jogo.construcao
	c.colocar(&"bau", Vector3i(100, ALTO, 100), 0)
	for z in range(101, 105):
		c.colocar(&"esteira", Vector3i(100, ALTO, z), 0)
	c.colocar(&"fornalha", Vector3i(100, ALTO, 105), 0)
	c.colocar(&"gerador", Vector3i(101, ALTO, 101), 0)
	c.colocar(&"serraria", Vector3i(98, ALTO, 103), 0)
	var f := Jogo.fabrica
	var bau: Bau = f.peca(c.em(Vector3i(100, ALTO, 100)))
	var forno: Maquina = f.peca(c.em(Vector3i(100, ALTO, 105)))
	var serra: Maquina = f.peca(c.em(Vector3i(98, ALTO, 103)))
	bau.inserir(&"cobre", 90)
	forno.inserir(&"carvao", 10, &"fogo")
	serra.inserir(&"madeira", 21)
	f.peca(c.em(Vector3i(101, ALTO, 101))).inserir(&"madeira", 10)
	return [bau, forno, serra]

func _produziu(pecas: Array) -> Array:
	return [pecas[0].conteudo().get(&"cobre", 0), pecas[1].saida.get(&"lingote_cobre", 0), pecas[2].saida.get(&"tabua", 0)]

func test_a_fabrica_entrega_o_mesmo() -> bool:
	var deu := []
	for dormindo: bool in [false, true]:
		var p := _abrir(160.0)
		var pecas := _montar_fabrica()
		if dormindo:
			Jogo.sono.adiantar(75.0)
		else:
			for k in 75 * 60:
				Jogo.fabrica.passo(1.0 / 60.0)
		deu.append(_produziu(pecas))
		_fechar(p)
	var certo := [deu[0][1] >= 10, deu[0][2] >= 30]
	for k in 3:
		certo.append(absi(deu[0][k] - deu[1][k]) <= [5, 1, 5][k])
	if certo.has(false):
		print("   acordado ", deu[0], ", dormindo ", deu[1])
	return _diz(certo)

func test_horta_muda_e_arbusto_andam() -> bool:
	var p := _abrir(160.0)
	var c := Jogo.construcao
	c.colocar(&"canteiro", Vector3i(100, ALTO, 100), 0)
	var canteiro := c.em(Vector3i(100, ALTO, 100))
	canteiro.plantar("batata", Jogo.tempo)
	Jogo.pomar.plantar(&"muda_arbusto", Vector3i(110, ALTO, 100))
	Jogo.tempo += 220.0  # a muda vira meia aos 288 s
	Jogo.pomar.crescer()
	var antes := Jogo.pomar.em(Vector3i(110, ALTO, 100)).tipo
	canteiro.plantar("batata", Jogo.tempo)
	Jogo.sono.adiantar(75.0)
	Jogo.pomar.crescer()
	var certo := [is_equal_approx(Jogo.tempo, 455.0), canteiro.crescimento() >= 1.0, antes == "muda_arbusto", Jogo.pomar.em(Vector3i(110, ALTO, 100)).tipo == "meia_arbusto"]
	_fechar(p)
	return _diz(certo)

func test_ogro_e_bando_voltam_no_dia_certo() -> bool:
	var p := _abrir(160.0)
	Jogo.covil.volta_em = 220.0
	var t := Jogo.tocas.lista[0]
	t.vivos = 0
	t.volta_em = 1000.0
	var certo := [not Jogo.covil.em_casa()]
	Jogo.sono.adiantar(75.0)
	certo.append_array([Jogo.covil.em_casa(), Jogo.tempo < t.volta_em])
	_fechar(p)
	return _diz(certo)

func test_ogro_ferido_sara() -> bool:
	var p := _abrir(160.0)
	var o: Ogro = Jogo.fauna.criar("ogro", Vector3(100.5, ALTO, 100.5))
	o.set_physics_process(false)
	Jogo.covil.ogro = o
	o.vida = 100.0
	Jogo.sono.adiantar(75.0)
	var certo := [o.vida == o.vida_cheia()]
	_fechar(p)
	return _diz(certo)

func test_carne_estraga_e_o_resto_fica() -> bool:
	var p := _abrir(160.0)
	for id: StringName in [&"carne", &"madeira"]:
		Jogo.drops.soltar(id, 2, Vector3(100, ALTO, 100)).set_physics_process(false)
	Jogo.sono.adiantar(75.0)
	var no_chao := Jogo.drops.lista().size()
	for vez in 4:
		Jogo.sono.adiantar(75.0)
	var sobrou := Jogo.drops.lista()
	var certo := [no_chao == 2, sobrou.size() == 1 and sobrou[0].id == &"madeira"]
	_fechar(p)
	return _diz(certo)

func test_lobo_da_noite_foi_embora() -> bool:
	var p := _abrir(200.0)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	Jogo.fauna.criar("coelho", Vector3(128.5, 40, 128.5))
	Jogo.fauna.criar("lobo", Vector3(130.5, 40, 128.5))
	var certo := [Jogo.mundo.bioma(Vector3(130.5, 40, 128.5)) == Terreno.Bioma.CAMPO, Jogo.fauna.bichos.size() == 2]
	Jogo.sono.adiantar(10.0)
	Jogo.fauna.amanhecer()
	certo.append(Jogo.fauna.bichos.size() == 2)  # ainda é noite
	Jogo.sono.adiantar(40.0)
	Jogo.fauna.amanhecer()
	certo.append(Jogo.fauna.bichos.size() == 1 and Jogo.fauna.bichos[0].especie == "coelho")
	_fechar(p)
	return _diz(certo)

func test_fome_cai_e_vida_volta() -> bool:
	var s := Status.new()
	s.vida = 40.0
	s.fome = 80.0
	s.calor = 10.0
	s.dormir(80.0)
	var certo := [s.vida > 55.0 and s.vida < 90.0, absf(s.fome - 62.4) < 0.1, s.calor == 100.0]
	s.fome = 6.0
	s.vida = 40.0
	s.dormir(80.0)
	certo.append_array([s.fome > 0.0, s.vida >= 40.0])
	s.fome = 0.0  # já estava com fome: dormir não mata nem alimenta
	s.vida = 5.0
	s.dormir(80.0)
	certo.append_array([s.fome == 0.0, s.vida == 5.0])
	s.free()
	return _diz(certo)
