extends VBoxContainer
class_name CadernoDePesca
# No Diário, embaixo dos bichos: um cartão por água. Cada peixe em sombra até o primeiro; a hora em que ele aparece e a chance do raro ficam à vista, que é o que dá vontade de ir atrás.

const FIGURA := 44
const HORA := {"": "a qualquer hora", "dia": "de dia", "noite": "de noite"}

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

static func pescou(id: StringName) -> bool:
	return Jogo.progressao != null and Jogo.progressao.feito("pescou:" + id)

func atualizar() -> void:
	for c in _grade.get_children():
		_grade.remove_child(c)
		c.queue_free()
	for onde: String in Peixes.LUGARES:
		_grade.add_child(_cartao(onde))
	_conta.text = "Peixes pescados: %d de %d" % [Peixes.PEIXES.keys().filter(pescou).size(), Peixes.PEIXES.size()]

func _cartao(onde: String) -> Control:
	var cartao := PanelContainer.new()
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartao.mouse_filter = Control.MOUSE_FILTER_PASS
	var caixa := Estilo.caixa(Color("#3a2a1db0"), Estilo.BORDA_FRACA, 2, 8)
	caixa.set_content_margin_all(10)
	cartao.add_theme_stylebox_override("panel", caixa)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 6)
	cartao.add_child(coluna)
	var l: Dictionary = Peixes.LUGARES[onde]
	coluna.add_child(Jornada.texto(l["nome"], Tamanhos.letra(18), Estilo.OURO))
	for x: Array in l["peixes"]:
		coluna.add_child(_linha(x[0], HORA[Peixes.PEIXES[x[0]]["quando"]], Estilo.CREME))
	coluna.add_child(_linha(l["raro"], Raros.por_cento(l["chance"]), Saque.COR[Raros.raridade(l["raro"])]))
	return cartao

func _linha(id: StringName, do_lado: String, cor: Color) -> Control:
	var ja := pescou(id)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 10)
	var f := FichaDoNo._figura(String(id), Tamanhos.lado(FIGURA))
	if not ja:
		f.modulate = Color(0.05, 0.03, 0.02, 0.9)
	linha.add_child(f)
	var nome := Jornada.texto(Peixes.nome(id) if ja else "???", Tamanhos.letra(15), cor if ja else Estilo.FRACO)
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(nome)
	var quando := Jornada.texto(do_lado, Tamanhos.letra(14), cor if Peixes.e_raro(id) else Estilo.FRACO)
	quando.autowrap_mode = TextServer.AUTOWRAP_OFF
	quando.size_flags_horizontal = Control.SIZE_SHRINK_END
	quando.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(quando)
	return linha
