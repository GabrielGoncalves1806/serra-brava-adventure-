extends PanelContainer
class_name CartaoReceita

signal pedido(receita: Dictionary)

var receita: Dictionary
var botao := Button.new()
var motivo := Label.new()
var _materiais: Dictionary = {}  # id -> Label

func _init(r: Dictionary) -> void:
	receita = r
	mouse_filter = Control.MOUSE_FILTER_PASS  # o arrasto do dedo passa pra lista, que rola
	botao.mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("panel", Estilo.placa())
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	linha.add_child(_icone(StringName(r["saida"]), 44))
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nome := Label.new()
	nome.text = Dados.nome(StringName(r["saida"])) + (" × %d" % r["qtd"] if int(r["qtd"]) > 1 else "")
	nome.add_theme_font_size_override("font_size", 18)
	meio.add_child(nome)
	if r["desc"] != "":
		var desc := Label.new()
		desc.text = r["desc"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.modulate.a = 0.65
		meio.add_child(desc)
	var custo := HFlowContainer.new()
	custo.add_theme_constant_override("h_separation", 14)
	for id: String in r["custo"]:
		var par := HBoxContainer.new()
		par.add_child(_icone(StringName(id), 20))
		_materiais[id] = Label.new()
		par.add_child(_materiais[id])
		custo.add_child(par)
	meio.add_child(custo)
	motivo.modulate = Color("#ffb4a2")
	meio.add_child(motivo)
	linha.add_child(meio)
	botao.text = "Fabricar"
	botao.focus_mode = Control.FOCUS_NONE
	botao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botao.pressed.connect(func() -> void: pedido.emit(receita))
	linha.add_child(botao)
	add_child(linha)

func atualizar(inv: Inventario, estacoes: Array) -> void:
	for id: String in _materiais:
		var tem := inv.contar(StringName(id))
		var precisa := int(receita["custo"][id])
		_materiais[id].text = "%d/%d %s" % [tem, precisa, Dados.nome(StringName(id))]
		_materiais[id].modulate = Color.WHITE if tem >= precisa else Color("#ff8a75")
	motivo.text = Craft.motivo(receita, inv, estacoes)
	motivo.visible = motivo.text != ""
	botao.disabled = motivo.visible

func _icone(id: StringName, lado: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Dados.icone(id)
	t.custom_minimum_size = Vector2(lado, lado)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t
