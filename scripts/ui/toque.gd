extends CanvasLayer
class_name Toque
# O jogo no dedo. Só traduz: dedo vira a ação ou a tecla que já existe, e o dedo solto gira a câmera.
# Pra testar no PC, com o mouse fazendo de dedo: godot --path . -- --toque

const SEGURA_S := 0.55  # segurando um item da barra, larga um a cada tanto
const GIRO := 1.5
const PINCA := 45.0     # pixels de pinça por passo de zoom
const CORRE := 1.12     # passou da borda do direcional
const FOLGA := 18.0     # tremida de dedo parado, em pixels: ainda não é arrastar
const MENU := 1.15      # as telas crescem: letra de PC fica miúda no aparelho
const VERBOS := {"axe": "Cortar", "pick": "Minerar", "hoe": "Arar", "spear": "Atacar", "sword": "Atacar"}
const TECLAS := {"girar": KEY_R, "mochila": KEY_TAB, "camera": KEY_V, "pausa": KEY_ESCAPE}
const ANDAR := {"mover_esquerda": Vector2.LEFT, "mover_direita": Vector2.RIGHT, "mover_frente": Vector2.UP, "mover_tras": Vector2.DOWN}

static var usando := OS.has_feature("mobile") or "--toque" in OS.get_cmdline_user_args()
static var _voltou_em := -1000  # ms
static var mira := Vector2.ZERO  # o último dedo no mundo: na visão de cima é pra onde se aponta
static var apontando := false  # no modo touch, um dedo está mirando

var jogador: Jogador
var _barra: Barra
var _nos: Dictionary = {}    # nome -> DesenhoToque
var _dedos: Dictionary = {}  # qual dedo -> {nome, onde, acao, de, girando}; nome "" = no mundo
var _direto := ToqueDireto.new(self)
var _no_vidro: Dictionary = {}
var _larga_em := 0.0
var _pinca := 0.0

# Folga dos lados: o corte da câmera e o canto redondo do aparelho.
static func recuo() -> float:
	if not OS.has_feature("mobile"):
		return 40.0
	var tela := Vector2(DisplayServer.window_get_size())
	var livre := Rect2(DisplayServer.get_display_safe_area())
	var corte := maxf(livre.position.x, tela.x - livre.end.x)
	return maxf(40.0, corte * maxf(1280.0 / tela.x, 720.0 / tela.y))

# O modo touch: sem cruz nem botão de bater, a mira é o dedo.
static func direto() -> bool:
	return usando and Opcoes.pegar("modo_toque") == 1

# É o botão voltar do Android? Ele avisa duas vezes por aperto; só a primeira vale.
static func voltou(oque: int) -> bool:
	if oque != NOTIFICATION_WM_GO_BACK_REQUEST or Time.get_ticks_msec() - _voltou_em < 200:
		return false
	_voltou_em = Time.get_ticks_msec()
	return true

static func se_coloca(id: StringName) -> bool:
	return id == &"terra" or id == Fiacao.FIO or Construcao.conhece(id)

func montar(barra: Barra) -> void:
	_barra = barra
	jogador = barra.jogador
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: Array in [["direcional", 224], ["agir", 168, true], ["quebrar", 112], ["girar", 112], ["pular", 112], ["rolar", 112], ["mochila", 96], ["camera", 80], ["pausa", 80]]:
		_nos[b[0]] = DesenhoToque.new(b[0], b[1], b.size() > 2)
		add_child(_nos[b[0]])
	_nos["quebrar"].texto = "Quebrar"
	add_child(_direto)
	barra.acao.set_anchors_preset(Control.PRESET_TOP_LEFT)
	barra.acao.add_theme_font_size_override("font_size", 24)
	barra.acao.add_theme_stylebox_override("normal", Estilo.caixa(Color("#2a1c12e6"), Estilo.OURO, 3, 34))
	if "--toque" in OS.get_cmdline_user_args():
		for acao: String in ["usar", "quebrar", "colocar", "girar"]:  # o mouse é dedo, não clique
			InputMap.action_erase_events(acao)
		Input.emulate_touch_from_mouse = true

func _ready() -> void:
	Input.emulate_mouse_from_touch = false
	get_viewport().size_changed.connect(_ajeitar)
	_ajeitar()

func _exit_tree() -> void:
	_soltar_tudo()
	get_window().content_scale_factor = 1.0
	Input.emulate_mouse_from_touch = true

func _notification(oque: int) -> void:
	if voltou(oque):
		_tecla(KEY_ESCAPE)

func _ajeitar() -> void:
	arrumar(get_viewport().get_visible_rect().size)

func arrumar(tela: Vector2) -> void:
	var m := recuo()
	var agir := tela - Vector2(m + 84, 136)
	var sem := direto()  # os dois que ficam vão pro canto dos que somem
	for par: Array in [["agir", agir], ["pular", agir if sem else agir + Vector2(-150, -75)],
			["rolar", agir + (Vector2(-122, -45) if sem else Vector2(-268, -110))],
			["quebrar", agir + Vector2(-35, -165)], ["girar", agir + (Vector2(0, -135) if sem else Vector2(-165, -205))],
			["direcional", Vector2(m + 122, tela.y - 164)], ["mochila", Vector2(tela.x / 2.0 + 330, tela.y - 67)],
			["pausa", Vector2(tela.x - m - 40, 56)], ["camera", Vector2(tela.x - m - 132, 56)]]:
		_nos[par[0]].position = par[1] - _nos[par[0]].size / 2.0

func lugar(nome: String) -> Rect2:
	if _nos.has(nome):
		return Rect2(_nos[nome].position, _nos[nome].size)
	return _outro(nome).get_global_rect()

func centro(nome: String) -> Vector2:
	return lugar(nome).get_center()

func a_vista(nome: String) -> bool:
	return (_nos[nome] if _nos.has(nome) else _outro(nome)).visible

func _outro(nome: String) -> Control:
	match nome:
		"usar":
			return _barra.acao
		"objetivo":
			return _barra.painel
	return _barra.slots[int(nome.trim_prefix("slot"))]

func _em(onde: Vector2) -> String:
	for nome: String in _nos:
		if _nos[nome].visible and onde.distance_to(centro(nome)) < _nos[nome].size.x * 0.56:
			return nome
	for nome: String in ["usar", "objetivo", "slot0", "slot1", "slot2", "slot3", "slot4", "slot5"]:
		if a_vista(nome) and lugar(nome).grow(3 if nome.begins_with("slot") else 14).has_point(onde):
			return nome
	return ""

func _input(event: InputEvent) -> void:
	var toque := event as InputEventScreenTouch
	if toque != null:
		if toque.pressed:
			_no_vidro[toque.index] = true
		else:
			_no_vidro.erase(toque.index)
	if Jogo.pausado:
		return
	if toque != null:
		if toque.pressed:
			_encostou(toque.index, toque.position)
		else:
			if not toque.canceled:
				_direto.soltou(toque.index)
			_soltou(toque.index)
	elif event is InputEventScreenDrag:
		_arrastou(event.index, event.position, event.relative)
	elif not event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()

func _encostou(i: int, onde: Vector2) -> void:
	_soltou(i)
	var nome := _em(onde)
	var sozinho := _no_mundo().is_empty()
	_dedos[i] = {"nome": nome, "onde": onde, "acao": "", "de": onde, "girando": nome == "" and not direto()}
	if _nos.has(nome):
		_nos[nome].apertado = true
	match nome:
		"":
			if direto():
				_direto.encostou(i, onde, sozinho)
			else:
				mira = onde
		"direcional":
			_empurrar(onde)
		"agir":
			apertar(i, "colocar" if se_coloca(jogador.mao()) else "quebrar")
		"quebrar", "pular", "rolar":
			apertar(i, nome)
		"usar":
			_barra.acao.pressed.emit()
		"objetivo":
			_barra.painel.alternar()
			Jogo.progressao.marcar("dica:jornada")
		"girar", "mochila", "camera", "pausa":
			_tecla(TECLAS[nome])
		_:
			jogador.selecionar(int(nome.trim_prefix("slot")))
			_larga_em = SEGURA_S

func apertar(i: int, acao: String) -> void:
	_dedos[i]["acao"] = acao
	Input.action_press(acao)

func _soltou(i: int) -> void:
	if not _dedos.has(i):
		return
	var d: Dictionary = _dedos[i]
	_dedos.erase(i)
	if d["acao"] != "":
		Input.action_release(d["acao"])
	if _nos.has(d["nome"]):
		_nos[d["nome"]].apertado = false
	if d["nome"] == "direcional":
		_empurrar(centro("direcional"))
	_larga_em = 0.0
	_pinca = 0.0

func _soltar_tudo() -> void:
	for i: int in _dedos.keys():
		_soltou(i)
	_direto.parar()

# Os dedos que olham em volta: fora os dos botões e o que está quebrando.
func _no_mundo() -> Array:
	return _dedos.keys().filter(func(k: int) -> bool: return _dedos[k]["nome"] == "" and _dedos[k]["acao"] == "")

func _arrastou(i: int, onde: Vector2, quanto: Vector2) -> void:
	if not _dedos.has(i):
		return
	var d: Dictionary = _dedos[i]
	var olhos := _no_mundo()
	var antes: float = _dedos[olhos[0]]["onde"].distance_to(_dedos[olhos[1]]["onde"]) if olhos.size() == 2 else 0.0
	d["onde"] = onde
	if d["nome"] == "direcional":
		_empurrar(onde)
	elif i in olhos and olhos.size() == 2:
		_pinca += _dedos[olhos[0]]["onde"].distance_to(_dedos[olhos[1]]["onde"]) - antes
		if absf(_pinca) > PINCA:
			jogador.camera_rig.aproximar(int(signf(_pinca)))
			_pinca = 0.0
	elif i in olhos and olhos.size() == 1 or d["acao"] in ["quebrar", "colocar"]:  # quem bate também olha
		d["girando"] = d["girando"] or onde.distance_to(d["de"]) > FOLGA
		_direto.arrastou(i, onde, d["girando"])
		if d["girando"]:
			jogador.camera_rig.girar(quanto * GIRO)

func _empurrar(onde: Vector2) -> void:
	var raio: float = _nos["direcional"].size.x / 2.0
	var v := (onde - centro("direcional")) / raio
	_nos["direcional"].pino = v.limit_length(0.62) * raio
	for acao: String in ANDAR:
		var forca := v.normalized().dot(ANDAR[acao]) if v.length() > 0.2 else 0.0
		if forca > 0.01:
			Input.action_press(acao, forca)
		else:
			Input.action_release(acao)
	if v.length() > CORRE:
		Input.action_press("correr")
	else:
		Input.action_release("correr")

func _tecla(qual: Key) -> void:
	for apertou: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = qual
		e.physical_keycode = qual
		e.pressed = apertou
		Input.parse_input_event(e)

func _process(dt: float) -> void:
	visible = not Jogo.pausado
	var letra := MENU if Jogo.pausado else 1.0
	if get_window().content_scale_factor != letra:
		get_window().content_scale_factor = letra
	if Jogo.pausado:
		_soltar_tudo()
		Input.emulate_mouse_from_touch = true
		return
	if _no_vidro.is_empty():  # com o dedo encostado o Godot perderia a conta de quem é o mouse
		Input.emulate_mouse_from_touch = false
	if _larga_em > 0:
		_larga_em -= dt
		if _larga_em <= 0:
			jogador.interacao.largar()
			_larga_em = SEGURA_S
	var sem := direto()
	if _nos["agir"].visible == sem:  # trocou de modo nas opções
		_nos["agir"].visible = not sem
		_ajeitar()
	var id := jogador.mao()
	_nos["agir"].figura = Dados.icone(id) if id != &"" else null
	_nos["agir"].texto = _verbo(id)
	_nos["quebrar"].visible = se_coloca(id) and not sem
	_nos["girar"].visible = Construcao.conhece(id)
	_nos["rolar"].modulate.a = 1.0 if jogador.rolamento.pode() else 0.45
	_nos["direcional"].folego = jogador.estamina / jogador.estamina_max
	var acao := _barra.acao
	acao.size = Vector2(maxf(230.0, acao.get_combined_minimum_size().x + 30.0), 68)
	var acima: String = ("girar" if a_vista("girar") else "pular") if sem else "quebrar" if se_coloca(id) else "agir"
	acao.position = Vector2(get_viewport().get_visible_rect().size.x - recuo() - acao.size.x, lugar(acima).position.y - 88.0)

func _verbo(id: StringName) -> String:
	var item := Dados.item(id)
	if se_coloca(id):
		return "Colocar"
	if jogador.alvo.get("bicho") != null:
		return "Atacar"
	if item.has("food"):
		return "Comer"
	if item.has("seed") and jogador.alvo.get("objeto") is Estrutura and jogador.alvo["objeto"].tipo == "canteiro":
		return "Plantar"
	return VERBOS.get(item.get("tool", ""), "Bater")
