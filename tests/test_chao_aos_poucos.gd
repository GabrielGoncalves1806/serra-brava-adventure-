extends RefCounted
# O chão novo não segura o quadro (tarefa J25): o que se lê aos poucos tem que dar o mesmo chão e o mesmo capim de quando se lê tudo de uma vez.

const SEMENTE := 12345
const FORA := Vector2i(320, 64)  # o canto de uma terra de mentira, no mar
const DELA := 48

func _mundo() -> Mundo:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(SEMENTE), Gerador.rio(SEMENTE), Terreno.da(SEMENTE).bioma, Terreno.da(SEMENTE).topo)
	var t := Trecho.new(FORA, Vector2i(DELA, DELA))
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	t.blocos.resize(t.area() * Mundo.TAM.y)
	t.topo.resize(t.area())
	t.bioma.resize(t.area())
	t.bioma.fill(Terreno.Bioma.CAMPO)
	for i in t.area():
		t.topo[i] = sorte.randi_range(34, 40)
		for y in t.topo[i] + 1:
			t.blocos[i + y * t.area()] = Mundo.Bloco.GRAMA if y == t.topo[i] else Mundo.Bloco.PEDRA
	m.por_terra(t)
	return m

func _linha_por_linha(m: Mundo, x0: int, z0: int, lado: int) -> PackedByteArray:
	var saida := PackedByteArray()
	for y in Mundo.TAM.y:
		for z in range(z0, z0 + lado):
			saida.append_array(m.linha(x0, y, z, lado))
	return saida

func test_o_quadrado_e_igual_as_linhas() -> bool:
	var m := _mundo()
	m.definir_bloco(Vector3i(FORA.x + 20, 45, FORA.y + 20), Mundo.Bloco.TIJOLO)
	m.definir_bloco(Vector3i(FORA.x + DELA + 3, 33, FORA.y + 20), Mundo.Bloco.TIJOLO)  # no mar do lado: outro dono
	var erros := []
	for de: Vector2i in [Vector2i(100, 100), Vector2i(0, 0), Vector2i(-1, -1), Vector2i(239, 100), Vector2i(238, 238), Vector2i(255, 40),  # casa, e as beiradas dela
			FORA + Vector2i(15, 15), FORA, FORA - Vector2i.ONE, FORA + Vector2i(31, 15), FORA + Vector2i(30, 30), FORA + Vector2i(47, 15),  # a terra, e as beiradas dela
			Vector2i(500, 500)]:  # mar
		if m.quadrado(de.x, de.y, 18) != _linha_por_linha(m, de.x, de.y, 18):
			erros.append(de)
	m.free()
	if not erros.is_empty():
		print("quadrado diferente em ", erros)
	return erros.is_empty()

func _pontos(malha: Mesh) -> Array:
	return [] if malha == null else range(malha.get_surface_count()).map(func(k: int) -> Array: return malha.surface_get_arrays(k))

# Passo a passo, com gente mexendo entre um passo e outro, dá a malha de quem monta de uma vez.
func test_o_chao_aos_poucos_e_o_mesmo() -> bool:
	var v := VisaoMundo.new()
	v.montar(SEMENTE, false)
	v._paralelo = true
	v.ver_ate(80.0)
	var c := v._fila.proximo(v._ate)
	v._fila.pedir(c)
	var onde := Vector3i(c.x, 0, c.y)
	var certo := [v._semear(), v._fazendo.has(onde), not v._fazendo.get(onde, {}).has("tarefa"), not v.montado()]  # só a luz
	var meio := Vector3i(c.x * 16 + 8, 50, c.y * 16 + 8)
	v.mundo.definir_bloco(meio, Mundo.Bloco.TIJOLO)  # antes de os blocos dele serem lidos
	for k in 4000:
		v._process(0.0)
		if v.montado():
			break
		OS.delay_usec(200)
	certo.append(v.montado() and v._fazendo.is_empty())
	var erros := 0
	for n: Vector3i in v._chao.keys():
		var funda := Malha.new()
		var tetos := v.luz.tetos_de(Vector2i(n.x, n.z))
		var malha := MalhaChunk.faces(MalhaChunk.janela(v.mundo, n), n, tetos, funda, Cobertura.da(v.mundo, n))
		erros += int(_pontos(v._chao[n].mesh) != _pontos(malha.fechar()) or _pontos(v._fundo[n].mesh) != _pontos(funda.fechar()))
	certo.append(erros == 0 and v._chao.size() > 60)
	v._semear()
	v.free()  # sair com um pela metade não trava
	if certo.has(false):
		print(certo, " diferentes: ", erros)
	return not certo.has(false)

# Quantos de cada foram pra cena. A posição não se lê daqui: sem janela, o MultiMesh devolve tudo zerado.
func _tufos(r: Relva, c: Vector2i) -> Array:
	return r._tufos.get(c, []).map(func(g: MultiMeshInstance3D) -> int: return g.multimesh.instance_count)

func test_o_capim_em_fileiras_e_o_mesmo() -> bool:
	var m := _mundo()
	var r := Relva.new()
	r._mundo = m
	r._semente = SEMENTE
	for f: Array in Relva.FLORES:
		r._malhas.append(Modelos.tingida("flor", {f[0]: f[1]}))
	for nome: String in ["junco", "nenufar", "samambaia"]:
		r._malhas.append(Modelos.malha(nome))
	r._malhas.append(Outono.folhas_no_chao())
	var c := FORA / 16 + Vector2i.ONE
	var certo := []
	r._aos_poucos = true
	r._plantando = c
	r._plantar_mais()
	certo.append(r._ate_x > 0 or r._plantando == PertoPrimeiro.NENHUM)
	if r._plantando == c:  # mexeram no que já tinha sido plantado
		m.definir_bloco(Vector3i(c.x * 16, 45, c.y * 16 + 3), Mundo.Bloco.TIJOLO)
		r._sujar(Vector3i(c.x * 16, 45, c.y * 16 + 3))
		certo.append(r._ate_x == 0)
	var passos := 1
	while r._plantando == c and passos < 100:
		r._plantar_mais()
		passos += 1
	var de_uma_vez := r._vazias()
	for x in range(c.x * 16, (c.x + 1) * 16):
		r._fileira(x, c, de_uma_vez)
	for lista: Array in de_uma_vez:
		r._embaralhar(lista, c)
	certo.append(r._mudas == de_uma_vez and de_uma_vez[Relva.CAPIM].size() > 20 and de_uma_vez[Relva.CAPIM][0].origin != Vector3.ZERO)
	certo.append(_tufos(r, c) == de_uma_vez.map(func(l: Array) -> int: return l.size()))
	r.free()
	m.free()
	if certo.has(false):
		print(certo, " passos: ", passos)
	return not certo.has(false)

# O que cabe neste pedaço, olhado de uma vez: [malha, camada] -> onde.
func _cabem(m: Mundo, g: Grutas, c: Vector2i) -> Dictionary:
	var lugares := {}
	for e: Array in g._por_chunk[c]:
		if m.solido(e[2]) and not m.solido(e[1]) and not m.ocupados.has(e[1]):
			lugares.get_or_add([e[0], m.camada(e[1])], []).append(e[3])
	return lugares

# Na cena: quantos em cada monte, e onde ficou cada luz.
func _montes(g: Grutas, c: Vector2i) -> Array:
	return g._nos[c].get_children().map(func(n: Node3D) -> Array: return [n.layers, n.multimesh.mesh, n.multimesh.instance_count] if n is MultiMeshInstance3D else [n.position])

func test_a_caverna_aos_poucos_e_a_mesma() -> bool:
	var m := _mundo()
	var g := Grutas.new()
	Engine.get_main_loop().root.add_child(g)
	g.montar(m, SEMENTE, {}, false)
	var c: Vector2i = g._por_chunk.keys().reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return a if g._por_chunk[a].size() >= g._por_chunk[b].size() else b)
	g._comecar(c)
	g._passo()
	var certo := [g._por_chunk[c].size() > Grutas.DE_UMA_VEZ, g._enchendo == c, not g._nos.has(c)]
	var tapado: Vector3i = g._por_chunk[c][0][1]
	m.definir_bloco(tapado, Mundo.Bloco.TIJOLO)  # taparam o lugar de um que já tinha sido olhado
	certo.append(g._olhados == 0)
	var passos := 0
	while g._olhados < g._por_chunk[c].size() and passos < 1000:
		g._passo()
		passos += 1
	var cabem := _cabem(m, g, c)
	certo.append_array([g._lugares == cabem, cabem.size() > 1, passos > 2])
	while g._enchendo == c and passos < 1000:
		g._passo()
		passos += 1
	var aos_poucos := _montes(g, c)
	certo.append(aos_poucos.filter(func(n: Array) -> bool: return n.size() == 3).map(func(n: Array) -> int: return n[2]) == cabem.values().map(func(l: Array) -> int: return l.size()))
	g._encher(c)
	certo.append(aos_poucos == _montes(g, c))
	g._comecar(c)
	g._passo()
	g.free()  # sair com um pela metade não deixa nada pra trás
	m.free()
	if certo.has(false):
		print(certo, " passos: ", passos)
	return not certo.has(false)
