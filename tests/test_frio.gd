extends RefCounted
# O frio da serra (tarefa I4): tocha segura, fogo esquenta, casaco resolve.

func _sentir(s: Status, segundos: float, frio: bool, tocha := false, fogo := false, casaco := false) -> void:
	for i in int(segundos * 20):
		s.sentir(0.05, frio, tocha, fogo, casaco)

func test_dura_um_minuto_e_depois_machuca() -> bool:
	var s := Status.new()
	_sentir(s, 55.0, true)
	var certo := s.calor > 5.0 and s.calor < 12.0 and s.vida == 100.0
	_sentir(s, 6.0, true)
	certo = certo and s.calor == 0.0
	var antes := s.vida
	_sentir(s, 10.0, true)
	certo = certo and s.vida < antes - 15.0 and s.vida > antes - 30.0
	# desceu da neve: esquenta, e para de doer
	_sentir(s, 2.0, false)
	antes = s.vida
	_sentir(s, 10.0, false)
	certo = certo and s.calor == 100.0 and s.vida == antes
	s.free()
	return certo

func test_tocha_dobra_e_fogo_enche_mesmo_na_neve() -> bool:
	var s := Status.new()
	_sentir(s, 60.0, true, true)
	var certo := absf(s.calor - 50.0) < 2.0
	_sentir(s, 5.0, true, false, true)
	certo = certo and s.calor == 100.0
	s.free()
	return certo

func test_casaco_resolve() -> bool:
	var s := Status.new()
	s.calor = 20.0
	_sentir(s, 300.0, true, false, false, true)
	var certo := s.calor == 100.0 and s.vida == 100.0
	s.free()
	return certo

func test_save_guarda_o_calor_e_o_antigo_nasce_quente() -> bool:
	var s := Status.new()
	s.calor = 33.0
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.salvar()))
	var n := Status.new()
	n.carregar(d)
	var certo := n.calor == 33.0
	n.carregar({"vida": 50.0, "fome": 50.0})
	certo = certo and n.calor == 100.0
	s.free()
	n.free()
	return certo

# No jogo: só esfria lá em cima, na neve da serra.
func test_na_serra_de_verdade() -> bool:
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	var t := Terreno.da(777)
	var pico := 0
	var pe_da_serra := -1
	for i in t.topo.size():
		if t.topo[i] > t.topo[pico]:
			pico = i
		if pe_da_serra < 0 and t.bioma[i] == Terreno.Bioma.SERRA and t.topo[i] == Mundo.NIVEL_AGUA + 5:
			pe_da_serra = i
	var j := p.jogador
	var certo := true
	for caso: Array in [[pico, true], [pe_da_serra, false], [Mundo.MEIO + Mundo.MEIO * Mundo.TAM.x, false]]:
		var x: int = caso[0] % Mundo.TAM.x
		var z: int = caso[0] / Mundo.TAM.x
		j._pular_pra(Vector3(x + 0.5, Jogo.mundo.altura(x, z), z + 0.5))
		j.status.calor = 80.0
		for i in 30:
			await Engine.get_main_loop().process_frame
		if (j.status.calor < 80.0) != caso[1]:
			print("em ", j.corpo.position, " o calor foi pra ", j.status.calor)
			certo = false
	j._pular_pra(Vector3(pico % Mundo.TAM.x + 0.5, Jogo.mundo.altura(pico % Mundo.TAM.x, pico / Mundo.TAM.x), pico / Mundo.TAM.x + 0.5))
	for i in 5:
		await Engine.get_main_loop().process_frame
	certo = certo and p.barra._barra_calor.visible
	j.inventario.slots[Inventario.CASACO] = {"id": &"casaco", "n": 1}
	Eventos.inventario_mudou.emit()
	j.status.calor = 50.0
	for i in 30:
		await Engine.get_main_loop().process_frame
	certo = certo and j.status.calor > 50.0 and j.boneco.agasalho.visible
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return certo

func test_bicho_solta_pele_que_vira_casaco() -> bool:
	var total := {}
	for especie: String in Animal.ESPECIES:
		if not Animal.ESPECIES[especie].has("sorteia") and not especie in ["aranha", "sapo", "rei_da_mina", "morcego", "golem", "dragao", "aranha_rainha", "aranhinha", "slime_rei", "mimico", "cavaleiro"]:  # estes soltam outra coisa: test_goblin.gd, test_aranha.gd, test_sapo.gd, test_morcego.gd, test_golem.gd e, o rei da mina, test_depois_do_rei.gd; a rainha, test_arvore_viva.gd
			total[especie] = Animal.ESPECIES[especie].get("pele", 0)
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == "casaco")[0]
	var inv := Inventario.new()
	inv.adicionar(&"pele", 20)
	inv.adicionar(&"cipo", 20)
	return total.values().min() >= 1 and total["cervo"] == 2 and Craft.fabricar(receita, inv, []) and inv.contar(&"casaco") == 1
