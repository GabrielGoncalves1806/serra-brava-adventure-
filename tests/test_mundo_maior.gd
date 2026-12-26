extends RefCounted
# O mundo cresce em volta da ilha de casa (L54): ela não muda em nada, em volta é mar que não ocupa memória, e o que está longe de quem joga sai da cena sem se perder.

# hash dos blocos, do que nasce em cima, do rio, dos biomas e do terreno, tirados da versão em que o mapa era só a ilha
const COMO_ERA := {
	777: [2848100641, 179395392, 4037461733, 178131626, 1175939929],
	12345: [1697487259, 3565815313, 53618389, 2364292857, 135792910],
}
const LONGE := Vector3i(-230, 40, -345)  # pra lá do mar, em coordenada negativa

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

# Uma ilha chata de pedra com grama em cima, pra lá do mar.
func _ilha_nova(de: Vector2i, lado: int) -> Trecho:
	var t := Trecho.new(de, Vector2i(lado, lado))
	t.blocos.resize(t.area() * 38)
	t.blocos.fill(Mundo.Bloco.PEDRA)
	t.blocos.resize(t.area() * Mundo.TAM.y)
	t.topo.resize(t.area())
	t.topo.fill(38)
	t.bioma.resize(t.area())
	t.bioma.fill(Terreno.Bioma.MATA)
	for i in t.area():
		t.blocos[i + 38 * t.area()] = Mundo.Bloco.TERRA
	return t

func test_a_ilha_de_casa_nao_mudou() -> bool:
	var certo := []
	for semente: int in COMO_ERA:
		var t := Terreno.da(semente)
		var agora := [hash(Gerador.gerar(semente)), hash(str(Gerador.objetos(semente, PackedByteArray()))), hash(t.rio), hash(t.bioma), hash(t.topo)]
		certo.append(agora == COMO_ERA[semente])
		if not certo[-1]:
			print("   ", semente, " agora: ", agora)
	return _certo(certo)

func test_o_indice_da_casa_e_o_de_sempre_e_o_de_fora_nao_se_repete() -> bool:
	var certo := [Mundo.indice(Vector3i(3, 5, 7)) == 3 + 7 * 256 + 5 * 65536, Mundo.indice(Vector3i(255, 63, 255)) == Mundo.CASA - 1]
	var vistos := {}
	for x: int in [Mundo.DE, -1, 0, 1, 255, 256, Mundo.ATE - 1]:
		for z: int in [Mundo.DE, -1, 0, 128, 255, 256, Mundo.ATE - 1]:
			for y: int in [0, 31, 63]:
				var p := Vector3i(x, y, z)
				var i := Mundo.indice(p)
				certo.append(Mundo.lugar(i) == p and not vistos.has(i) and (i < Mundo.CASA) == Mundo.em_casa(x, z) and int(float(i)) == i)
				vistos[i] = true
	return _certo(certo)

func test_em_volta_e_mar_e_da_pra_andar_ate_o_fim_do_mundo() -> bool:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(777), Gerador.rio(777), Terreno.da(777).bioma, Terreno.da(777).topo)
	var certo := []
	for caso: Array in [[-1, 128, 1], [256, 128, 1], [100, -40, 6], [700, 700, 6], [Mundo.DE, Mundo.DE, 6]]:  # x, z, fundura
		var p := Vector2i(caso[0], caso[1])
		var chao: int = 33 - caso[2]  # y da água mais funda
		certo.append(m.bloco(Vector3i(p.x, 32, p.y)) == Mundo.Bloco.AGUA and m.bloco(Vector3i(p.x, chao, p.y)) == Mundo.Bloco.AGUA and m.bloco(Vector3i(p.x, chao - 1, p.y)) == Mundo.Bloco.PEDRA and m.bloco(Vector3i(p.x, 33, p.y)) == Mundo.Bloco.AR)
		certo.append(m.agua(Vector3i(p.x, 32, p.y)) == Mundo.FONTE and m.bioma(Vector3(p.x, 32, p.y)) == Terreno.Bioma.MAR and m.altura(p.x, p.y) == chao)
		certo.append(m.mar_aberto(Vector3(p.x, 32, p.y)) == (caso[2] > 2))
	for n in 40:  # nunca um paredão: na beira da ilha dele o fundo desce de degrau em degrau
		certo.append(absi(m.altura(256 + n, 128) - m.altura(257 + n, 128)) <= 1)
	certo.append(not m.mar_aberto(Vector3(1, 32, 1)))  # a beirada da ilha dele continua rasa
	certo.append_array([not m.barra(Vector3i(256, 33, 50)), not m.barra(Vector3i(-1, 33, 50)), m.barra(Vector3i(Mundo.ATE, 33, 50)), m.barra(Vector3i(Mundo.DE - 1, 33, 50))])
	certo.append(m.pedacos().size() == VisaoMundo.CHUNKS * VisaoMundo.CHUNKS)  # o mar não gasta nada
	m.free()
	return _certo(certo)

func test_mexer_no_mar_vai_e_volta_no_save() -> bool:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(777), Gerador.rio(777), Terreno.da(777).bioma, Terreno.da(777).topo)
	var pilha := Vector3i(-5, 33, -20)
	var buraco := Vector3i(400, 20, 256)
	m.definir_bloco(pilha, Mundo.Bloco.TIJOLO)
	m.definir_bloco(buraco, Mundo.Bloco.AR)
	m.por_agua(buraco, 5)
	m.definir_bloco(Vector3i(255, 20, 100), Mundo.Bloco.AR)  # na beira da ilha de casa
	m.definir_bloco(Vector3i(300, 33, 300), Mundo.Bloco.TERRA)
	m.definir_bloco(Vector3i(300, 33, 300), Mundo.Bloco.AR)   # pôs e tirou
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(m.salvar()))
	var certo := [salvo["diferencas"].size() == 6, m.altura(pilha.x, pilha.z) == 34]
	m.carregar({})
	certo.append_array([m.bloco(pilha) == Mundo.Bloco.AR, m.bloco(buraco) == Mundo.Bloco.PEDRA, m.diferencas.is_empty()])
	for vez in 2:
		m.carregar(salvo)
		certo.append_array([m.bloco(pilha) == Mundo.Bloco.TIJOLO, m.bloco(buraco) == Mundo.Bloco.AGUA, m.agua(buraco) == 5, m.bloco(Vector3i(255, 20, 100)) == Mundo.Bloco.AR])
		certo.append(JSON.stringify(m.salvar()) == JSON.stringify(salvo) or JSON.parse_string(JSON.stringify(m.salvar())) == salvo)
	# o buraco na beira mostra a parede do vizinho, que era só mar
	certo.append(m.tem_blocos(Vector2i(16, 6)) and MalhaChunk.construir(m, Vector3i(16, 0, 6)) != null)
	m.free()
	return _certo(certo)

func test_uma_ilha_nova_funciona_como_a_de_casa() -> bool:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(777), Gerador.rio(777), Terreno.da(777).bioma, Terreno.da(777).topo)
	m.por_terra(_ilha_nova(Vector2i(-256, -384), 64))
	var certo := [m.bloco(LONGE + Vector3i(0, -2, 0)) == Mundo.Bloco.TERRA, m.altura(LONGE.x, LONGE.z) == 39, m.bioma(Vector3(LONGE)) == Terreno.Bioma.MATA, m.nasceu(LONGE.x, LONGE.z) == 38]
	# a linha que atravessa casa, mar e ilha é a mesma de bloco em bloco
	for caso: Array in [[-260, 38, -350, 80], [-10, 32, 40, 20], [-30, 29, 128, 60], [250, 31, 40, 18], [-1, 5, 0, 18]]:
		var linha := m.linha(caso[0], caso[1], caso[2], caso[3])
		var igual: bool = linha.size() == caso[3]
		for k in linha.size():
			igual = igual and linha[k] == m.bloco(Vector3i(caso[0] + k, caso[1], caso[2]))
		certo.append(igual)
	var c := Mundo.pedaco(LONGE.x, LONGE.z)
	var malha := MalhaChunk.construir(m, Vector3i(c.x, 0, c.y))
	certo.append(malha != null and malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() == 4 * 256)  # só o chão: um pedaço do meio
	var quina := Mundo.pedaco(-256, -384)
	certo.append(MalhaChunk.construir(m, Vector3i(quina.x, 0, quina.y)).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() == 4 * (256 + 2 * 16 * 12))  # e o barranco em dois lados, até o fundo do mar
	m.free()
	return _certo(certo)

func _abrir() -> Principal:
	Jogo.semente = 777
	Jogo.tempo = 0.0
	Salvar.caminho = "user://mundo_maior_%d.json" % OS.get_process_id()
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	for fim: String in [".json", ".tmp"]:
		var a := Salvar.caminho.get_basename() + fim
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _ir(p: Principal, x: int, z: int) -> void:
	p.jogador.corpo.position = Vector3(x + 0.5, Jogo.mundo.altura(x, z), z + 0.5)
	for k in 700:
		p.visao._process(0.016)
		p.objetos._process(0.016)
		p.relva._process(0.016)
		if k > 30 and p.visao.montado() and p.objetos.montado() and p.objetos._de_sobra.is_empty() and p.visao._de_sobra.is_empty():
			return

func _retrato(p: Principal, c: Vector2i) -> Array:
	var tem := []
	for i: int in p.objetos._por_chunk.get(c, []):
		var o: ObjetoMundo = p.objetos._vivos.get(i)
		tem.append([i, o.tipo, o.vida, o.fruta_em, o._corpo.rotation, o._corpo.scale] if o != null else [i])
	var malha: ArrayMesh = p.visao._chao[Vector3i(c.x, 0, c.y)].mesh
	return [tem, hash(malha.surface_get_arrays(0))]

func test_soltar_e_montar_de_novo_nao_perde_nada() -> bool:
	var p := _abrir()
	p.set_process(false)
	p.jogador.set_physics_process(false)
	p.visao.ver_ate(68.0)  # como na qualidade Leve
	p.objetos.montar_ate(68.0)
	_ir(p, 128, 128)
	# um golpe numa árvore, uma derrubada, um arbusto colhido e um buraco, todos no mesmo canto
	var c := Vector2i(8, 8)
	var perto: Array = p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return Vector2(o.celula.x - 128, o.celula.z - 128).length() < 40)
	var arvores := perto.filter(func(o: ObjetoMundo) -> bool: return o.tipo == "arvore")
	var arbusto: ObjetoMundo = perto.filter(func(o: ObjetoMundo) -> bool: return o.tipo == "arbusto")[0]
	var ferida: Vector3i = arvores[0].celula
	arvores[0].golpear(&"machado2")
	var caiu: Vector3i = arvores[1].celula
	while p.objetos.em(caiu) != null:
		p.objetos.em(caiu).golpear(&"machado4")
	arbusto.fruta_em = Jogo.tempo + 70.0
	var buraco := Vector3i(130, Jogo.mundo.altura(130, 134) - 1, 134)
	Jogo.mundo.definir_bloco(buraco, Mundo.Bloco.AR)
	p.visao._process(0.016)
	var onde := [c, Mundo.pedaco(ferida.x, ferida.z), Mundo.pedaco(caiu.x, caiu.z), Mundo.pedaco(arbusto.celula.x, arbusto.celula.z), Mundo.pedaco(130, 134)]
	var antes := onde.map(func(q: Vector2i) -> Array: return _retrato(p, q))
	var cheias := Jogo.mundo.ocupados.size()
	var certo := [p.visao._chao.size() < 140, p.objetos._vivos.size() < p.objetos._originais.size() * 0.75]
	_ir(p, 340, 128)  # mar adentro: a ilha inteira fica pra trás
	certo.append_array([p.visao._chao.size() < 20, p.objetos._vivos.size() < 100, not Jogo.mundo.ocupados.has(ferida), Jogo.mundo.segura_de_longe(ferida), not Jogo.mundo.segura_de_longe(caiu)])
	var salvo: Dictionary = p.objetos.salvar()
	certo.append(salvo["removidos"].size() == 1 and salvo["frutas"].size() == 1)
	_ir(p, 128, 128)
	certo.append_array([onde.map(func(q: Vector2i) -> Array: return _retrato(p, q)) == antes, p.objetos.em(caiu) == null, p.objetos.em(ferida).vida_restante() < 1.0, Jogo.mundo.bloco(buraco) == Mundo.Bloco.AR])
	certo.append(absi(Jogo.mundo.ocupados.size() - cheias) < cheias * 0.25)
	_fechar(p)
	return _certo(certo)

# Acordou do outro lado da ilha: o chão em volta já está lá no primeiro quadro.
func test_quem_muda_de_lugar_de_repente_nao_cai_no_vazio() -> bool:
	var p := _abrir()
	p.set_process(false)
	p.jogador.set_physics_process(false)
	p.visao.ver_ate(68.0)
	_ir(p, 340, 128)
	var certo := [not p.visao._chao.has(Vector3i(3, 0, 8))]
	p.jogador.corpo.position = Vector3(56, 40, 136)
	p.visao._process(0.016)
	for x in range(2, 5):
		for z in range(7, 10):
			certo.append(p.visao._chao.has(Vector3i(x, 0, z)))
	_fechar(p)
	return _certo(certo)

# As árvores entram aos poucos, e o mato não aproveita pra nascer embaixo da que falta.
func test_mato_nao_nasce_embaixo_do_que_ainda_nao_apareceu() -> bool:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(12345), Gerador.rio(12345), Terreno.da(12345).bioma, Terreno.da(12345).topo)
	Jogo.jogador = null
	Jogo.pessoas.clear()
	var o := Objetos.new()
	o.montar(m, 12345, false)
	var r := Relva.new()
	r.montar(m, 12345, false)
	var longe: Array = o._originais.values().filter(func(x: Dictionary) -> bool: return not o._vivos.has(Mundo.indice(x["pos"])) and m.altura(x["pos"].x, x["pos"].z) == x["pos"].y)
	var certo := [longe.size() > 1000, longe.all(func(x: Dictionary) -> bool: return m.tem_coisa(x["pos"]) and r._chao(x["pos"].x, x["pos"].z) == -1)]
	r.free()
	o.free()
	certo.append(not m.tem_coisa(longe[0]["pos"]))  # sem os objetos, ninguém guarda o lugar
	m.free()
	return _certo(certo)

# O canal que passa por uma árvore longe demais pra estar montada não entra nela.
func test_agua_nao_passa_por_arvore_que_esta_longe() -> bool:
	var p := _abrir()
	p.set_process(false)
	p.jogador.set_physics_process(false)
	p.objetos.montar_ate(68.0)
	_ir(p, 340, 128)
	var agua: Agua = p.find_children("*", "Agua", true, false)[0]
	var arvore: Vector3i = p.objetos._originais.values().filter(func(o: Dictionary) -> bool: return o["tipo"] == "arvore" and not p.objetos._vivos.has(Mundo.indice(o["pos"])))[0]["pos"]
	var solta: Vector3i = p.objetos._originais.values().filter(func(o: Dictionary) -> bool: return o["tipo"] == "graveto")[0]["pos"]
	var certo := [not agua.entra(arvore), not agua.entra(arvore + Vector3i.UP), agua.entra(solta)]
	_fechar(p)
	return _certo(certo)

# O ogro mora no mesmo lugar com a ilha montada inteira ou só em volta de quem joga.
func test_o_covil_e_o_mesmo_com_a_ilha_desmontada() -> bool:
	var p := _abrir()
	p.set_process(false)
	p.jogador.set_physics_process(false)
	p.objetos.terminar()
	Jogo.covil._escolher()
	var inteira := Jogo.covil.lugar
	p.objetos.montar_ate(68.0)
	_ir(p, 340, 128)
	Jogo.covil._escolher()
	var certo := [inteira != Vector3.INF, Jogo.covil.lugar == inteira, p.objetos._vivos.size() < 100]
	_fechar(p)
	return _certo(certo)

func test_o_mapa_mostra_o_que_fica_fora_da_ilha() -> bool:
	var p := _abrir()
	p.jogador.set_physics_process(false)
	Jogo.mundo.por_terra(_ilha_nova(Vector2i(-256, -384), 64))
	var mapa := Jogo.mapa
	mapa.revelar(Vector2(LONGE.x, LONGE.z), 30.0)
	mapa.criar(p.jogador, Vector3(LONGE), "Casa", 1)
	mapa.terminar()
	var terra := mapa.folhas.cor_em(LONGE.x, LONGE.z)
	var certo := [terra.a == 1.0 and terra.g > terra.b, mapa.visto(LONGE.x, LONGE.z), not mapa.visto(LONGE.x + 60, LONGE.z)]
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(mapa.salvar()))
	mapa.carregar({})
	certo.append(not mapa.visto(LONGE.x, LONGE.z))
	mapa.carregar(salvo)
	mapa.terminar()
	certo.append_array([mapa.visto(LONGE.x, LONGE.z), mapa.marcadores[0]["lugar"] == Vector3(LONGE), mapa.folhas.cor_em(LONGE.x, LONGE.z).is_equal_approx(terra)])
	_fechar(p)
	return _certo(certo)
