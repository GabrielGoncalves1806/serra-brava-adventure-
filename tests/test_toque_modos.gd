extends RefCounted
# Os dois modos de toque (tarefa D7). Split: botões e cruz. Touch: a mira é o dedo.
# O jogador fica num tablado no céu, de frente pra uma parede de terra. ALVO fica fora do centro da tela.

const ALVO := Vector3i(126, 53, 123)
const CENTRO := Vector3i(128, 52, 123)  # o que a cruz pega
const ACOES := ["quebrar", "colocar"]

var p: Principal
var j: Jogador

func _abrir(modo: int, item: StringName) -> void:
	Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("modo_toque", modo)  # depois de montar: a partida relê o arquivo de opções
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(123, 135):
		for z in range(123, 131):
			Jogo.mundo.definir_bloco(Vector3i(x, 50, z), Mundo.Bloco.TERRA)
		for y in range(51, 56):
			Jogo.mundo.definir_bloco(Vector3i(x, y, 123), Mundo.Bloco.TERRA)
	j._pular_pra(Vector3(128.5, 51, 127.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.inventario.slots[0] = {"id": item, "n": 5}
	j.selecionar(0)
	await _quadros(6)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Opcoes.mudar("modo_toque", 0)
	for acao: String in ACOES:
		Input.action_release(acao)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

# Onde encostar pra acertar este ponto do mundo.
func _na_tela(ponto: Vector3) -> Vector2:
	return j.camera_rig.camera.unproject_position(ponto)

func _face(b: Vector3i) -> Vector2:
	return _na_tela(Vector3(b) + Vector3(0.5, 0.5, 1.0))

func _dedo(qual: int, onde: Vector2, encosta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = qual
	e.position = Engine.get_main_loop().root.get_final_transform() * onde
	e.pressed = encosta
	Input.parse_input_event(e)
	await _quadros(2)

func _toca(onde: Vector2) -> void:
	await _dedo(0, onde, true)
	await _dedo(0, onde, false)
	await _quadros(6)

func _arrasta(qual: int, de: Vector2, pra: Vector2) -> void:
	var tela: Transform2D = Engine.get_main_loop().root.get_final_transform()
	var e := InputEventScreenDrag.new()
	e.index = qual
	e.position = tela * pra
	e.relative = tela.basis_xform(pra - de)
	Input.parse_input_event(e)
	await _quadros(2)

func _apertadas() -> Array:
	return ACOES.filter(func(a: String) -> bool: return Input.is_action_pressed(a))

func _bloco(b: Vector3i) -> int:
	return Jogo.mundo.bloco(b)

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func test_split_arrasta_o_botao_e_gira_sem_soltar() -> bool:
	var certo := []
	for caso: Array in [["agir", &"machado1", "quebrar"], ["agir", &"terra", "colocar"], ["quebrar", &"terra", "quebrar"]]:
		await _abrir(0, caso[1])
		j.camera_rig._pitch = 1.4  # pro céu: aperta sem gastar nada
		await _quadros(2)
		var c := p.toque.centro(caso[0])
		var antes := j.camera_rig._yaw
		await _dedo(0, c, true)
		await _arrasta(0, c, c + Vector2(5, 0))
		certo.append(is_equal_approx(antes, j.camera_rig._yaw))  # tremida não gira
		await _arrasta(0, c + Vector2(5, 0), c + Vector2(-140, 0))
		certo.append(not is_equal_approx(antes, j.camera_rig._yaw))
		certo.append(_apertadas() == [caso[2]])
		await _dedo(0, c, false)
		certo.append(_apertadas() == [])
		_fechar()
	return _certo(certo)

func test_split_tem_cruz_e_o_mundo_so_olha() -> bool:
	await _abrir(0, &"machado1")
	var onde := _face(ALVO)
	var certo := [p.barra._mira.visible, p.toque.a_vista("agir")]
	await _dedo(0, onde, true)
	await _quadros(150)
	certo.append_array([_apertadas() == [], _bloco(ALVO) == Mundo.Bloco.TERRA, j.alvo["bloco"] == CENTRO])
	await _dedo(0, onde, false)
	_fechar()
	return _certo(certo)

func test_touch_segurar_quebra_o_bloco_do_dedo() -> bool:
	await _abrir(1, &"picareta1")
	var onde := _face(ALVO)
	var certo := [not p.barra._mira.visible, not p.toque.a_vista("agir"), not p.toque.a_vista("quebrar"), p.toque.a_vista("pular")]
	await _toca(onde)
	certo.append_array([_bloco(ALVO) == Mundo.Bloco.TERRA, _apertadas() == [], j.acoes.vida_restante({"bloco": ALVO, "objeto": null}) == 1.0])
	await _dedo(0, onde, true)
	for k in 150:
		await _quadros(1)
		if _bloco(ALVO) == Mundo.Bloco.AR:
			break
	certo.append_array([_bloco(ALVO) == Mundo.Bloco.AR, _bloco(CENTRO) == Mundo.Bloco.TERRA])
	await _dedo(0, onde, false)
	certo.append(_apertadas() == [])
	_fechar()
	return _certo(certo)

func test_touch_arrastar_antes_so_olha() -> bool:
	await _abrir(1, &"picareta1")
	var onde := _face(ALVO)
	var antes := j.camera_rig._yaw
	await _dedo(0, onde, true)
	await _arrasta(0, onde, onde + Vector2(60, 0))
	var certo := [not is_equal_approx(antes, j.camera_rig._yaw)]
	await _quadros(60)  # parou no meio da olhada: continua sem bater
	certo.append(_apertadas() == [])
	await _dedo(0, onde + Vector2(60, 0), false)
	await _quadros(6)
	certo.append_array([_apertadas() == [], _bloco(ALVO) == Mundo.Bloco.TERRA])
	_fechar()
	return _certo(certo)

func test_touch_segurando_e_arrastando_gira_e_o_golpe_segue_o_dedo() -> bool:
	await _abrir(1, &"picareta1")
	var onde := _face(ALVO)
	await _dedo(0, onde, true)
	await _quadros(30)
	var certo := [_apertadas() == ["quebrar"]]
	var antes := j.camera_rig._yaw
	var ate := onde + Vector2(50, 0)
	await _arrasta(0, onde, ate)
	await _quadros(2)
	var cam := j.camera_rig.camera
	var visto := j._mira.raio(cam.project_ray_origin(ate), cam.project_ray_normal(ate), 6.0)
	certo.append_array([not is_equal_approx(antes, j.camera_rig._yaw), _apertadas() == ["quebrar"], not visto.is_empty(), j.alvo.get("bloco") == visto.get("bloco")])
	await _dedo(0, ate, false)
	certo.append(_apertadas() == [])
	_fechar()
	return _certo(certo)

func test_touch_toque_rapido_coloca_um_no_lugar_do_dedo() -> bool:
	await _abrir(1, &"terra")
	await _toca(_face(ALVO))
	await _quadros(40)
	var certo := [_bloco(ALVO + Vector3i.BACK) == Mundo.Bloco.TERRA, _bloco(CENTRO + Vector3i.BACK) == Mundo.Bloco.AR,
		j.inventario.contar(&"terra") == 4, _apertadas() == []]
	_fechar()
	return _certo(certo)

func test_touch_toque_rapido_abre_o_bau_e_nao_coloca() -> bool:
	await _abrir(1, &"terra")
	Jogo.construcao.colocar(&"bau", Vector3i(127, 51, 125), 0)
	await _quadros(3)
	await _toca(_na_tela(Vector3(127.5, 51.4, 125.5)))
	var certo := [Jogo.pausado, p.tela_maquina.visible, j.inventario.contar(&"terra") == 5, _apertadas() == []]
	_fechar()
	return _certo(certo)

func test_touch_toque_rapido_ataca_uma_vez() -> bool:
	await _abrir(1, &"terra")  # nem com bloco na mão coloca em cima do bicho
	var bicho := Jogo.fauna.criar("cervo", Vector3(127.6, 51, 125.6))
	bicho.set_physics_process(false)  # senão foge antes do toque
	await _quadros(3)
	await _toca(_na_tela(bicho.caixa().get_center() + Vector3(0, 0.7, 0)))
	await _quadros(60)
	var certo := [is_equal_approx(bicho.vida, bicho.vida_cheia() - Acoes.dano_em_bicho(&"terra")), j.inventario.contar(&"terra") == 5, _apertadas() == []]
	_fechar()
	return _certo(certo)

func test_touch_prende_o_fio_com_um_toque() -> bool:
	await _abrir(1, Fiacao.FIO)
	Jogo.construcao.colocar(&"poste", Vector3i(127, 51, 125), 0)
	await _quadros(3)
	await _toca(_na_tela(Vector3(127.5, 52.5, 125.5)))
	var certo := [j.fiacao.de == Jogo.construcao.em(Vector3i(127, 51, 125)) and j.fiacao.de != null]
	_fechar()
	return _certo(certo)

func test_touch_arar_e_um_toque() -> bool:
	await _abrir(1, &"enxada")
	var chao := Vector3i(127, 50, 125)
	await _toca(_na_tela(Vector3(chao) + Vector3(0.5, 1.0, 0.5)))
	var canteiro := Jogo.construcao.em(chao + Vector3i.UP)
	var certo := [canteiro != null and canteiro.tipo == "canteiro"]
	await _toca(_face(ALVO))  # na parede a enxada não faz nada com toque rápido
	certo.append(j.acoes.vida_restante({"bloco": ALVO, "objeto": null}) == 1.0)
	_fechar()
	return _certo(certo)

func test_touch_comida_so_segurando() -> bool:
	await _abrir(1, &"assada")
	j.status.fome = 20.0
	await _toca(_face(ALVO))
	var certo := [j.inventario.contar(&"assada") == 5]
	await _dedo(0, _face(ALVO), true)
	await _quadros(30)
	certo.append(j.inventario.contar(&"assada") == 4)
	await _dedo(0, _face(ALVO), false)
	_fechar()
	return _certo(certo)

func test_touch_abrir_menu_solta_tudo() -> bool:
	await _abrir(1, &"picareta1")
	await _dedo(0, _face(ALVO), true)
	await _quadros(30)
	var certo := [_apertadas() == ["quebrar"]]
	p.mochila.abrir()
	await _quadros(3)
	certo.append_array([_apertadas() == [], not Toque.apontando])
	await _dedo(0, _face(ALVO), false)
	p.mochila.fechar()
	await _quadros(6)
	certo.append_array([_apertadas() == [], not Toque.apontando, _bloco(CENTRO) == Mundo.Bloco.TERRA])
	_fechar()
	return _certo(certo)

# Sem dedo, nada fica preso no último ponto, e o botão de abrir continua aparecendo.
func test_touch_sem_dedo_a_mira_volta_pro_centro() -> bool:
	await _abrir(1, &"picareta1")
	await _toca(_face(ALVO))
	var certo := [j.alvo["bloco"] == CENTRO, not j.contorno.visible, not p.barra.acao.visible]
	Jogo.construcao.colocar(&"bau", Vector3i(128, 51, 125), 0)
	j.camera_rig._pitch = -0.55
	await _quadros(4)
	certo.append_array([p.barra.acao.visible, j.contorno.visible])
	_fechar()
	return _certo(certo)

func test_touch_mira_pelo_dedo_na_terceira_pessoa() -> bool:
	await _abrir(1, &"picareta1")
	j.camera_rig.usar(CameraRig.Modo.TERCEIRA)
	j.camera_rig._pitch = 0.0
	await _quadros(4)
	await _dedo(0, _face(ALVO), true)
	var certo := [j.alvo.get("bloco") == ALVO]
	await _dedo(0, _face(ALVO), false)
	_fechar()
	return _certo(certo)
