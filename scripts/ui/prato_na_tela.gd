extends Medidor
class_name PratoNaTela
# Embaixo das barras, enquanto um prato faz efeito: o desenho dele, o que ele faz, e quanto ainda dura.

var _status: Status
var _figura := TextureRect.new()
var _diz := Label.new()
var _qual := &""

func _init(status: Status) -> void:
	super(null, Color("#b98a4c"), Vector2(190, 24))
	_status = status
	max_value = 1.0
	step = 0.0
	visible = false
	_figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figura.size = Vector2.ONE * 36
	_figura.position = Vector2(-39, -6)
	add_child(_figura)
	Estilo.contorno(_diz)
	_diz.add_theme_font_size_override("font_size", 15)
	_diz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_diz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diz.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_diz)

func _process(dt: float) -> void:
	visible = _status.prato != &""
	if not visible:
		_qual = &""
		return
	if _status.prato != _qual:
		_qual = _status.prato
		_figura.texture = Dados.icone(_qual)
		_diz.text = Pratos.nome(_qual)
	value = _status.prato_por / Pratos.dura(_qual)
	super(dt)

# O retângulo de tudo, com o desenho e a frase.
func ocupa() -> Rect2:
	return get_global_rect().merge(_figura.get_global_rect()).merge(_diz.get_global_rect())
