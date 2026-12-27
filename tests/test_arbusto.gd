extends RefCounted
# Arbusto que se quebra, e o aviso do "Arrumar" no menu inicial (tarefa L13).

const ONDE := Vector3i(128, 51, 125)

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(123, 135):
		for z in range(121, 131):
			Jogo.mundo.definir_bloco(Vector3i(x, 50, z), Mundo.Bloco.TERRA)
	j._pular_pra(Vector3(128.5, 51, 127.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.45
	await _quadros(4)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Opcoes.mudar("modo_toque", 0)
	for acao: String in ["quebrar", "colocar"]:
		Input.action_release(acao)
	Jogo.tempo = 0.0

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _plantar(com_fruta := true) -> ObjetoMundo:
	var i := Mundo.indice(ONDE)
	p.objetos._removidos.erase(i)
	p.objetos._originais[i] = {"tipo": "arbusto", "pos": ONDE}
	p.objetos._criar(i)
	var o := p.objetos.em(ONDE)
	o.fruta_em = 0.0 if com_fruta else Jogo.tempo + 50.0
	return o

func _segurar(item: StringName) -> void:
	j.inventario.slots[0] = null if item == &"" else {"id": item, "n": 1}
	j.selecionar(0)

func _no_chao() -> Dictionary:
	var tem := {}
	for d: Drop in Jogo.drops.lista():
		tem[d.id] = tem.get(d.id, 0) + d.n
	for d: Drop in Jogo.drops.lista():
		d.free()
	return tem

# Quantos golpes, pelo caminho de verdade: o pedido do jogador.
func _golpes(item: StringName) -> int:
	_segurar(item)
	var n := 0
	while p.objetos.em(ONDE) != null and n < 20:
		j.acoes.golpear({"bloco": ONDE, "normal": Vector3i.ZERO, "objeto": p.objetos.em(ONDE)}, j)
		n += 1
	return n

func test_quantos_golpes_com_cada_coisa() -> bool:
	await _abrir()
	var certo := []
	for par: Array in [[&"", 3], [&"tocha", 3], [&"picareta4", 3], [&"machado1", 2], [&"machado2", 1], [&"machado4", 1], [&"espada_cobre", 3], [&"lanca", 3]]:
		_plantar()
		var n := _golpes(par[0])
		if n != par[1]:
			print(par[0], ": ", n, " golpes, eram ", par[1])
		certo.append(n == par[1])
	_no_chao()
	_fechar()
	return _certo(certo)

func test_solta_graveto_e_a_fruta_que_tinha() -> bool:
	await _abrir()
	var certo := []
	_plantar(true)
	_golpes(&"")
	certo.append(_no_chao() == {&"graveto": 2, &"muda_arbusto": 1, &"fruta": 2})
	_plantar(false)
	_golpes(&"")
	certo.append(_no_chao() == {&"graveto": 2, &"muda_arbusto": 1})
	# colher vale mais, e ele continua lá
	var o := _plantar(true)
	o.interagir(j)
	certo.append(_no_chao().get(&"fruta", 0) == 3)
	certo.append(p.objetos.em(ONDE) == o and o.texto_acao() == "")
	_fechar()
	return _certo(certo)

# Bater uma vez não colhe nem gasta a fruta.
func test_um_golpe_so_nao_colhe() -> bool:
	await _abrir()
	var o := _plantar(true)
	_segurar(&"")
	j.acoes.golpear({"bloco": ONDE, "normal": Vector3i.ZERO, "objeto": o}, j)
	var certo := [_no_chao().is_empty(), o.texto_acao() == "Colher frutas", o.vida_restante() < 1.0]
	_fechar()
	return _certo(certo)

func test_quebrado_fica_quebrado_no_save() -> bool:
	await _abrir()
	var arbusto: ObjetoMundo = null
	for o: ObjetoMundo in p.objetos._vivos.values():
		if o.tipo == "arbusto":
			arbusto = o
			break
	var onde := arbusto.celula
	for i in 5:
		if p.objetos.em(onde) != null:
			arbusto.golpear(&"", j)
	var certo := [p.objetos.em(onde) == null]
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(p.objetos.salvar()))
	p.objetos.carregar(salvo)
	p.objetos.terminar()
	certo.append(p.objetos.em(onde) == null)
	Jogo.tempo += 10 * 240.0
	p.objetos.renascer()
	certo.append(p.objetos.em(onde) == null)
	_no_chao()
	_fechar()
	return _certo(certo)

func _dedo(onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func test_no_touch_toque_curto_colhe_e_segurar_quebra() -> bool:
	Toque.usando = true
	await _abrir()
	Opcoes.mudar("modo_toque", 1)
	_segurar(&"")
	_plantar(true)
	await _quadros(4)
	var onde := j.camera_rig.camera.unproject_position(Vector3(ONDE) + Vector3(0.5, 0.45, 0.5))
	await _dedo(onde, true)
	await _dedo(onde, false)
	await _quadros(8)
	var certo := [p.objetos.em(ONDE) != null and p.objetos.em(ONDE).texto_acao() == "", _no_chao().get(&"fruta", 0) == 3]
	await _dedo(onde, true)
	await _quadros(150)
	await _dedo(onde, false)
	certo.append(p.objetos.em(ONDE) == null)
	_fechar()
	return _certo(certo)

func _textos(o: Node) -> String:
	var tudo := ""
	for l: Label in o.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			tudo += l.text + "\n"
	return tudo

func test_menu_diz_onde_se_arrumam_os_botoes() -> bool:
	Toque.usando = true
	var menu: Menu = load("res://scenes/menu.tscn").instantiate()
	Engine.get_main_loop().root.add_child(menu)
	menu._mostrar(menu.opcoes)
	menu.opcoes.mostrar(TelaOpcoes.CONTROLES)
	await _quadros(2)
	var certo := ["dentro da partida" in _textos(menu.opcoes)]
	menu.free()
	await _abrir()
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	p.pausa.opcoes.mostrar(TelaOpcoes.CONTROLES)
	await _quadros(2)
	certo.append(not "dentro da partida" in _textos(p.pausa.opcoes))
	certo.append(not p.pausa.opcoes._arrumar.disabled and p.pausa.opcoes._arrumar.is_visible_in_tree())
	Jogo.pausar(false)
	_fechar()
	# no PC não tem botão de dedo pra arrumar
	menu = load("res://scenes/menu.tscn").instantiate()
	Engine.get_main_loop().root.add_child(menu)
	menu._mostrar(menu.opcoes)
	menu.opcoes.mostrar(TelaOpcoes.CONTROLES)
	await _quadros(2)
	certo.append(not "dentro da partida" in _textos(menu.opcoes))
	menu.free()
	return _certo(certo)
