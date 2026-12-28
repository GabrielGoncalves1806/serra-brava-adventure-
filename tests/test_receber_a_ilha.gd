extends RefCounted
# Quem visita recebe a ilha de quem hospeda e monta igual. Depois disso não muda nada nela sozinho.

const Dois := preload("res://tests/dois_jogos.gd")
const Resumo := preload("res://tests/resumo_da_ilha.gd")

func _abrir(semente: int) -> Principal:
	Junto.sair()
	Salvar.nome = "Ilha do teste"
	Jogo.semente = semente
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Salvar.nome = ""
	Jogo.semente = 0
	Jogo.tempo = 0.0

# Um pouco de cada coisa que alguém faz numa ilha.
func _viver_nela(p: Principal) -> void:
	var m := Jogo.mundo
	for x in range(124, 129):
		m.definir_bloco(Vector3i(x, m.altura(x, 134) - 1, 134), Mundo.Bloco.AR)
		m.definir_bloco(Vector3i(x, m.altura(x, 122), 122), Mundo.Bloco.TABUA)
	p.objetos.terminar()
	var arvore: ObjetoMundo = p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.tipo == "arvore")[0]
	for vez in 30:
		if p.objetos.em(arvore.celula) == null:
			break
		arvore.golpear(&"machado4")
	Jogo.construcao.achado(&"bau", Vector3i(131, m.altura(131, 126), 126), 0)
	(Jogo.fabrica.peca(Jogo.construcao.em(Vector3i(131, m.altura(131, 126), 126))) as Bau).inserir(&"ferro", 7)
	Jogo.drops.soltar(&"pedra", 3, Vector3(126.5, m.altura(126, 126) + 1.0, 126.5), 99.0)
	Jogo.inventario.adicionar(&"ferro", 9)
	Jogo.jogador.status.vida = 41.0
	Jogo.tempo = 640.0

func test_a_ilha_chega_igual_e_fica_como_chegou() -> bool:
	var dois := Dois.new()
	var p := _abrir(4321)
	_viver_nela(p)
	for i in 200:  # o que caiu assenta, e a água anda
		await Engine.get_main_loop().physics_frame
	var certo := [dois.hospedar()]
	dois.abrir("visita_a_ilha", {"nome": "Ana"})
	var chegou := [0]
	var conta := func(_id: int) -> void: chegou[0] += 1
	Junto.entrou.connect(conta)
	await dois.ate(func() -> bool: return chegou[0] == 1)
	Junto.entrou.disconnect(conta)
	p.process_mode = Node.PROCESS_MODE_DISABLED  # aqui o tempo para: a comparação é com o que foi mandado
	await dois.passar(0.2)
	var aqui := Resumo.tirar(p)
	var dele: Dictionary = await dois.contou(60.0)
	var montou: Dictionary = dele.get("montou", {})
	var depois: Dictionary = dele.get("depois", {})
	certo.append(not montou.is_empty() and not depois.is_empty())
	certo.append(Resumo.difere(aqui, montou).is_empty())
	certo.append(Resumo.difere(montou, depois).is_empty())
	# chega de mão própria, vivo e perto de quem hospeda
	certo.append(dele.get("ferro") == 0.0 and dele.get("vida") == 100.0 and dele.get("longe", 99.0) < 8.0)
	certo.append(dele.get("mando") == false and dele.get("em_rede") == true and dele.get("bichos") == 0.0 and dele.get("arquivos") == 0.0)
	if certo.has(false):
		print("receber: ", certo, " chegou diferente: ", Resumo.difere(aqui, montou), " mudou depois: ", Resumo.difere(montou, depois), " ", dele.keys())
		for k: String in (Resumo.difere(aqui, montou) + Resumo.difere(montou, depois)).slice(0, 4):
			print("  ", k, "\n   aqui   ", str(aqui.get(k)).left(300), "\n   montou ", str(montou.get(k)).left(300), "\n   depois ", str(depois.get(k)).left(300))
		print("  ", {"ferro": dele.get("ferro"), "vida": dele.get("vida"), "longe": dele.get("longe"), "bichos": dele.get("bichos"), "arquivos": dele.get("arquivos"), "acabou": dele.get("acabou")})
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

func test_a_hora_e_a_de_quem_hospeda() -> bool:
	var dois := Dois.new()
	var p := _abrir(777)
	var certo := [dois.hospedar()]
	dois.abrir("visita_a_hora", {"fica": 5})
	certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 2))
	await dois.ate(func() -> bool:
		Jogo.tempo = 1234.0
		return Junto.gente.size() == 1, 40.0)
	var dele: Dictionary = await dois.contou(30.0)
	certo.append(absf(float(dele.get("tempo", 0.0)) - 1234.0) < 4.0)
	if certo.has(false):
		print("hora: ", certo, dele)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

func test_quem_hospeda_some_e_o_visitante_volta_pro_menu() -> bool:
	var dois := Dois.new()
	var p := _abrir(777)
	var certo := [dois.hospedar()]
	var montou := [false]
	Junto.montou.connect(func(_id: int) -> void: montou[0] = true, CONNECT_ONE_SHOT)
	dois.abrir("visita_e_cai")
	certo.append(await dois.ate(func() -> bool: return montou[0], 45.0))
	Junto.sair()
	var dele: Dictionary = await dois.contou(30.0)
	certo.append(dele.get("no_menu") == true and dele.get("recado") == Junto.FECHOU and dele.get("mando") == true and dele.get("arquivos") == 0.0)
	if certo.has(false):
		print("some: ", certo, dele)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)
