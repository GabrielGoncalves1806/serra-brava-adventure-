extends VBoxContainer
class_name NomeDoPortal
# Dar nome a um portal: um campo já preenchido, e oito prontos pra quem não quer digitar.

signal guardou(nome: String)

const PRONTOS: Array[String] = ["Casa", "Caverna", "Mina", "Fábrica", "Horta", "Praia", "Serra"]

var campo := LineEdit.new()
var sugerido := Button.new()  # o do lugar

static func botao(b: Button, largura := Tamanhos.ALVO) -> Button:
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 44
	return Tamanhos.botao(b, largura)

func _init() -> void:
	add_theme_constant_override("separation", 10)
	campo.max_length = Portais.NOME_ATE
	campo.placeholder_text = "Nome"
	campo.custom_minimum_size.y = 56 if Toque.usando else 44
	campo.add_theme_font_size_override("font_size", Tamanhos.letra(19))
	campo.text_submitted.connect(func(t: String) -> void: guardou.emit(t))
	add_child(campo)
	var prontos := GridContainer.new()
	prontos.columns = 4
	for texto: String in [""] + PRONTOS:
		var b := sugerido if texto == "" else Button.new()
		b.text = texto
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: campo.text = b.text)
		prontos.add_child(botao(b))
	add_child(prontos)
	var pronto := Button.new()
	pronto.text = "Pronto"
	pronto.pressed.connect(func() -> void: guardou.emit(campo.text))
	add_child(botao(pronto))

func comecar(nome: String, do_lugar: String) -> void:
	visible = true
	campo.text = nome
	sugerido.text = do_lugar

func largar() -> void:
	campo.release_focus()
