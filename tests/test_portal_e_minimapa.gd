extends RefCounted
# O minimapa e os portais (tarefa A32): ele anda numa cena que não tem portais, e na partida de verdade eles existem sempre que há mapa, abrindo aos poucos e saindo.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

func _diz(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func test_anda_sem_portais() -> bool:
	var t := Dungeon.new()
	t.montar(3)
	Jogo.caidos = Caidos.new()
	Jogo.caidos.montar(t.mundo)
	Jogo.mapa = Mapa.new()
	var mini := Minimapa.new(t.j)
	var certo := [Jogo.portais == null, mini._antes.is_empty()]
	mini._process(0.1)
	certo.append_array([not mini._antes.is_empty(), mini.portais().is_empty()])  # chegou ao fim da conta
	mini.free()
	Jogo.mapa.free()
	Jogo.mapa = null
	Jogo.caidos.free()
	Jogo.caidos = null
	t.limpar()
	return _diz(certo)

# A cada quadro, da tela de carregar até depois de a cena sair.
func test_na_partida_existem_antes_e_ate_o_fim_do_mapa() -> bool:
	var arvore: SceneTree = Engine.get_main_loop()
	Jogo.semente = 12345
	Jogo.tempo = 0.0
	Carregando.abrir(arvore.root)
	var p := Principal.new()
	arvore.root.add_child(p)
	var faltou := 0
	var viu := {}
	var ate := Time.get_ticks_msec() + 90000
	Engine.max_fps = 60
	while Carregando.atual != null and Time.get_ticks_msec() < ate:
		viu[[Jogo.portais != null, Jogo.mapa != null, p.tela_mapa != null]] = true
		faltou += int(Jogo.portais == null and (Jogo.mapa != null or p.barra != null or p.tela_mapa != null))
		await arvore.process_frame
	for k in 5:
		faltou += int(Jogo.portais == null)
		await arvore.process_frame
	p.tela_mapa.abrir()
	await arvore.process_frame
	var mini: Array = p.find_children("*", "Minimapa", true, false)
	var sairam := [0]
	for no: Node in mini + [p.tela_mapa]:  # quem usa sai da árvore com eles ainda lá
		no.tree_exiting.connect(func() -> void: sairam[0] += int(Jogo.portais != null))
	Jogo.pausar(false)
	p.queue_free()
	for k in 3:
		await arvore.process_frame
	Engine.max_fps = 0
	Jogo.semente = 0
	return _diz([Carregando.atual == null, viu.size() >= 2, faltou == 0, not mini.is_empty(), sairam[0] == mini.size() + 1, Jogo.portais == null and Jogo.mapa == null])
