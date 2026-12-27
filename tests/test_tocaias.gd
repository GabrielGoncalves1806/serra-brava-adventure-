extends RefCounted
# Onde as aranhas moram (tarefa L117). Ilha de verdade, com a partida inteira montada.

const DT := 1.0 / 60.0

var p: Principal
var t: Tocaias

func _montar(semente := 12345) -> void:
	Jogo.semente = semente
	Jogo.tempo = 60.0
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	p.objetos.terminar()
	Jogo.fauna.set_physics_process(false)
	Jogo.tocas.set_physics_process(false)
	Jogo.covil.set_physics_process(false)
	_esvaziar()
	t = Jogo.fauna.tocaias

func _esvaziar() -> void:
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _lugares(especie: String) -> Array[Vector3]:
	var achados: Array[Vector3] = []
	for x in ceili(256.0 / Tocaias.QUADRA):
		for z in ceili(256.0 / Tocaias.QUADRA):
			var onde := t.lugar(especie, Vector2i(x, z))
			if onde != Vector3.INF:
				achados.append(onde)
	return achados

func _por_a_pessoa(perto_de: Vector3, longe: float) -> void:
	for k in 32:
		var onde := perto_de + Vector3(longe, 0, 0).rotated(Vector3.UP, k * TAU / 32)
		if Mundo.dentro(Vector3i(onde.floor())) and Jogo.mundo.bioma(onde) != Terreno.Bioma.MAR:
			Jogo.jogador._pular_pra(Vector3(onde.x, Jogo.mundo.altura(floori(onde.x), floori(onde.z)), onde.z))
			# de costas: ninguém nasce à vista
			Jogo.jogador.camera_rig._yaw = atan2(perto_de.x - onde.x, perto_de.z - onde.z)
			if not Jogo.fauna.a_vista(perto_de + Vector3.UP * 1.5):
				return

func _vivas(especie: String) -> Array:
	return Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == especie)

func _passar(segundos: float) -> void:
	for i in int(segundos / 0.5):
		t.passo(0.5)

func test_moram_na_mata_longe_do_comeco_e_sempre_nas_mesmas_arvores() -> bool:
	var certo := true
	for semente: int in [12345, 777]:
		_montar(semente)
		var onde := _lugares("aranha")
		if onde.size() < 4 or onde.size() > 24:
			print("ilha ", semente, ": ", onde.size(), " árvores com aranha")
			certo = false
		for a in onde:
			certo = certo and Jogo.mundo.bioma(a) == Terreno.Bioma.MATA and p.objetos.copa_em(Vector3i(a.floor())) == "arvore_mata" and Fauna._distancia(a, Vector3(Mundo.MEIO, 0, Mundo.MEIO)) > Terreno.BORDA
		_limpar()
		_montar(semente)
		if _lugares("aranha") != onde:
			print("ilha ", semente, ": mudaram de árvore")
			certo = false
		_limpar()
	return certo

func test_esta_la_quando_se_chega_e_some_quando_se_vai() -> bool:
	_montar()
	var casa := _lugares("aranha")[0]
	_por_a_pessoa(casa, 25.0)
	_passar(5.0)
	var certo := _vivas("aranha").size() >= 1 and _vivas("aranha").size() <= Ilhas.mora("aranha", casa)
	for a: Aranha in _vivas("aranha"):
		var longe := Fauna._distancia(a.pe, Jogo.jogador.corpo.position)
		certo = certo and a.escondida() and longe >= Tocaias.NASCE[0] and longe <= Tocaias.NASCE[1]
	if not certo:
		print(_vivas("aranha").size(), " aranhas")
	Jogo.jogador._pular_pra(Jogo.mundo.comeco())
	for a: Animal in _vivas("aranha"):
		a.corpo.position += Vector3(300, 0, 0)
	Jogo.fauna._nasce_em = 999.0
	Jogo.fauna._matilha_em = 999.0
	Jogo.fauna._physics_process(DT)
	certo = certo and _vivas("aranha").is_empty()
	_limpar()
	return certo

func test_vencida_da_sossego_por_uns_dias() -> bool:
	_montar()
	var casa := _lugares("aranha")[0]
	_por_a_pessoa(casa, 22.0)
	t._nascer("aranha", casa, Tocaias.quadra(casa))
	var a: Animal = _vivas("aranha")[0]
	a.apanhar(99.0, Vector3.ZERO)
	_passar(5.0)
	var na_mesma := func() -> bool: return _vivas("aranha").any(func(b: Animal) -> bool: return b.casa == casa)
	var certo: bool = not na_mesma.call()
	_esvaziar()
	Jogo.tempo += Tocaias.DIAS * float(Dados.const_("dia_segundos")) + 1.0
	_por_a_pessoa(casa, 22.0)
	for i in 6:
		_passar(1.0)
	certo = certo and na_mesma.call()
	_limpar()
	return certo

# Quem se mudou pra mata não acha aranha na porta de casa, e árvore cortada não tem dona.
func test_longe_de_casa_e_de_arvore_cortada() -> bool:
	_montar()
	var casa := _lugares("aranha")[0]
	_por_a_pessoa(casa, 25.0)
	var certo := t.livre("aranha", casa)
	var c := Vector3i(casa.floor()) + Vector3i(6, 0, 0)
	c.y = Jogo.mundo.altura(c.x, c.z)
	var era := Jogo.mundo.bloco(c)
	for x in 3:
		for z in 3:
			Jogo.mundo.definir_bloco(c + Vector3i(x, 0, z), Mundo.Bloco.TIJOLO)
	certo = certo and not t.livre("aranha", casa)
	for x in 3:
		for z in 3:
			Jogo.mundo.definir_bloco(c + Vector3i(x, 0, z), era)
	certo = certo and t.livre("aranha", casa)
	var tronco := p.objetos.em(Vector3i(casa.floor()))
	tronco.destruido.emit(tronco)
	tronco.arrancar()
	certo = certo and not t.livre("aranha", casa)
	_limpar()
	return certo

# Elas não tomam o lugar da caça, e não entram na briga dos outros.
func test_nao_tira_caca_nem_entra_na_briga_dos_lobos() -> bool:
	_montar()
	var casa := _lugares("aranha")[0]
	t._nascer("aranha", casa, Tocaias.quadra(casa))
	var a: Aranha = _vivas("aranha")[0]
	var certo := Jogo.fauna.soltos() == 0
	_por_a_pessoa(casa, 3.5)
	var lobo: Animal = Jogo.fauna.criar("lobo", Jogo.jogador.corpo.position + Vector3(0, 1, 0))
	lobo.atencao.ultimo = Jogo.jogador.corpo.position
	lobo.atencao.enfurecer()
	for i in 240:
		a._physics_process(DT)
	certo = certo and a.escondida() and a.avisou
	Jogo.fauna.sumir(lobo)
	for i in 120:
		a._physics_process(DT)
	certo = certo and not a.escondida()
	_limpar()
	return certo

func test_em_toda_ilha_que_tem_mata() -> bool:
	for id: String in Ilhas.MORAM:
		if not Ilhas.MORAM[id].get("bichos", {Terreno.Bioma.MATA: []}).has(Terreno.Bioma.MATA):  # a do cânion é seca: não tem copa onde ela se esconda
			continue
		if not Ilhas.MORAM[id].get("aranha", 0) > 0:
			print("na ilha ", id, " não mora aranha")
			return false
	return true

# O sapo (tarefa L118): sempre nas mesmas poças do pântano, com margem perto, e a poça aterrada não tem dono.
func test_o_sapo_mora_nas_pocas_do_pantano() -> bool:
	var certo := true
	for semente: int in [12345, 777]:
		_montar(semente)
		var onde := _lugares("sapo")
		if onde.size() < 3 or onde.size() > 24:
			print("ilha ", semente, ": ", onde.size(), " poças com sapo")
			certo = false
		for a in onde:
			var c := Vector3i(a.floor())
			certo = certo and Jogo.mundo.bioma(a) == Terreno.Bioma.PANTANO and Jogo.mundo.bloco(c) == Mundo.Bloco.AGUA and not Jogo.mundo.barra(c + Vector3i.UP) and not Jogo.mundo.mar_aberto(a)
		var casa := onde[0]
		_por_a_pessoa(casa, 24.0)
		certo = certo and t.livre("sapo", casa)
		t._nascer("sapo", casa, Tocaias.quadra(casa))
		var s: Sapo = _vivas("sapo")[0]
		s.corpo.mover(Vector3.ZERO, DT)
		if not s.na_agua() or Fauna._distancia(s.corpo.position, casa) > 1.5 or Jogo.fauna.soltos() != 0:
			print("ilha ", semente, ": nasceu em ", s.corpo.position, " e a poça é em ", casa)
			certo = false
		_esvaziar()
		Jogo.mundo.definir_bloco(Vector3i(casa.floor()), Mundo.Bloco.TERRA)
		certo = certo and not t.livre("sapo", casa)
		_limpar()
	return certo and Ilhas.MORAM["casa"]["sapo"] > 0 and Ilhas.MORAM["grande"]["sapo"] > 0
