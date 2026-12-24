extends ScrollContainer
class_name Jornada
# Aba da mochila com todos os objetivos, por era. A tecla J abre direto nela.

const AMARELO := Color("#ffd166")
const VERDE := Color("#7bd88f")
const ABA := 2

var _mochila: Mochila
var _lista := VBoxContainer.new()

func montar(dona: Mochila) -> void:
	_mochila = dona
	name = "Jornada"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	add_child(_lista)

# Escuta mesmo escondida; digitando na busca, J é só uma letra.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.physical_keycode != KEY_J or _mochila.busca.has_focus():
		return
	if _mochila.visible and _mochila.abas.current_tab == ABA:
		_mochila.fechar()
	elif _mochila.visible or not Jogo.pausado:
		_mochila.abrir()
		_mochila.abas.current_tab = ABA
		Jogo.progressao.marcar("dica:jornada")
	else:
		return
	get_viewport().set_input_as_handled()

func atualizar() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	var era := ""
	var atual: Dictionary = Jogo.progressao.atual()
	for o: Dictionary in Dados.objetivos():
		if o["era"] != era:
			era = o["era"]
			_lista.add_child(texto(era, 19, AMARELO))
		_lista.add_child(_cartao(o, o == atual))

func _cartao(o: Dictionary, e_atual: bool) -> Control:
	var concluido := Jogo.concluidos.has(o["id"])
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", caixa(e_atual))
	var coluna := VBoxContainer.new()
	painel.add_child(coluna)
	var topo := HBoxContainer.new()
	var nome := texto(o["name"], 17, VERDE if concluido else Color.WHITE)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(nome)
	var feitos := range(o["passos"].size()).filter(func(i: int) -> bool: return Jogo.progressao.passo_feito(o["id"], i)).size()
	var conta := texto("Em breve" if o.get("em_breve", false) else "%d de %d" % [feitos, o["passos"].size()], 14, Color(1, 1, 1, 0.6))
	conta.size_flags_horizontal = Control.SIZE_SHRINK_END
	conta.autowrap_mode = TextServer.AUTOWRAP_OFF
	topo.add_child(conta)
	coluna.add_child(topo)
	if not concluido:
		coluna.add_child(texto(o["desc"], 14, Color(1, 1, 1, 0.65)))
		for i in o["passos"].size():
			coluna.add_child(passo(o["passos"][i], Jogo.progressao.passo_feito(o["id"], i)))
	var libera := Progressao.libera(o["id"])
	if not libera.is_empty():
		coluna.add_child(icones(libera, "Liberou" if concluido else "Libera"))
	painel.modulate.a = 0.45 if o.get("em_breve", false) else 1.0
	return painel

static func texto(oque: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = oque
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

# Quadradinho e texto; cheio e apagado quando já foi feito.
static func passo(oque: String, feito: bool) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marca := Panel.new()
	marca.custom_minimum_size = Vector2(13, 13)
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = VERDE if feito else Color(1, 1, 1, 0.06)
	estilo.border_color = VERDE if feito else Color(1, 1, 1, 0.55)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	marca.add_theme_stylebox_override("panel", estilo)
	linha.add_child(marca)
	linha.add_child(texto(oque, 15, Color(1, 1, 1, 0.5) if feito else Color.WHITE))
	return linha

static func icones(receitas: Array, titulo: String) -> Control:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := texto(titulo, 13, Color(1, 1, 1, 0.6))
	t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	linha.add_child(t)
	for id: String in receitas:
		var i := TextureRect.new()
		i.texture = Dados.icone(StringName(id))
		if i.texture == null:  # segunda receita do mesmo item (tabua_1)
			i.free()
			continue
		i.tooltip_text = Dados.nome(StringName(id))
		i.custom_minimum_size = Vector2(30, 30)
		i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		linha.add_child(i)
	return linha

static func caixa(destaque: bool) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = Color(0.1, 0.12, 0.14, 0.75)
	c.border_color = AMARELO if destaque else Color(1, 1, 1, 0.18)
	c.set_border_width_all(2 if destaque else 1)
	c.set_corner_radius_all(6)
	c.set_content_margin_all(10)
	return c
