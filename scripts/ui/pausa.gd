extends CanvasLayer
class_name Pausa
# Esc com nada aberto.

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
	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size.x = 240
	centro.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "Pausado"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	coluna.add_child(titulo)
	for par: Array in [["Continuar", alternar], ["Salvar e sair", _sair]]:
		var b := Button.new()
		b.text = par[0]
		b.pressed.connect(par[1])
		coluna.add_child(b)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (visible or not Jogo.pausado):
		alternar()
		get_viewport().set_input_as_handled()

func alternar() -> void:
	visible = not visible
	Jogo.pausar(visible)

func _sair() -> void:
	Salvar.salvar()
	get_tree().quit()
