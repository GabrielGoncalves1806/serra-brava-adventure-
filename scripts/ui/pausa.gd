extends CanvasLayer
class_name Pausa
# Esc com nada aberto.

const MENU := "Salvar e ir pro menu"
const SAIR := "Salvar e sair do jogo"

var opcoes := TelaOpcoes.new()
var editor: EditorToque  # aberto por cima das opções; null = fechado
var _painel := PanelContainer.new()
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
	_coluna.custom_minimum_size.x = 260
	_coluna.add_theme_constant_override("separation", 10)
	_painel.add_child(_coluna)
	centro.add_child(_painel)
	opcoes.visible = false
	opcoes.fechou.connect(func() -> void: _painel.visible = true)
	opcoes.arrumar.connect(_abrir_editor)
	centro.add_child(opcoes)
	var titulo := Estilo.titulo("Pausado", 28)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coluna.add_child(titulo)
	for par: Array in [["Continuar", alternar], ["Opções", _abrir_opcoes], [MENU, _sair.bind(MENU)], [SAIR, _sair.bind(SAIR)]]:
		var b := Button.new()
		b.text = par[0]
		b.pressed.connect(par[1])
		_saidas[par[0]] = b
		_coluna.add_child(Tamanhos.botao(b, 380.0))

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
	_painel.visible = false
	opcoes.visible = true

func _abrir_editor() -> void:
	visible = false
	editor = EditorToque.new()
	editor.fechou.connect(func() -> void:
		editor.queue_free()
		editor = null
		visible = true)
	get_parent().add_child(editor)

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
