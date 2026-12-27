extends VBoxContainer
class_name CadernoDePratos
# No Diário, embaixo dos peixes: os pratos. Em sombra até cozinhar o primeiro de cada; o que ele faz fica à vista, que é o que dá vontade de procurar.

const FIGURA := 52

var _grade := GridContainer.new()
var _conta := Estilo.rotulo("")

func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.columns = 2
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	add_child(_conta)
	add_child(_grade)

static func cozinhou(id: String) -> bool:
	return Jogo.progressao != null and Jogo.progressao.feito("fabricou:" + id)

func atualizar() -> void:
	for c in _grade.get_children():
		_grade.remove_child(c)
		c.queue_free()
	for id: String in Pratos.PRATOS:
		_grade.add_child(_cartao(id))
	_conta.text = "Pratos cozinhados: %d de %d" % [Pratos.PRATOS.keys().filter(cozinhou).size(), Pratos.PRATOS.size()]

func _cartao(id: String) -> Control:
	var ja := cozinhou(id)
	var cartao := PanelContainer.new()
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartao.mouse_filter = Control.MOUSE_FILTER_PASS
	var caixa := Estilo.caixa(Color("#3a2a1db0"), Estilo.BORDA_FRACA, 2, 8)
	caixa.set_content_margin_all(10)
	cartao.add_theme_stylebox_override("panel", caixa)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 12)
	cartao.add_child(linha)
	var f := FichaDoNo._figura(id, Tamanhos.lado(FIGURA))
	if not ja:
		f.modulate = Color(0.05, 0.03, 0.02, 0.9)
	linha.add_child(f)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coluna.add_theme_constant_override("separation", 2)
	coluna.add_child(Jornada.texto(Dados.nome(StringName(id)) if ja else "???", Tamanhos.letra(17), Estilo.OURO if ja else Estilo.FRACO))
	coluna.add_child(Jornada.texto(Pratos.frase(StringName(id)), Tamanhos.letra(14), Estilo.CREME))
	linha.add_child(coluna)
	return cartao
