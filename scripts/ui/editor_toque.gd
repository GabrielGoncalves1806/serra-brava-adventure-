extends CanvasLayer
class_name EditorToque
# Arrumar os botões do celular: arrasta, muda de tamanho, guarda. Cópias por cima do jogo parado; o de verdade obedece depois.

signal fechou

const PASSO := 0.1

var _modo := int(Toque.direto())
var _fundo := Control.new()
var _nos: Dictionary = {}  # nome -> DesenhoToque
var _pegar := Label.new()
var _ajuda := Label.new()
var _escolhido := ""
var _arrastando := false
var _de := Vector2.ZERO    # onde o dedo encostou
var _antes: Array = []     # o ajuste de quando encostou, pra voltar

func _init() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	Toque.editando = true
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.gui_input.connect(_mexer)
	_fundo.draw.connect(_desenhar_fundo)
	add_child(_fundo)
	for nome: String in LugaresToque.todos(Vector2(1280, 720), _modo):
		_nos[nome] = DesenhoToque.new(nome, LugaresToque.LADOS[nome], nome == "agir")
		_fundo.add_child(_nos[nome])
	if _nos.has("agir"):
		_nos["agir"].texto = "Agir"
		_nos["quebrar"].texto = "Quebrar"
	_pegar.text = "Pegar"
	_pegar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pegar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pegar.add_theme_font_size_override("font_size", 24)
	_fundo.add_child(_pegar)
	_montar_painel()

func _montar_painel() -> void:
	var placa := PanelContainer.new()
	placa.add_theme_stylebox_override("panel", Estilo.painel(12))
	placa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	placa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	placa.offset_top = 150
	var coluna := VBoxContainer.new()
	placa.add_child(coluna)
	_ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ajuda.text = "Arraste os botões pra onde quiser"
	coluna.add_child(_ajuda)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 10)
	coluna.add_child(linha)
	for par: Array in [["Menor", menor], ["Maior", maior], ["Voltar ao padrão", padrao], ["Pronto", fechar]]:
		var b := Button.new()
		b.text = par[0]
		b.custom_minimum_size.y = 52
		b.pressed.connect(par[1])
		linha.add_child(b)
	add_child(placa)

func _exit_tree() -> void:
	Toque.editando = false

func _notification(oque: int) -> void:
	if Toque.voltou(oque):
		fechar()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()

func _tela() -> Vector2:
	return get_viewport().get_visible_rect().size

func lugar(nome: String) -> Rect2:
	# com todos à vista, como quando se tem construção na mão
	return LugaresToque.usar(_tela(), _modo, true) if nome == "usar" else LugaresToque.todos(_tela(), _modo)[nome]

func _process(_dt: float) -> void:
	var lugares := LugaresToque.todos(_tela(), _modo)
	for nome: String in _nos:
		_nos[nome].position = lugares[nome].position
		_nos[nome].size = lugares[nome].size
		_nos[nome].apertado = nome == _escolhido
	var pegar := lugar("usar")
	_pegar.position = pegar.position
	_pegar.size = pegar.size
	_pegar.add_theme_stylebox_override("normal", Estilo.caixa(Color("#2a1c12e6"), Color.WHITE if _escolhido == "usar" else Estilo.OURO, 3, 34))
	var bate := _escolhido != "" and _arrastando and LugaresToque.bate(_escolhido, _tela(), _modo)
	for nome: String in _nos:
		_nos[nome].modulate = Color(1.6, 0.5, 0.45) if bate and nome == _escolhido else Color.WHITE
	_pegar.modulate = Color(1.6, 0.5, 0.45) if bate and _escolhido == "usar" else Color.WHITE
	_fundo.queue_redraw()

func _desenhar_fundo() -> void:
	_fundo.draw_rect(Rect2(Vector2.ZERO, _fundo.size), Color(0, 0, 0, 0.45))
	var barra := LugaresToque.barra(_tela())
	_fundo.draw_style_box(Estilo.placa(), barra)
	_fundo.draw_string(ThemeDB.fallback_font, Vector2(barra.position.x, barra.get_center().y + 7), "Barra de itens", HORIZONTAL_ALIGNMENT_CENTER, barra.size.x, 20, Estilo.FRACO)

func _qual(onde: Vector2) -> String:
	for nome: String in _nos:
		if onde.distance_to(lugar(nome).get_center()) < lugar(nome).size.x * 0.56:
			return nome
	return "usar" if lugar("usar").has_point(onde) else ""

# Na tela de menus o dedo já chega como mouse.
func _mexer(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_escolhido = _qual(event.position)
			_arrastando = _escolhido != ""
			if _arrastando:
				_de = event.position
				_antes = _agora()
				_ajuda.text = "Arraste os botões pra onde quiser"
		elif _arrastando:
			_arrastando = false
			_conferir("Aí já tem outro botão")
	elif event is InputEventMouseMotion and _arrastando:
		LugaresToque.arrumar(_modo, _escolhido, _antes[0] + event.position - _de, _antes[1])

# O ajuste que vale, já sem o que a beirada da tela cortou: senão o botão demora a voltar da beirada.
func _agora() -> Array:
	var a := LugaresToque.ajuste(_modo, _escolhido)
	var aqui := lugar(_escolhido).get_center()
	LugaresToque.arrumar(_modo, _escolhido, Vector2.ZERO, a[1])
	var padrao_dele := lugar(_escolhido).get_center()
	LugaresToque.arrumar(_modo, _escolhido, aqui - padrao_dele, a[1])
	return LugaresToque.ajuste(_modo, _escolhido)

func _conferir(motivo: String) -> void:
	if LugaresToque.bate(_escolhido, _tela(), _modo):
		LugaresToque.arrumar(_modo, _escolhido, _antes[0], _antes[1])
		_ajuda.text = motivo

func _mudar_tamanho(quanto: float) -> void:
	if _escolhido == "" or _escolhido == "usar":
		_ajuda.text = "Toque num botão redondo antes"
		return
	_antes = _agora()
	LugaresToque.arrumar(_modo, _escolhido, _antes[0], _antes[1] + quanto)
	_conferir("Não cabe maior aqui: arraste pra um lugar mais livre")

func maior() -> void:
	_mudar_tamanho(PASSO)

func menor() -> void:
	_mudar_tamanho(-PASSO)

func padrao() -> void:
	LugaresToque.desarrumar(_modo)
	_escolhido = ""
	_ajuda.text = "Voltou tudo pro lugar"

func fechar() -> void:
	if _arrastando:
		_arrastando = false
		_conferir("")
	Toque.editando = false
	Opcoes.guardar()
	fechou.emit()
