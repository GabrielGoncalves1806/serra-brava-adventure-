extends Node
class_name Controle
# Controle (gamepad). Botão vira a ação que o Teclas diz; câmera e cursor, que são analógicos, são tratados aqui.
# Tem que ser o último nó da cena: recebe o botão antes da interface, que tem ideias próprias pro A, o B e o direcional.

const ZONA_MORTA := 0.18
const GIRO := 850.0        # do analógico no máximo, em pixels de mouse por segundo
const CURSOR := 950.0
const ROLA_CADA_S := 0.06
const GATILHO := 0.5       # quanto afundar pra valer como botão
const NAS_TELAS := ["inventario", "jornada", "mapa", "item_antes", "item_depois"]  # o que também vale dentro das telas; os dois de item passam as abas da Jornada

static var usando := false  # o último toque foi no controle? As dicas mudam de botão por aqui

static var escuta := Callable()  # quem está esperando um botão pra trocar (TelaControles): recebe o código dele, e nada mais acontece

static var direcional := Callable()  # a tela que anda com o direcional (TelaQuadro): recebe Vector2i.UP, DOWN, LEFT ou RIGHT
const DIRECIONAL := {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}

var _qual := 0
var _parado := 0.0  # segundos sem mexer no controle
var _apertados: Dictionary = {}  # botão -> evento que ele virou, pra soltar o mesmo
var _afundados: Dictionary = {}  # os gatilhos que estão valendo como botão apertado
var _correndo := false
var _rola_em := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _exit_tree() -> void:
	for b: int in _apertados.keys():
		_botao(b, false)
	_parar_de_correr()

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_acordar(event.device)
		if escuta.is_valid() and event.pressed:
			escuta.call(event.button_index)
		else:
			_botao(event.button_index, event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > ZONA_MORTA:
			_acordar(event.device)
		_gatilho(event)
		get_viewport().set_input_as_handled()
	elif (event is InputEventKey or event is InputEventMouse) and _parado > 0.3:
		usando = false  # antes disso é a tecla ou o cursor que o próprio controle mexeu

func _acordar(aparelho: int) -> void:
	usando = true
	_qual = aparelho
	_parado = 0.0

func _process(dt: float) -> void:
	_parado += dt
	if not usando:
		return
	var esquerdo := _analogico(JOY_AXIS_LEFT_X)
	var direito := _analogico(JOY_AXIS_RIGHT_X)
	if esquerdo != Vector2.ZERO or direito != Vector2.ZERO:
		_parado = 0.0  # parado num canto, o analógico não manda evento novo
	if _no_menu():
		_mover_cursor(esquerdo * CURSOR * dt)
		_rolar(direito.y, dt)
	else:
		Jogo.jogador.camera_rig.girar(direito * GIRO * dt)
	if _correndo and (_no_menu() or esquerdo == Vector2.ZERO):
		_parar_de_correr()

func _no_menu() -> bool:
	return Jogo.jogador == null or Jogo.pausado

# Fino perto do centro, rápido na ponta.
func _analogico(eixo: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(_qual, eixo), Input.get_joy_axis(_qual, eixo + 1)).limit_length()
	if v.length() < ZONA_MORTA:
		return Vector2.ZERO
	var forca := inverse_lerp(ZONA_MORTA, 1.0, v.length())
	return v.normalized() * forca * forca

func _botao(b: int, apertou: bool) -> void:
	if not apertou:
		if _apertados.has(b):
			var solta: InputEvent = _apertados[b].duplicate()
			_apertados.erase(b)
			solta.pressed = false
			if solta is InputEventMouseButton:
				_por_no_cursor(solta)
			Input.parse_input_event(solta)
		return
	if _no_menu() and direcional.is_valid() and DIRECIONAL.has(b):
		direcional.call(DIRECIONAL[b])
	elif b == JOY_BUTTON_START or _no_menu() and b == JOY_BUTTON_B:
		_pedir(b, "ui_cancel")
	elif _no_menu() and b in [JOY_BUTTON_A, JOY_BUTTON_X]:
		var clique := InputEventMouseButton.new()
		clique.button_index = MOUSE_BUTTON_LEFT if b == JOY_BUTTON_A else MOUSE_BUTTON_RIGHT
		_por_no_cursor(clique)
		_apertar(b, clique)
	elif _no_menu():
		if Teclas.do_botao(b) in NAS_TELAS:
			_pedir(b, Teclas.do_botao(b))
	else:
		_no_jogo(b)

func _no_jogo(b: int) -> void:
	var j := Jogo.jogador
	var acao := Teclas.do_botao(b)
	match acao:
		"item_antes":
			j.selecionar(j.selecionado - 1)
		"item_depois":
			j.selecionar(j.selecionado + 1)
		"perto":
			j.camera_rig.aproximar(1)
		"longe":
			j.camera_rig.aproximar(-1)
		"correr":  # até soltar o analógico
			_correndo = true
			Input.action_press("correr")
		"interagir":
			_pedir(b, acao if j.interacao.alvo() != null else "pular")
		"rolar":
			_pedir(b, "girar_peca" if Construcao.conhece(j.mao()) else acao)
		"":
			pass
		_:
			_pedir(b, acao)

# Gatilho com outra função que não bater e colocar é um botão como os outros.
func _gatilho(event: InputEventJoypadMotion) -> void:
	var b := 100 + int(event.axis)
	if escuta.is_valid() and b in [Teclas.LT, Teclas.RT] and event.axis_value > GATILHO:
		_afundados[b] = true  # até soltar, já foi ouvido
		escuta.call(b)
		return
	if not b in [Teclas.LT, Teclas.RT] or not _afundados.has(b) and Teclas.direto_no_mapa(Teclas.do_botao(b)):
		return
	var fundo := event.axis_value > GATILHO
	if fundo != _afundados.has(b):
		if fundo:
			_afundados[b] = true
		else:
			_afundados.erase(b)
		_botao(b, fundo)

func _pedir(b: int, acao: String) -> void:
	var e := InputEventAction.new()
	e.action = acao
	_apertar(b, e)

func _apertar(b: int, e: InputEvent) -> void:
	e.pressed = true
	_apertados[b] = e
	Input.parse_input_event(e)

func _parar_de_correr() -> void:
	if _correndo:
		_correndo = false
		Input.action_release("correr")

func _mover_cursor(quanto: Vector2) -> void:
	if quanto == Vector2.ZERO:
		return
	por_cursor(get_viewport(), get_viewport().get_mouse_position() + quanto, _apertados.get(JOY_BUTTON_A) is InputEventMouseButton)  # apertado, arrasta barra de volume

static func por_cursor(tela: Viewport, onde: Vector2, arrasta := false) -> void:
	var antes := tela.get_mouse_position()
	var pra := onde.clamp(Vector2.ZERO, tela.get_visible_rect().size - Vector2.ONE)
	tela.warp_mouse(pra)
	var e := InputEventMouseMotion.new()
	var escala := tela.get_final_transform()  # o evento fala em pixels da janela
	e.position = escala * pra
	e.global_position = e.position
	e.relative = escala.basis_xform(pra - antes)
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if arrasta else 0
	Input.parse_input_event(e)

func _rolar(quanto: float, dt: float) -> void:
	_rola_em -= dt
	if quanto == 0.0 or _rola_em > 0:
		return
	_rola_em = ROLA_CADA_S
	for apertado: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN if quanto > 0 else MOUSE_BUTTON_WHEEL_UP
		e.factor = absf(quanto)
		e.pressed = apertado
		_por_no_cursor(e)
		Input.parse_input_event(e)

func _por_no_cursor(e: InputEventMouseButton) -> void:
	e.position = get_viewport().get_final_transform() * get_viewport().get_mouse_position()
	e.global_position = e.position
