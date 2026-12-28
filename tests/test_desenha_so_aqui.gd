extends RefCounted
# Com um amigo longe na ilha, chão, mato e enfeite de caverna só se montam em volta de quem joga nesta máquina. As coisas em que se bate, em volta dos dois.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const LONGE_DAQUI := Vector3(196.5, 0, 60.5)  # em terra, com árvore e pedra: no mar não haveria o que montar
const VISTA := 40.0

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	Jogo.pessoas.clear()
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _amigo(p: Principal, onde: Vector3) -> Pessoa:
	var a := Pessoa.new()
	a.montar(Jogo.mundo)
	p.add_child(a)
	a._pular_pra(Vector3(onde.x, Jogo.mundo.altura(floori(onde.x), floori(onde.z)), onde.z))
	Jogo.pessoas.append(a)
	return a

func _montar(p: Principal) -> void:
	p.visao.ver_ate(VISTA)
	p.relva.ver_ate(24.0)
	p.objetos.montar_ate(VISTA)
	_andar(p)

func _andar(p: Principal) -> void:
	for i in 400:
		for no: Node in [p.visao, p.relva, p.objetos]:
			no._process(0.0)

func test_longe_do_amigo_nada_se_desenha_mas_as_coisas_existem() -> bool:
	var p := _abrir()
	_amigo(p, LONGE_DAQUI)
	await Engine.get_main_loop().process_frame
	_montar(p)
	var la := Mundo.pedaco(floori(LONGE_DAQUI.x), floori(LONGE_DAQUI.z))
	var aqui := Mundo.pedaco(floori(Jogo.jogador.corpo.position.x), floori(Jogo.jogador.corpo.position.z))
	var certo := [p.visao._chao.has(Vector3i(aqui.x, 0, aqui.y)), not p.visao._chao.has(Vector3i(la.x, 0, la.y)), not p.relva._tufos.has(la)]
	certo.append(p.objetos._prontos.has(aqui) and p.objetos._prontos.has(la))
	certo.append(p.visao.montado())  # o que falta lá longe não deixa ninguém esperando
	if certo.has(false):
		print("desenha só aqui: ", certo, " lá ", la, " aqui ", aqui)
	_fechar(p)
	return not certo.has(false)

# Ele anda e deixa pedaço pra trás: as coisas de onde ele estava saem, mesmo comigo parado.
func test_o_que_o_amigo_deixou_pra_tras_sai_da_memoria() -> bool:
	var p := _abrir()
	var a := _amigo(p, LONGE_DAQUI)
	await Engine.get_main_loop().process_frame
	_montar(p)
	var la := Mundo.pedaco(floori(LONGE_DAQUI.x), floori(LONGE_DAQUI.z))
	var tinha: bool = p.objetos._prontos.has(la)
	a._pular_pra(Vector3(60.5, Jogo.mundo.altura(60, 196), 196.5))
	_andar(p)
	var certo := tinha and not p.objetos._prontos.has(la) and p.objetos._prontos.has(Mundo.pedaco(60, 196))
	_fechar(p)
	return certo

func test_sozinho_e_igual() -> bool:
	var p := _abrir()
	var certo := PertoPrimeiro.de_onde(true) == PertoPrimeiro.de_onde() and PertoPrimeiro.de_onde().size() == 1
	Jogo.jogador.corpo.position += Vector3(3, 0, 0)
	certo = certo and PertoPrimeiro.de_onde(true) == PertoPrimeiro.de_onde()
	_fechar(p)
	return certo and PertoPrimeiro.de_onde(true) == ([Vector2.ONE * Mundo.MEIO] as Array[Vector2])

# Lá no fundo da dungeon da árvore, nem a entrada nem a mata se desenham, esteja o amigo onde estiver.
func test_o_amigo_la_fora_nao_faz_desenhar_o_que_so_ele_ve() -> bool:
	var t := Dungeon.new()
	var d := t.montar(3, 0, {}, "arvore_oca")
	t.j.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.get_main_loop().root.add_child(t.j)  # a câmera só tem lugar dentro da cena
	var entrada: EntradaDaArvore = d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is EntradaDaArvore)[0]
	var outro := Jogador.new()
	outro.montar(t.mundo)
	Jogo.pessoas.append(outro)
	var ve := func(eu: Vector3, ele: Vector3) -> Array:
		t.j._pular_pra(eu)
		t.j.camera_rig.seguir(eu + Jogador.OLHOS, 1.0)
		outro._pular_pra(ele)
		d.vivas.olhar()
		return [entrada.visible, not Jogo.masmorras.no_fundo()]
	var fundo := d.meio_da_sala(Planta.CENTRO)
	var fora := Trilha.meio(d.porta_de_fora())
	var certo := [ve.call(fundo, fora) == [false, false], ve.call(fundo, fundo) == [false, false], ve.call(fora, fundo) == [true, true], ve.call(fora, fora) == [true, true]]
	if certo.has(false):
		print("no fundo: ", certo)
	Jogo.pessoas.erase(outro)
	outro.free()
	t.limpar()
	return not certo.has(false)
