extends CanvasLayer
class_name TelaDiario
# A página do diário aberta. Abre ao ler uma no mundo, ou pela aba da mochila, e aí fica por cima dela.

const PAPEL := Color("#efe2bf")
const DOBRA := Color("#c9b283")
const TINTA := Color("#3d2b1c")

var texto := Label.new()
var _titulo := Label.new()
var _numero := Label.new()
var _de_menu := false  # veio da mochila: ao fechar, o jogo continua parado

func _ready() -> void:
	layer = 4
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var folha := PanelContainer.new()
	var papel := Estilo.caixa(PAPEL, DOBRA, 3, 6)
	papel.set_content_margin_all(38)
	papel.shadow_color = Color(0, 0, 0, 0.5)
	papel.shadow_size = 20
	folha.add_theme_stylebox_override("panel", papel)
	centro.add_child(folha)
	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size.x = 1000 if Toque.usando else 540  # deitada e baixa, a tela do celular pede folha larga
	coluna.add_theme_constant_override("separation", 18)
	folha.add_child(coluna)
	for par: Array in [[_titulo, 30], [texto, 20], [_numero, 15]]:
		var l: Label = par[0]
		l.add_theme_font_size_override("font_size", par[1])
		l.add_theme_color_override("font_color", TINTA if l != _numero else Color(TINTA, 0.75))
		coluna.add_child(l)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_constant_override("line_spacing", 6)
	var guardar := Button.new()
	guardar.text = "Guardar"
	guardar.focus_mode = Control.FOCUS_NONE
	guardar.size_flags_horizontal = Control.SIZE_SHRINK_END
	guardar.custom_minimum_size = Vector2(140, 48)
	guardar.pressed.connect(fechar)
	if Toque.usando:  # do lado do número da página, pra caber na altura
		var pe := HBoxContainer.new()
		coluna.add_child(pe)
		_numero.reparent(pe)
		_numero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pe.add_child(Tamanhos.botao(guardar, 180.0))
	else:
		coluna.add_child(guardar)
	Eventos.pagina_lida.connect(ler)

# n de 1 a 6
func ler(n: int) -> void:
	var paginas := Dados.diario()
	_titulo.text = paginas[n - 1]["titulo"]
	texto.text = paginas[n - 1]["texto"]
	_numero.text = "Página %d de %d · achada %s" % [n, paginas.size(), paginas[n - 1]["onde"]]
	Jogo.progressao.marcar("pagina:%d" % n)
	_de_menu = Jogo.pausado
	visible = true
	if not _de_menu:
		get_tree().set_group("so_jogando", "visible", false)
		Jogo.pausar(true)
		Sons.tocar("pegar")

func fechar() -> void:
	visible = false
	if not _de_menu:
		get_tree().set_group("so_jogando", "visible", true)
		Jogo.pausar(false)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	for tecla: String in ["ui_cancel", "interagir", "inventario"]:
		if event.is_action_pressed(tecla):
			fechar()
			get_viewport().set_input_as_handled()
			return
