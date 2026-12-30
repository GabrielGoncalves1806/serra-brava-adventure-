extends RefCounted
# O mapa é da ilha: o que um descobre o outro vê, marcador é de todos, e o amigo aparece no mapa e no minimapa.

const Dois := preload("res://tests/dois_jogos.gd")
const Coisas := preload("res://tests/test_coisas_na_rede.gd")

func test_os_dois_no_mesmo_mapa() -> bool:
	var t := Coisas.new()
	var p := t._abrir()
	var j := Jogo.jogador
	j.set_physics_process(false)
	var mapa := Jogo.mapa
	mapa.criar(j, Vector3(140, 40, 128), "Casa", 1)
	mapa.criar(j, Vector3(150, 40, 128), "Buraco", 2)
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_mapeia", {"nome": "Ana"})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("mapa: ", certo)
		dois.fechar()
		t._fechar(p)
		return false
	var a: Amigo = Junto.corpos.amigos.values()[0]
	var contou := [0]
	var conta := func(o_que: String, n: int) -> void:
		if o_que == "descobriu":
			contou[0] += n
	Eventos.fez.connect(conta)
	Junto.mochilas.de(a.id).adicionar(&"pedra", 1)
	# ela vai pro leste, e eu pro oeste
	certo.append(not mapa.visto(215, 128) and not mapa.visto(45, 128))
	certo.append(await dois.ate(func() -> bool: return mapa.visto(215, 128)) and contou[0] > 100)
	var na_beirada: Array[Dictionary] = p.barra.minimapa.amigos() if p.barra.minimapa != null else []
	var no_mapa := DesenhoMapa.amigos()
	certo.append(no_mapa.size() == 1 and no_mapa[0]["nome"] == "Ana" and no_mapa[0]["onde"].distance_to(Vector2(215.5, 128.5)) < 3.0)
	certo.append(na_beirada.size() == 1 and na_beirada[0]["longe"] and na_beirada[0]["onde"].x > p.barra.minimapa.size.x * 0.8)
	j._pular_pra(Vector3(45.5, Jogo.mundo.altura(45, 128), 128.5))
	certo.append(await dois.ate(func() -> bool: return dois.pronto()))
	var nomes := mapa.marcadores.map(func(m: Dictionary) -> String: return m["nome"])
	certo.append(nomes == ["Casa", "Da Ana"])
	mapa.revelar(Vector2(128, 230), 20.0)  # do alto de uma ilha se vê longe, sem ninguém ir lá
	mapa.mudar(j, mapa.marcadores[0]["id"], {"nome": "Base", "a_vista": false})
	await dois.passar(0.3)
	certo.append(await dois.ate(func() -> bool: return Junto.mapa.parada()))
	Junto.mochilas.de(a.id).adicionar(&"carvao_pedra", 1)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var dele: Dictionary = await dois.contou()
	Eventos.fez.disconnect(conta)
	var aqui: Dictionary = JSON.parse_string(JSON.stringify(mapa.salvar()))
	certo.append(dele.get("mapa", {}).get("marcadores") == aqui["marcadores"])
	certo.append(dele.get("mapa", {}).get("visto") == aqui["visto"])
	certo.append(dele.get("tortos") == 5.0 and mapa.marcadores.size() == 2)
	if certo.has(false):
		print("mapa: ", certo, nomes, contou, no_mapa, na_beirada, " aqui ", aqui["marcadores"], " lá ", dele.get("mapa", {}).get("marcadores"), dele.get("tortos"))
	dois.fechar()
	t._fechar(p)
	return not certo.has(false)
