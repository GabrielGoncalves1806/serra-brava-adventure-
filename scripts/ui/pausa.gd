extends CanvasLayer
class_name Pausa
# Esc com nada aberto.

var opcoes := TelaOpcoes.new()
var _coluna := VBoxContainer.new()
var _mundo_novo_btn: Button
var _mundo_novo_confirmando := false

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
	for par: Array in [["Continuar", alternar], ["Opções", _abrir_opcoes], ["Mundo novo", _mundo_novo], ["Salvar e sair", _sair]]:
		var b := Button.new()
		b.text = par[0]
		b.pressed.connect(par[1])
		if par[0] == "Mundo novo":
			_mundo_novo_btn = b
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
	_mundo_novo_confirmando = false
	if _mundo_novo_btn != null:
		_mundo_novo_btn.text = "Mundo novo"

func _abrir_opcoes() -> void:
	_coluna.visible = false
	opcoes.visible = true

func _mundo_novo() -> void:
	if _mundo_novo_confirmando:
		Salvar.comecar("", randi_range(1, 99999))
		Jogo.pausar(false)
		get_tree().reload_current_scene()
	else:
		_mundo_novo_confirmando = true
		_mundo_novo_btn.text = "Clique de novo pra confirmar"

func _sair() -> void:
	Salvar.salvar()
	get_tree().quit()
