extends CanvasLayer
class_name Pausa
# Esc com nada aberto.

const MENU := "Salvar e ir pro menu"
const SAIR := "Salvar e sair do jogo"

var opcoes := TelaOpcoes.new()
var _coluna := VBoxContainer.new()
var _saidas: Dictionary = {}  # texto -> Button
var _avisado := false  # já disse que não salvou

func _ready() -> void:
	layer = 2
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_coluna.custom_minimum_size.x = 240
	centro.add_child(_coluna)
	opcoes.visible = false
	opcoes.fechou.connect(func() -> void: _coluna.visible = true)
	centro.add_child(opcoes)
	var titulo := Label.new()
	titulo.text = "Pausado"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	_coluna.add_child(titulo)
	for par: Array in [["Continuar", alternar], ["Opções", _abrir_opcoes], [MENU, _sair.bind(MENU)], [SAIR, _sair.bind(SAIR)]]:
		var b := Button.new()
		b.text = par[0]
		b.pressed.connect(par[1])
		_saidas[par[0]] = b
		_coluna.add_child(b)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (visible or not Jogo.pausado):
		if opcoes.visible:
			opcoes.fechar()
		else:
			alternar()
		get_viewport().set_input_as_handled()

func alternar() -> void:
	visible = not visible
	Jogo.pausar(visible)
	_avisado = false
	for texto: String in _saidas:
		_saidas[texto].text = texto

func _abrir_opcoes() -> void:
	_coluna.visible = false
	opcoes.visible = true

# Não conseguiu salvar: avisa e só sai no segundo clique.
func _sair(pra: String) -> void:
	if Salvar.salvar() != OK and not _avisado:
		_avisado = true
		_saidas[pra].text = "Não salvou! Sair mesmo assim?"
	elif pra == SAIR:
		get_tree().quit()
	else:
		Jogo.pausar(false)
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
