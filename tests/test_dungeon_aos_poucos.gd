extends RefCounted
# A Terra Grande chegando sem tranco (tarefa J19): as dungeons dela se montam peça por peça, e quem precisa delas agora as encontra inteiras.

const SEMENTE := 12345

# A mina de casa não nasce aqui: já foi tentada.
func _abrir() -> Principal:
	Jogo.semente = SEMENTE
	Jogo.tempo = 60.0
	Berco.ligado = false
	var p := Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.masmorras.tentou["mina"] = Berco.TENTA
	Berco.ligado = true
	return p

func _parar() -> void:
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _info(id: String) -> Dictionary:
	return Ilhas.lista(SEMENTE).filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]

# O que se vê e se usa nela, pra comparar.
func _tem(d: Masmorra) -> Array:
	var coisas := []
	for m in d.vivas.moveis:
		coisas.append("%s %s %d %d %.2f" % [m.tipo, m.celula, m.sala, m.numero, m.virado])
	for k: int in d.vivas.portas:
		coisas.append("porta %d %s" % [k, d.vivas.portas[k].celula])
	coisas.append("chaves %d, runas %s" % [d.vivas.salas.filter(func(v: SalasVivas.Viva) -> bool: return v.chave != null).size(), d.vivas.runas != null])
	return coisas

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func test_chega_aos_poucos_e_fica_igual() -> bool:
	var p := _abrir()
	Jogo.arquipelago._comecar(_info("grande"))  # como quem chega de barco
	var ms := Jogo.masmorras
	var certo := [ms.lista.size() == 2, ms.lista.all(func(m: Masmorra) -> bool: return m.montando())]
	var tinha := ms.lista.map(func(m: Masmorra) -> int: return m.vivas.moveis.size())
	ms._process(0.016)
	certo.append(ms.lista.any(func(m: Masmorra) -> bool: return m.montando()))  # um quadro só não dá conta de tudo
	certo.append(ms.lista.map(func(m: Masmorra) -> int: return m.vivas.get_child_count()) != [0, 0] and tinha == [0, 0])
	certo.append(ms.lista.all(func(m: Masmorra) -> bool: return not m.vivas.is_physics_processing()))  # ninguém anda por uma dungeon pela metade
	var quadros := 0
	while ms.lista.any(func(m: Masmorra) -> bool: return m.montando()) and quadros < 3000:
		ms._process(0.016)
		quadros += 1
	ms._process(0.016)  # se a última peça passou do tempo do quadro, é no seguinte que ele se desliga
	certo.append_array([quadros > 3, quadros < 3000, not ms.is_processing(), ms.lista.all(func(m: Masmorra) -> bool: return m.vivas.is_physics_processing())])
	var aos_poucos := ms.lista.map(_tem)
	for m in ms.lista:
		m.vivas.refazer()  # de uma vez
	certo.append(aos_poucos == ms.lista.map(_tem))
	p.free()
	_parar()
	return _deu(certo, "aos poucos")

# Quem está em outra ilha não apressa estas; quem chama a delas, sim.
func test_garantir_e_na_hora() -> bool:
	var p := _abrir()
	Jogo.arquipelago._comecar(_info("grande"))
	var ms := Jogo.masmorras
	Jogo.arquipelago.garantir("farol")
	Jogo.arquipelago.garantir("")
	var certo := [ms.lista.size() == 2 and ms.lista.all(func(m: Masmorra) -> bool: return m.montando())]
	Jogo.arquipelago.garantir("grande")
	certo.append(ms.lista.all(func(m: Masmorra) -> bool: return not m.montando() and m.vivas.is_physics_processing() and m.vivas.moveis.size() > 20))
	p.free()
	_parar()
	return _deu(certo, "garantir")

# Salvar com elas pela metade, e carregar por cima, não perde nem dobra nada.
func test_salvar_e_carregar_no_meio() -> bool:
	var p := _abrir()
	Jogo.arquipelago._comecar(_info("grande"))
	var ms := Jogo.masmorras
	ms._process(0.016)
	ms.lista[0].estado.vistas[2] = true
	var salvo := ms.salvar()
	var certo := [salvo["lista"].size() == 2]
	ms.carregar(JSON.parse_string(JSON.stringify(salvo)))
	Jogo.arquipelago.garantir("grande")
	var uma_vez := {}
	for m in ms.lista[0].vivas.moveis:
		uma_vez["%s %s" % [m.tipo, m.celula]] = true
	certo.append_array([ms.lista[0].estado.vistas.has(2), uma_vez.size() == ms.lista[0].vivas.moveis.size(), not ms.lista[0].montando()])
	p.free()
	_parar()
	return _deu(certo, "salvar")

# A linha principal pede o tronco com a outra ainda na conta: ela faz a sua, e a que chega depois não fica guardada pra sempre.
func test_a_conta_atrasada_do_tronco_nao_sobra() -> bool:
	Mata._prontas.erase("árvore oca true")
	Copa._contas.erase(true)
	var conta := Copa._conta(true)          # a outra linha, no meio dela
	var malha := Copa.arvore(true)
	Copa._guardar(true, conta)              # e agora terminou
	return _deu([malha.get_surface_count() == 2, Copa._contas[true] == []], "tronco")
