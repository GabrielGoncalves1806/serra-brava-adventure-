extends RefCounted
# O que já foi visto, o desenho e os marcadores (tarefa L14).

var p: Principal
var j: Jogador
var mapa: Mapa

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	mapa = Jogo.mapa
	Jogo.fauna.set_physics_process(false)
	await _quadros(3)
	mapa.terminar()

func _fechar() -> void:
	p.free()
	Jogo.tempo = 0.0

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _ir(x: int, z: int) -> void:
	j._pular_pra(Vector3(x + 0.5, Jogo.mundo.altura(x, z), z + 0.5))
	await _assentar()

func _assentar() -> void:
	await _quadros(3)
	mapa.terminar()

func _cor(x: int, z: int) -> Color:
	return mapa.folhas.cor_em(x, z)

func _tirar(o: ObjetoMundo) -> void:
	o.destruido.emit(o)
	o.arrancar()

func test_revela_so_onde_andou() -> bool:
	await _abrir()
	var m := Mundo.MEIO
	var certo := [mapa.visto(m, m), mapa.visto(m + 38, m), not mapa.visto(m + 50, m), not mapa.visto(m, m - 60),
		_cor(m, m).a == 1.0, _cor(m + 60, m).a == 0.0]
	await _ir(m + 45, m)
	certo.append_array([mapa.visto(m + 60, m), mapa.visto(m, m), not mapa.visto(m - 60, m), _cor(m + 60, m).a == 1.0])
	_fechar()
	return _certo(certo)

func test_cada_pessoa_revela() -> bool:
	await _abrir()
	var m := Mundo.MEIO
	var amigo := Jogador.new()
	amigo.montar(Jogo.mundo)
	p.add_child(amigo)
	Jogo.pessoas.append(amigo)
	amigo._pular_pra(Vector3(m + 0.5, Jogo.mundo.altura(m, m + 55), m + 55.5))
	await _quadros(3)
	var certo := [mapa.visto(m, m + 70), not mapa.visto(m, m - 70)]
	_fechar()
	return _certo(certo)

# Na caverna só revela o pedacinho de cima.
func test_dentro_da_caverna_revela_pouco() -> bool:
	await _abrir()
	var fundo := Vector3i.ZERO
	for piso: Vector3i in Terreno.da(Jogo.semente).cavernas.pisos:
		var longe := Vector2(piso.x - Mundo.MEIO, piso.z - Mundo.MEIO).length() > 62.0
		if longe and Jogo.mundo.fundo(Vector3(piso) + Vector3(0.5, 1, 0.5)) >= Mundo.ESCURO + 1.0:
			fundo = piso
			break
	j._pular_pra(Vector3(fundo) + Vector3(0.5, 0, 0.5))
	await _quadros(3)
	var viu := 0
	for x in range(fundo.x - 30, fundo.x + 30):
		for z in range(fundo.z - 30, fundo.z + 30):
			if Vector2(x - fundo.x, z - fundo.z).length() > 14.0 and Vector2(x - Mundo.MEIO, z - Mundo.MEIO).length() > 50.0:
				viu += int(mapa.visto(x, z))
	var certo := [fundo != Vector3i.ZERO, mapa.visto(fundo.x, fundo.z), viu == 0]
	_fechar()
	return _certo(certo)

func test_cor_do_terreno() -> bool:
	await _abrir()
	var t := Terreno.da(Jogo.semente)
	var certo := []
	var achou := {}
	for i in range(0, t.topo.size(), 7):
		var x := i % Mundo.TAM.x
		var z := i / Mundo.TAM.x
		var y := Jogo.mundo.altura(x, z)
		var id := Jogo.mundo.bloco(Vector3i(x, y - 1, z))
		var oque := ""
		if Jogo.mundo.bloco(Vector3i(x, y, z)) == Mundo.Bloco.AGUA:
			oque = "agua"
		elif id == Mundo.Bloco.NEVE:
			oque = "neve"
		elif id in [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA] and t.bioma[i] == Terreno.Bioma.CAMPO:
			oque = "grama"
		if oque == "" or achou.has(oque) or p.objetos.copa_perto(x, z):
			continue
		achou[oque] = true
		mapa.revelar(Vector2(x, z), 4.0)
		mapa.terminar()
		var c := _cor(x, z)
		var bate: bool = {"agua": c.b > c.r + 0.15 and c.b > c.g, "neve": minf(c.r, minf(c.g, c.b)) > 0.6, "grama": c.g > c.r and c.g > c.b + 0.1}[oque]
		if not bate:
			print(oque, ": ", c)
		certo.append(bate)
	certo.append(achou.size() == 3)
	_fechar()
	return _certo(certo)

# A pedra que se veste de neve ou de grama (Cobertura) sai no mapa vestida; tirando o bloco de cima, é pedra.
func test_a_pedra_da_serra_sai_vestida() -> bool:
	await _abrir()
	var t := Terreno.da(Jogo.semente)
	var vistos := {Cobertura.NEVE: 0, Cobertura.GRAMA: 0}
	var errados := 0
	for i in t.topo.size():
		var y := t.topo[i]
		var x := i % Mundo.TAM.x
		var z := i / Mundo.TAM.x
		if t.bioma[i] != Terreno.Bioma.SERRA or vistos.get(y, 99) >= 6 or Jogo.mundo.bloco(Vector3i(x, y, z)) != Mundo.Bloco.PEDRA or Jogo.mundo.bloco(Vector3i(x, y + 1, z)) != Mundo.Bloco.AR or p.objetos.copa_perto(x, z):
			continue
		vistos[y] += 1
		mapa.revelar(Vector2(x, z), 4.0)
		mapa.terminar()
		var c := _cor(x, z)
		errados += int(c.a < 1.0 or not (minf(c.r, c.g) > 0.6 and c.b > c.r if y == Cobertura.NEVE else c.g > c.r + 0.03))
		if vistos[y] == 6:
			Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AR)
			mapa.terminar()
			c = _cor(x, z)
			errados += int(c.a < 1.0 or absf(c.r - c.g) > 0.06 or c.g > 0.72)
	if errados > 0:
		print("errados: ", errados, "  vistos: ", vistos)
	_fechar()
	return errados == 0 and vistos.values() == [6, 6]

# Mexeu no mundo, o desenho acompanha.
func test_refaz_onde_mudou() -> bool:
	await _abrir()
	var x := Mundo.MEIO + 9
	var z := Mundo.MEIO + 9
	var y := Jogo.mundo.altura(x, z)
	for dx in range(-3, 4):  # tira o que estiver em volta
		for dz in range(-3, 4):
			var o := p.objetos.em(Vector3i(x + dx, Jogo.mundo.altura(x + dx, z + dz), z + dz))
			if o != null:
				_tirar(o)
	await _assentar()
	var antes := _cor(x, z)
	Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.TERRA)
	await _assentar()
	var com_bloco := _cor(x, z)
	Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AR)
	await _assentar()
	var sem_bloco := _cor(x, z)
	Jogo.construcao.colocar(&"bau", Vector3i(x, y, z), 0)
	await _assentar()
	var com_bau := _cor(x, z)
	Jogo.construcao.quebrar(Vector3i(x, y, z))
	await _assentar()
	var certo := [com_bloco != antes, sem_bloco.is_equal_approx(antes), com_bau != antes, _cor(x, z).is_equal_approx(antes)]
	_fechar()
	return _certo(certo)

func _sozinho(tipo: String) -> ObjetoMundo:
	var arvores := p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.dados().has("copa"))
	for o: ObjetoMundo in p.objetos._vivos.values():
		if o.tipo.begins_with(tipo) and Jogo.mundo.altura(o.celula.x, o.celula.z) == o.celula.y \
				and not arvores.any(func(a: ObjetoMundo) -> bool: return a != o and a.position.distance_to(o.position) < 4.0):
			return o
	return null

func test_arvore_aparece() -> bool:
	await _abrir()
	p.objetos.terminar()
	var o := _sozinho("arvore")
	var c := o.celula
	mapa.revelar(Vector2(c.x, c.z), 4.0)
	mapa.terminar()
	var com := _cor(c.x, c.z)
	_tirar(o)
	await _assentar()
	var certo := [not _cor(c.x, c.z).is_equal_approx(com)]
	_fechar()
	return _certo(certo)

# Quem cava até um filão, ou deixa um no alto, não o acha pelo mapa: sai da cor da pedra.
func test_minerio_no_alto_sai_como_pedra() -> bool:
	await _abrir()
	var alto := Vector3i(Mundo.MEIO + 1, Jogo.mundo.altura(Mundo.MEIO + 1, Mundo.MEIO), Mundo.MEIO)
	Jogo.mundo.definir_bloco(alto, Mundo.Bloco.PEDRA)
	await _assentar()
	var pedra := _cor(alto.x, alto.z)
	var certo := []
	for id: int in [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.CARVAO]:
		Jogo.mundo.definir_bloco(alto, id)
		await _assentar()
		certo.append(_cor(alto.x, alto.z).is_equal_approx(pedra))
	_fechar()
	return _certo(certo)

func test_marcador_cria_muda_e_apaga() -> bool:
	await _abrir()
	var certo := []
	certo.append(mapa.criar(j, Vector3(140.5, 40, 150.5), "Casa", 2) == "")
	certo.append(mapa.criar(j, Vector3(100.5, 40, 90.5), "Caverna", 0) == "")
	certo.append(mapa.marcadores.size() == 2)
	var casa: Dictionary = mapa.marcadores[0]
	certo.append(casa["nome"] == "Casa" and casa["cor"] == 2 and casa["a_vista"] and casa["lugar"] == Vector3(140.5, 40, 150.5))
	certo.append(mapa.marcadores[1]["id"] != casa["id"])
	certo.append(mapa.mudar(j, casa["id"], {"nome": "Base", "cor": 5, "a_vista": false}) == "")
	certo.append(mapa.marcadores[0]["nome"] == "Base" and mapa.marcadores[0]["cor"] == 5 and not mapa.marcadores[0]["a_vista"])
	# o que não presta é recusado e não muda nada
	certo.append(mapa.mudar(j, 999, {"nome": "x"}) != "")
	certo.append(mapa.mudar(j, casa["id"], {"cor": 99}) != "" and mapa.marcadores[0]["cor"] == 5)
	certo.append(mapa.mudar(j, casa["id"], {"nome": "   "}) != "" and mapa.marcadores[0]["nome"] == "Base")
	certo.append(mapa.criar(j, Vector3(NAN, 0, 0), "Casa", 0) != "" and mapa.criar(j, Vector3(Mundo.DE - 50, 0, 10), "Casa", 0) != "")
	certo.append(mapa.criar(null, Vector3(140, 40, 140), "Casa", 0) != "")
	certo.append(mapa.mudar(j, casa["id"], {"nome": "Um nome comprido demais pra caber na plaquinha"}) == "" and mapa.marcadores[0]["nome"].length() <= Mapa.NOME_ATE)
	certo.append(mapa.apagar(j, casa["id"]) == "" and mapa.marcadores.size() == 1 and mapa.marcadores[0]["nome"] == "Caverna")
	_fechar()
	return _certo(certo)

func test_vai_e_volta_no_save() -> bool:
	await _abrir()
	var m := Mundo.MEIO
	await _ir(m + 45, m)
	mapa.criar(j, Vector3(m + 10.5, 41, m - 20.5), "Mina", 3)
	mapa.criar(j, Vector3(m - 3.5, 41, m + 2.5), "Lago", 1)
	mapa.mudar(j, mapa.marcadores[1]["id"], {"a_vista": false})
	var texto := JSON.stringify(mapa.salvar())
	var antes := mapa.marcadores.duplicate(true)
	var vistos := mapa.quantas_quadras()
	var cor := _cor(m + 60, m)
	mapa.carregar({})
	var certo := [mapa.marcadores.is_empty(), not mapa.visto(m + 60, m)]
	mapa.carregar(JSON.parse_string(texto))
	mapa.terminar()
	certo.append_array([mapa.marcadores == antes, mapa.quantas_quadras() == vistos, mapa.visto(m + 60, m), not mapa.visto(m - 60, m), _cor(m + 60, m).is_equal_approx(cor)])
	# marcador novo não repete o número de um que voltou do save
	mapa.criar(j, Vector3(m, 40, m), "Casa", 0)
	certo.append(mapa.marcadores[2]["id"] != mapa.marcadores[0]["id"] and mapa.marcadores[2]["id"] != mapa.marcadores[1]["id"])
	# contado do centro: num mapa maior, continua no mesmo lugar da ilha
	certo.append(texto.contains("[10.5,41") and texto.length() < 4000)
	_fechar()
	return _certo(certo)

func test_partida_antiga_e_save_estragado() -> bool:
	await _abrir()
	var certo := [Engine.get_main_loop().get_nodes_in_group("persistente").any(func(no: Node) -> bool: return no.id_save() == &"mapa")]
	mapa.carregar({})  # é o que a partida antiga manda
	await _assentar()
	certo.append_array([mapa.visto(Mundo.MEIO, Mundo.MEIO), not mapa.visto(Mundo.MEIO + 60, Mundo.MEIO), mapa.marcadores.is_empty()])
	mapa.carregar({"visto": {"x": 3, "0": [1], "1": ["a", 2]}, "marcadores": [[], 7, [1, "Casa"], [2, "Boa", 1, true, [1, 40, 1]]]})
	certo.append(mapa.marcadores.size() == 1 and mapa.marcadores[0]["nome"] == "Boa")
	mapa.carregar({"visto": 5, "marcadores": "x"})
	certo.append(mapa.marcadores.is_empty())
	_fechar()
	return _certo(certo)

# Aos poucos: nenhum quadro para pra pintar o mapa inteiro.
func test_pinta_aos_poucos() -> bool:
	await _abrir()
	mapa.revelar(Vector2(Mundo.MEIO, Mundo.MEIO), Mundo.TAM.x)
	var faltam := mapa.faltam()
	await _quadros(2)
	var certo := [faltam > 1000, mapa.faltam() < faltam, mapa.faltam() > 0]
	mapa.terminar()
	certo.append(mapa.faltam() == 0)
	_fechar()
	return _certo(certo)
