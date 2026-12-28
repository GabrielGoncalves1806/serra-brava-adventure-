extends RefCounted
# O ícone de fogo, lentidão e veneno do lado da vida (tarefa L146).

var p: Principal
var j: Jogador
var _tela: Vector2i

func _abrir(toque: bool) -> void:
	_tela = Engine.get_main_loop().root.size
	if toque:
		Engine.get_main_loop().root.size = Vector2i(1600, 720)
		Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(2)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _diz(certo: Array) -> bool:
	if certo.has(false):
		print("   falhou: ", range(certo.size()).filter(func(i: int) -> bool: return not certo[i]), " de ", certo)
	return not certo.has(false)

func test_aparece_com_o_efeito_e_some_com_ele() -> bool:
	var certo := []
	for toque: bool in [false, true]:
		await _abrir(toque)
		var m: MalesNaTela = p.find_children("*", "MalesNaTela", true, false)[0]
		await _quadros(2)
		certo.append(not m.visible)
		for qual: StringName in [&"fogo", &"gelo", &"veneno"]:
			j.status.males.pegar(qual)
		j.status.fome = 40.0
		j.status.calor = 50.0
		j.status.comer(&"ensopado")
		await _quadros(2)
		certo.append_array([m.visible, m.mostra.size() == 3])
		var dele := m.ocupa()
		certo.append(p.get_viewport().get_visible_rect().encloses(dele))
		for outra: Medidor in p.barra.find_children("*", "Medidor", false, false):
			if outra.visible:
				certo.append(not outra.get_global_rect().intersects(dele))
		var dica: Control = p.find_children("*", "Dicas", true, false)[0]
		certo.append(not dica.visible or not dica.get_global_rect().intersects(dele))
		if toque:
			var t: Toque = p.find_children("*", "Toque", true, false)[0]
			for nome: String in ["mapa", "direcional", "camera"]:
				certo.append(not t.lugar(nome).intersects(dele))
		j.status.males.tirar(&"fogo")
		await _quadros(2)
		certo.append(m.mostra == [&"lento", &"veneno"])
		j.status.males.limpar()
		await _quadros(2)
		certo.append(not m.visible)
		_fechar()
	return _diz(certo)

func test_o_aviso_diz_como_sair_e_so_uma_vez() -> bool:
	await _abrir(false)
	var avisos: Array[String] = []
	var ouve := func(t: String) -> void: avisos.append(t)
	Eventos.aviso.connect(ouve)
	for vez in 2:
		for qual: StringName in [&"fogo", &"veneno", &"gelo", &"teia", &"lama"]:
			j.status.males.pegar(qual)
			await _quadros(2)
			j.status.males.limpar()
			await _quadros(2)
	Eventos.aviso.disconnect(ouve)
	_fechar()
	var conta := func(trecho: String) -> int: return avisos.filter(func(t: String) -> bool: return t.contains(trecho)).size()
	return _diz([conta.call("água") == 1, conta.call("curativo") == 1, conta.call("perto do fogo") == 1, conta.call("ata nela") == 1, conta.call("Lama") == 1])
