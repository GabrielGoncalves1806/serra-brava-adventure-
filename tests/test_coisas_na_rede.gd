extends RefCounted
# Os dois derrubam, colhem, constroem e plantam na mesma ilha: no fim está tudo igual, e quem visita não fez nada nascer nem cair sozinho.

const Dois := preload("res://tests/dois_jogos.gd")
const Outro := preload("res://tests/segundo_jogo.gd")

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	Junto.sair()
	p.free()
	Jogo.em_rede = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

# Os primeiros `n` deste tipo de pé perto de quem joga.
func _perto(tipo: String, n: int) -> Array:
	var quais := Jogo.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.tipo == tipo)
	quais.sort_custom(func(a: ObjetoMundo, b: ObjetoMundo) -> bool: return a.position.distance_squared_to(Jogo.jogador.corpo.position) < b.position.distance_squared_to(Jogo.jogador.corpo.position))
	return quais.slice(0, n)

static func _texto(c: Vector3i) -> String:
	return "%d,%d,%d" % [c.x, c.y, c.z]

func _terreiro(b: Vector3i) -> void:
	for x in range(-7, 8):
		for z in range(-7, 8):
			for y in range(-2, 9):
				var c := b + Vector3i(x, y, z)
				var o: ObjetoMundo = Jogo.mundo.ocupados.get(c)
				if o != null and Jogo.objetos.em(o.celula) == o:
					o.sumir(Vector3.ZERO)
				Jogo.mundo.definir_bloco(c, Mundo.Bloco.TERRA if y < 0 else Mundo.Bloco.AR)

func test_os_dois_vivem_na_mesma_ilha() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var m := Jogo.mundo
	j.set_physics_process(false)
	Jogo.tempo = 100.0
	var b := Vector3i(150, m.altura(150, 128), 128)
	_terreiro(b)
	var arvores := _perto("arvore", 3)
	var gravetos := _perto("graveto", 2)
	var certo := [arvores.size() == 3 and gravetos.size() == 2]
	if certo.has(false):
		print("coisas: ", certo, arvores, gravetos)
		_fechar(p)
		return false
	arvores[1].golpear(&"machado2")  # já machucada quando ela chega
	var ferida: float = arvores[1].vida_restante()
	Jogo.construcao.colocar(&"bau", b + Vector3i(5, 0, 5), 0)
	var lugares := {"arvore": arvores[0].celula, "ferida": arvores[1].celula, "graveto": gravetos[0].celula, "terra": b + Vector3i(-4, 0, -4), "casa": b + Vector3i(0, 0, -4), "muda": b + Vector3i(-4, 0, 4)}
	var ordens := {"nome": "Ana"}
	for nome: String in lugares:
		ordens[nome] = _texto(lugares[nome])
	var dois := Dois.new()
	certo.append(dois.hospedar())
	dois.abrir("visita_e_vive", ordens)
	# enquanto ela carrega, aqui já se vive
	certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 2))
	gravetos[1].interagir(j)
	Jogo.construcao.colocar(&"fogueira", b + Vector3i(4, 0, 0), 0)
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("coisas: ", certo)
		dois.fechar()
		_fechar(p)
		return false
	var mochila := Junto.mochilas.de(Junto.corpos.amigos.keys()[0])
	for par: Array in [[1, &"tocha", 1], [2, &"machado2", 1], [3, &"enxada", 1], [4, &"semente_cenoura", 2], [5, &"porta", 1], [6, &"muda_arvore", 1], [8, &"pedra", 1]]:
		mochila.slots[par[0]] = {"id": par[1], "n": par[2]}
	# daqui, outra árvore cai, um canteiro se planta, e a hora corre quando ela semear
	while is_instance_valid(arvores[2]) and not arvores[2].is_queued_for_deletion():
		arvores[2].golpear(&"machado2", j)
		await dois.passar(0.05)
	Jogo.construcao.colocar(&"canteiro", b + Vector3i(-2, 0, 0), 0)
	Jogo.construcao.em(b + Vector3i(-2, 0, 0)).plantar("milho", Jogo.tempo)
	var dela: Vector3i = lugares["terra"]
	certo.append(await dois.ate(func() -> bool:
		var e := Jogo.construcao.em(dela)
		return e != null and e.cultura == "cenoura"))
	Jogo.tempo += float(Dados.const_("cultura_segundos")["cenoura"]) + 1.0
	certo.append(await dois.ate(func() -> bool: return dois.pronto(), 80.0))
	certo.append(await dois.ate(func() -> bool: return Junto.coisas.parada()))
	mochila.adicionar(&"carvao_pedra", 1)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var dele: Dictionary = await dois.contou()
	var aqui := Outro._como_esta()
	var la: Dictionary = dele.get("como", {})
	var difere := aqui.keys().filter(func(k: String) -> bool: return aqui[k] != la.get(k))
	certo.append(not la.is_empty() and difere.is_empty())
	certo.append(is_equal_approx(dele.get("ferida", 0.0), ferida) and ferida < 1.0)
	certo.append(Jogo.objetos.em(lugares["arvore"]) == null and dele.get("golpes", 99.0) < 30.0 and dele.get("graveto") == true and mochila.contar(&"graveto") >= 1)
	certo.append(dele.get("semeou") == "cenoura" and dele.get("colheu") == true and mochila.contar(&"semente_cenoura") >= 1)
	certo.append(dele.get("porta") == "" and dele.get("na_mao") == 0.0 and dele.get("abriu") == true and dele.get("tocha") == true and dele.get("sem_tocha") == true)
	certo.append(dele.get("muda") == "" and Jogo.pomar.em(lugares["muda"]) != null and dele.get("bau") == Pedidos.SO_PASSEIO)
	certo.append(dele.get("tem") == JSON.parse_string(JSON.stringify(MochilasNaRede.retratar(mochila))))
	if certo.has(false):
		print("coisas: ", certo, " difere ", difere)
		for k: String in difere:
			print("  ", k, " só aqui ", aqui[k].filter(func(x: String) -> bool: return not la.get(k, []).has(x)), " só lá ", la.get(k, []).filter(func(x: String) -> bool: return not aqui[k].has(x)))
		dele.erase("como")
		print("  ", dele)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

# A coisa mudou numa ilha que no aparelho dela ainda não nasceu, e o que se solta lá não existe.
func test_espera_a_ilha_e_nada_cai_sozinho() -> bool:
	var p := _abrir()
	var info: Dictionary = Ilhas.lista(777)[0]
	var de_la := Ilha.new(info, 777)
	de_la.trazer("")
	var c: Vector3i = de_la.objetos[de_la.objetos.keys()[0]]["pos"]
	Jogo.mando = false
	Junto.coisas._estao([[c, [true, -1.0, 0.0], [], [], Vector3.ZERO]])
	Junto.coisas.montou()
	Jogo.arquipelago.garantir(info["id"])
	var certo := [Jogo.objetos._removidos.has(Mundo.indice(c))]
	var antes := Jogo.drops.lista().size()
	Jogo.drops.soltar(&"pedra", 1, Vector3(128, 50, 128)).realcar("raro")
	var arvore: ObjetoMundo = _perto("arvore", 1)[0]
	for k in 60:
		arvore.golpear(&"machado2", Jogo.jogador)
	certo.append(Jogo.drops.lista().size() == antes and Jogo.objetos.em(arvore.celula) == arvore and arvore.vida > 0.0)
	Junto.coisas.esquecer()
	Jogo.mando = true
	if certo.has(false):
		print("espera: ", certo)
	_fechar(p)
	return not certo.has(false)
