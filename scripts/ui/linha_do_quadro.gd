extends PanelContainer
class_name LinhaDoQuadro
# Um grupo de máquinas no quadro de força: o que é, quantos são, quanto dá ou usa, e a chave.

const USA := Color("#f0a873")

var tipo := ""
var ligado := true
var chave := CheckButton.new()
var faz := Label.new()
var numero := Label.new()
var _da := false
var _femea := false
var _corpo: Array[CanvasItem] = []
var _quantos := Label.new()

func _init(g: Dictionary) -> void:
	tipo = g["tipo"]
	_da = g["da"]
	_femea = String(g["nome"]).get_slice(" ", 0).ends_with("a")
	mouse_filter = Control.MOUSE_FILTER_PASS  # senão o arrasto do dedo morre aqui
	custom_minimum_size.y = Tamanhos.ALVO if Toque.usando else 54.0
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	linha.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(linha)
	var figura := TextureRect.new()
	figura.texture = Dados.icone(StringName(tipo))
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.custom_minimum_size = Vector2.ONE * Tamanhos.lado(44)
	linha.add_child(figura)
	var nome := HBoxContainer.new()
	nome.add_theme_constant_override("separation", 10)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var escrito := TelaQuadro.letra(19, Estilo.CREME)
	escrito.text = String(g["nome"]).left(1).to_upper() + String(g["nome"]).substr(1)
	nome.add_child(escrito)
	TelaQuadro.letra(19, Estilo.FRACO, _quantos)
	nome.add_child(_quantos)
	linha.add_child(nome)
	_corpo = [figura, nome]
	linha.add_child(TelaQuadro.letra(15, _cor(), faz))
	linha.add_child(TelaQuadro.letra(26, _cor(), numero))
	var vaga := Control.new()  # sem chave, o lugar dela fica: os números continuam na mesma coluna
	vaga.custom_minimum_size = Vector2(Tamanhos.ALVO, Tamanhos.ALVO - 8.0) if Toque.usando else Vector2(52, 0)
	vaga.mouse_filter = Control.MOUSE_FILTER_PASS
	linha.add_child(vaga)
	chave.visible = g["chave"]
	chave.focus_mode = Control.FOCUS_NONE
	chave.mouse_filter = Control.MOUSE_FILTER_PASS
	chave.set_anchors_preset(Control.PRESET_FULL_RECT)
	vaga.add_child(chave)
	mostrar(g)

func _cor() -> Color:
	return BarraDeForca.GERA if _da else USA

func mostrar(g: Dictionary) -> void:
	ligado = g["ligado"]
	chave.set_pressed_no_signal(ligado)
	_quantos.text = "x%d" % g["n"] if g["n"] > 1 else ""
	var parada: bool = _da and g["forca"] == 0
	faz.text = ("desligada" if _femea else "desligado") if not ligado else ("parada" if _femea else "parado") if parada else "gera" if _da else "usa"
	numero.text = "" if not ligado or parada else str(g["forca"])
	faz.add_theme_color_override("font_color", Color(_cor(), 0.85) if ligado else Estilo.FRACO)
	for no in _corpo:
		no.modulate.a = 1.0 if ligado else 0.5
	marcar(false)

func marcar(sim: bool) -> void:
	var e := Estilo.caixa(Color("#3a2a1c") if sim else Estilo.BURACO, Color(_cor(), 0.9 if ligado else 0.35), 0, 8)
	e.set_content_margin_all(4)
	e.border_width_left = 6
	e.content_margin_left = 16
	e.content_margin_right = 14
	add_theme_stylebox_override("panel", e)
