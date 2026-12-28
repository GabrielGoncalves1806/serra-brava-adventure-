extends RefCounted
# Fogo, lentidão e veneno (tarefa L145).

const DT := 1.0 / 60.0

var j: Jogador

func _diz(certo: Array) -> bool:
	var falhou := range(certo.size()).filter(func(i: int) -> bool: return not certo[i])
	if not falhou.is_empty():
		print("   falhou: ", falhou, " de ", certo)
	return falhou.is_empty()

func _novo() -> Status:
	var s := Status.new()
	s.fome = 50.0  # nem sara de barriga cheia, nem passa fome
	return s

func _corre(s: Status, quanto: float) -> void:
	for k in roundi(quanto / DT):
		s.passar(DT)

# Chão de lama com uma poça em x de 70 a 79; `bioma` em volta.
func _montar(bioma := Terreno.Bioma.PANTANO) -> void:
	var m := Mundo.new()
	m.biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	m.biomas.fill(bioma)
	for x in 128:
		for z in 128:
			for y in [30, 31, 32]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AGUA if y > 30 and x >= 70 and x < 80 else Mundo.Bloco.LAMA
	Jogo.mundo = m
	Jogo.pessoas.clear()
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	_por(50.5)

func _por(x: float) -> void:
	j._pular_pra(Vector3(x, 33, 64.5))
	j.corpo.mover(Vector3.ZERO, DT)

func _limpar() -> void:
	j.free()
	Jogo.jogador = null
	Jogo.mundo.free()

func test_fogo_queima_quatro_segundos_e_acaba() -> bool:
	var s := _novo()
	s.males.pegar(&"fogo")
	var certo := [s.males.tem(&"fogo"), is_equal_approx(s.males.falta(&"fogo"), 1.0)]
	_corre(s, 2.0)
	certo.append_array([absf(s.vida - 94.0) < 0.1, absf(s.males.falta(&"fogo") - 0.5) < 0.01])
	_corre(s, 6.0)
	certo.append_array([absf(s.vida - 88.0) < 0.2, not s.males.tem(&"fogo"), s.males.falta(&"fogo") == 0.0])
	s.vida = 2.0
	s.males.pegar(&"fogo")
	_corre(s, 4.0)
	certo.append(s.vida == 0.0)  # este mata
	s.free()
	return _diz(certo)

func test_pegar_de_novo_so_recomeca() -> bool:
	var s := _novo()
	for k in 5:
		s.males.pegar(&"fogo")
	_corre(s, 1.0)
	var certo := [absf(s.vida - 97.0) < 0.1]
	s.males.pegar(&"fogo")
	certo.append(s.males.falta(&"fogo") == 1.0)
	_corre(s, 5.0)
	certo.append(absf(s.vida - 85.0) < 0.2)
	s.passar(500.0)  # um passo enorme não cobra o que já acabou
	s.fome = 50.0
	s.vida = 100.0
	s.males.pegar(&"fogo")
	s.passar(60.0)
	certo.append(absf(s.vida - 88.0) < 0.2)
	s.free()
	return _diz(certo)

func test_veneno_nao_deixa_sarar_e_nunca_mata() -> bool:
	var s := _novo()
	s.fome = 100.0
	s.vida = 50.0
	s.males.pegar(&"veneno")
	_corre(s, 5.0)
	var certo := [absf(s.vida - 45.0) < 0.1]
	_corre(s, 5.1)
	certo.append_array([absf(s.vida - 40.0) < 0.2, not s.males.tem(&"veneno")])
	_corre(s, 1.0)
	certo.append(s.vida > 40.2)  # e aí volta a sarar
	s.vida = 8.0
	s.males.pegar(&"veneno")
	_corre(s, 9.0)
	certo.append(is_equal_approx(s.vida, 5.0))
	s.vida = 3.0  # quem já tem menos não ganha vida
	s.males.pegar(&"veneno")
	_corre(s, 5.0)
	certo.append(is_equal_approx(s.vida, 3.0))
	s.free()
	return _diz(certo)

func test_o_curativo_tira_o_veneno_e_a_ficha_diz() -> bool:
	var s := _novo()
	s.males.pegar(&"veneno")
	var certo := [s.comer(&"curativo") == "", not s.males.tem(&"veneno"), s.vida == 100.0]  # de vida cheia também serve
	s.vida = 40.0
	s.espera = 0.0
	s.males.pegar(&"veneno")
	s.males.pegar(&"fogo")
	certo.append_array([s.comer(&"remedio") == "", s.males.tem(&"veneno"), s.males.tem(&"fogo")])  # o remédio só cura
	s.espera = 0.0
	certo.append_array([s.comer(&"curativo") == "", not s.males.tem(&"veneno"), s.males.tem(&"fogo")])
	for frase: String in [Ficha.serve(&"curativo"), Ficha.curta(&"curativo")]:
		certo.append(frase.contains("veneno"))
	certo.append_array([Ficha.curta(&"curativo").length() <= 48, not Ficha.serve(&"remedio").contains("veneno")])
	s.free()
	return _diz(certo)

func test_vai_no_save_sem_dobrar_nem_travar() -> bool:
	var s := _novo()
	var certo := [not s.salvar().has("males")]  # sem nenhum, o save é o de antes
	s.males.pegar(&"fogo")
	s.males.pegar(&"gelo")
	_corre(s, 1.0)
	var outro := _novo()
	outro.males.pegar(&"veneno")
	for k in 3:  # sair e voltar várias vezes
		outro.carregar(JSON.parse_string(JSON.stringify(s.salvar())))
	certo.append_array([absf(outro.males.falta(&"fogo") - 0.75) < 0.01, absf(outro.males.falta(&"lento") - 2.0 / 3.0) < 0.01, outro.males.veio == &"gelo", not outro.males.tem(&"veneno")])
	_corre(outro, 4.0)
	certo.append_array([not outro.males.algum(), absf(outro.vida - 88.0) < 0.3])
	outro.carregar({"vida": 50.0, "males": {"fogo": 9999.0, "praga": 5.0, "veneno": -2.0}})  # save mexido
	certo.append_array([outro.males.falta(&"fogo") == 1.0, not outro.males.tem(&"veneno"), outro.males.resta.size() == 1])
	outro.carregar({"vida": 50.0})
	certo.append(not outro.males.algum())
	s.free()
	outro.free()
	return _diz(certo)

func test_dormir_e_desmaiar_limpam() -> bool:
	_montar()
	for qual: StringName in [&"fogo", &"veneno", &"gelo"]:
		j.status.males.pegar(qual)
	j.status.dormir(5.0)
	var certo := [not j.status.males.algum()]
	for qual: StringName in [&"fogo", &"veneno", &"gelo"]:
		j.status.males.pegar(qual)
	j.renascer()
	certo.append_array([not j.status.males.algum(), j.status.vida == 100.0])
	_limpar()
	return _diz(certo)

func test_so_a_agua_apaga_o_fogo() -> bool:
	_montar()
	j.status.males.pegar(&"fogo")
	j.rolamento._comecar(Vector3.LEFT)
	for k in 40:
		j._physics_process(DT)
	var certo := [j.status.males.tem(&"fogo")]
	_por(74.5)
	j.corpo.position.y = 31.2
	j._physics_process(DT)
	certo.append_array([j.corpo.na_agua(), not j.status.males.tem(&"fogo")])
	_limpar()
	return _diz(certo)

func test_lento_anda_menos_e_rolar_cansa_mais() -> bool:
	_montar()
	var custa := j.rolamento.custo()
	var certo := [j.status.males.anda() == 1.0]
	j.status.males.pegar(&"gelo")
	certo.append_array([j.status.males.anda() == 0.6, is_equal_approx(j.rolamento.custo(), custa * 1.5)])
	Input.action_press("mover_frente")
	var de := j.corpo.position
	for k in 60:
		j._physics_process(DT)
	var lento := j.corpo.position.distance_to(de)
	j.status.males.limpar()
	de = j.corpo.position
	for k in 60:
		j._physics_process(DT)
	Input.action_release("mover_frente")
	certo.append(absf(lento / j.corpo.position.distance_to(de) - 0.6) < 0.05)
	_limpar()
	return _diz(certo)

func test_a_teia_solta_batendo_e_leva_a_lentidao() -> bool:
	_montar()
	j.teia.grudar(1.9)
	var certo := [j.status.males.tem(&"lento"), j.status.males.veio == &"teia"]
	for k in 4:
		j.golpe.numero += 1
		j.teia.passar(DT)
	certo.append_array([not j.teia.preso(), not j.status.males.tem(&"lento")])
	j.teia.grudar(1.9)  # quem não bate: passada a teia, o pé ainda pesa um pouco
	for k in 120:
		j.teia.passar(DT)
		j.status.passar(DT)
	certo.append_array([not j.teia.preso(), j.status.males.tem(&"lento")])
	_limpar()
	return _diz(certo)

func test_a_lama_mole_e_so_na_beira_da_poca_do_pantano() -> bool:
	_montar()
	var certo := []
	for caso: Array in [[69.5, true], [66.5, false], [80.5, true]]:
		_por(caso[0])
		j.status.males.limpar()
		j._physics_process(DT)
		certo.append(j.status.males.tem(&"lento") == caso[1])
	_limpar()
	_montar(Terreno.Bioma.CAMPO)
	_por(69.5)
	j._physics_process(DT)
	certo.append(not j.status.males.tem(&"lento"))
	_limpar()
	return _diz(certo)

# Na ilha de verdade ela existe, e é só a beira: o pântano não vira um atoleiro.
func test_na_ilha_a_lama_mole_existe_e_e_pouca() -> bool:
	var certo := []
	for semente: int in [12345, 777]:
		var t := Terreno.da(semente)
		var m := Mundo.new()
		m.iniciar(Gerador.gerar(semente), {}, t.bioma)
		var chao := 0
		var mole := 0
		for x in range(1, Mundo.TAM.x - 1):
			for z in range(1, Mundo.TAM.z - 1):
				var y := t.topo[x + z * Mundo.TAM.x]
				if t.bioma[x + z * Mundo.TAM.x] == Terreno.Bioma.PANTANO and y > 0:
					chao += 1
					mole += int(Males.na_lama(m, Vector3(x + .5, y + 1, z + .5)))
		certo.append(mole > chao * 0.01 and mole < chao * 0.25)
		if not certo[-1]:
			print("   semente ", semente, ": ", mole, " de ", chao)
		m.free()
	return _diz(certo)

func test_o_gelo_passa_perto_do_fogo_e_a_teia_nao() -> bool:
	var s := _novo()
	s.males.pegar(&"gelo")
	s.males.esquentar()
	var certo := [not s.males.tem(&"lento")]
	s.males.pegar(&"teia")
	s.males.esquentar()
	certo.append(s.males.tem(&"lento"))
	s.free()
	return _diz(certo)

func test_quem_da_cada_um() -> bool:
	var da := {}
	for bicho: String in Animal.ESPECIES:
		var golpes: Dictionary = Animal.ESPECIES[bicho].get("golpes", {})
		for nome: String in golpes:
			if golpes[nome].has("mal"):
				da["%s %s" % [bicho, nome]] = golpes[nome]["mal"]
				if float(golpes[nome]["avisa"]) < 0.6:
					return false  # golpe que deixa marca se vê antes
	return _diz([da == {"rei_da_mina dinamite": "fogo", "dragao sopro": "fogo", "dragao cospe": "fogo", "dragao rabada": "gelo", "aranha queda": "veneno", "aranha bote": "veneno", "sapo lingua": "veneno"}])

func test_o_golpe_que_pega_deixa_e_o_escudo_livra() -> bool:
	_montar()
	var golpe := {"dano": 5.0, "mal": "veneno"}
	j.receber(golpe, j.corpo.position + Vector3.FORWARD)
	var certo := [j.status.males.tem(&"veneno")]
	j.status.males.limpar()
	j.receber({"dano": 5.0}, j.corpo.position + Vector3.FORWARD)
	certo.append(not j.status.males.algum())
	j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_madeira", "n": 1}
	j.camera_rig._yaw = 0.0
	j.escudo.erguido = true
	j.escudo._ha = 5.0
	certo.append_array([j.receber(golpe, j.corpo.position + Vector3.FORWARD) == Escudo.Defesa.SEGUROU, not j.status.males.algum()])
	_limpar()
	return _diz(certo)
