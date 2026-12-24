extends RefCounted
# Sozinho, menu aberto para o jogo. Em rede o mundo continua, mas o boneco de quem está no menu não obedece.

func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	for acao: String in ["mover_frente", "correr", "quebrar", "colocar", "largar", "interagir"]:
		Input.action_release(acao)
	p.free()
	Jogo.em_rede = false

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame

func _tecla(k: Key) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = apertou
		Input.parse_input_event(e)
		await _quadros(2)

# O que mudou no mundo ou no jogador que não devia, enquanto a pessoa aperta tudo.
func _mexe_em_tudo(p: Principal) -> Array:
	var j := p.jogador
	var de := j.corpo.position
	var antes := {"slot": j.selecionado, "visao": j.camera_rig.modo, "giro": Jogo.construcao.giro, "yaw": j.camera_rig._yaw,
		"blocos": Jogo.mundo.diferencas.size(), "terra": j.inventario.contar(&"terra"), "chao": Jogo.drops.lista().size()}
	for acao: String in ["mover_frente", "correr", "quebrar", "colocar", "largar", "interagir"]:
		Input.action_press(acao)
	await _quadros(90)
	for acao: String in ["mover_frente", "correr", "quebrar", "colocar", "largar", "interagir"]:
		Input.action_release(acao)
	for k: Key in [KEY_3, KEY_V, KEY_R]:
		await _tecla(k)
	var gira := InputEventMouseMotion.new()
	gira.relative = Vector2(200, 0)
	j.camera_rig._unhandled_input(gira)
	var roda := InputEventMouseButton.new()
	roda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	roda.pressed = true
	j._unhandled_input(roda)
	var depois := {"slot": j.selecionado, "visao": j.camera_rig.modo, "giro": Jogo.construcao.giro, "yaw": j.camera_rig._yaw,
		"blocos": Jogo.mundo.diferencas.size(), "terra": j.inventario.contar(&"terra"), "chao": Jogo.drops.lista().size()}
	var mudou := antes.keys().filter(func(c: String) -> bool: return antes[c] != depois[c])
	if Vector2(j.corpo.position.x - de.x, j.corpo.position.z - de.z).length() > 0.01:
		mudou.append("andou")
	return mudou

func _preparar(p: Principal) -> void:
	await _quadros(3)
	Jogo.fauna.set_physics_process(false)
	p.jogador.inventario.adicionar(&"terra", 5)
	p.jogador.camera_rig._pitch = -1.0  # olhando pro chão na frente
	await _quadros(2)

func test_sozinho_menu_aberto_para_tudo() -> bool:
	var p := _abrir()
	await _preparar(p)
	p.mochila.abrir()
	var tempo := Jogo.tempo
	var mudou := await _mexe_em_tudo(p)
	mudou.erase("yaw")  # chamado direto; de verdade a árvore parada nem entrega o evento
	mudou.erase("slot")
	var certo := Jogo.pausado and p.get_tree().paused and Jogo.tempo == tempo and mudou.is_empty()
	if not certo:
		print("sozinho: mudou ", mudou, ", tempo +", Jogo.tempo - tempo)
	_fechar(p)
	return certo

func test_em_rede_o_mundo_anda_e_o_boneco_nao_obedece() -> bool:
	var certo := true
	for menu: String in ["mochila", "pausa"]:
		var p := _abrir()
		await _preparar(p)
		Jogo.em_rede = true
		if menu == "mochila":
			p.mochila.abrir()
		else:
			p.pausa.alternar()
		var tempo := Jogo.tempo
		var fome := p.jogador.status.fome
		var mudou := await _mexe_em_tudo(p)
		if not Jogo.pausado or p.get_tree().paused or Jogo.tempo - tempo < 1.0 or p.jogador.status.fome >= fome or not mudou.is_empty():
			print("em rede, ", menu, ": mudou ", mudou, ", tempo +", snappedf(Jogo.tempo - tempo, 0.1), ", árvore parada=", p.get_tree().paused)
			certo = false
		_fechar(p)
	return certo

func test_em_rede_o_corpo_continua_no_mundo() -> bool:
	var p := _abrir()
	await _preparar(p)
	Jogo.em_rede = true
	p.mochila.abrir()
	var j := p.jogador
	var chao := j.corpo.position.y
	j._pular_pra(j.corpo.position + Vector3(0, 4, 0))
	j.estamina = 1.0
	await _quadros(90)
	var certo := absf(j.corpo.position.y - chao) < 0.1 and j.estamina > 5.0
	if not certo:
		print("corpo: altura ", j.corpo.position.y - chao, ", fôlego ", j.estamina)
	_fechar(p)
	return certo

func test_em_rede_com_o_menu_fechado_joga_normal() -> bool:
	var p := _abrir()
	await _preparar(p)
	Jogo.em_rede = true
	p.mochila.abrir()
	await _quadros(5)
	p.mochila.fechar()
	var mudou := await _mexe_em_tudo(p)
	var certo := not Jogo.pausado and ["andou", "slot", "visao", "giro", "yaw", "chao"].all(func(c: String) -> bool: return mudou.has(c))
	if not certo:
		print("menu fechado: só mudou ", mudou)
	_fechar(p)
	return certo
