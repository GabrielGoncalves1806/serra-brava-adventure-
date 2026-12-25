extends Control
class_name ItemNoMouse
# A pilha que está presa na ponta do mouse, por cima de tudo.

const LADO := 58.0

var _jogador: Jogador
var _figura := TextureRect.new()
var _conta := Label.new()

func _init(dono: Jogador) -> void:
	_jogador = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 10
	size = Vector2(LADO, LADO)
	_figura.set_anchors_preset(Control.PRESET_FULL_RECT)
	_figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_conta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_conta.add_theme_constant_override("outline_size", 6)
	_conta.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_figura)
	add_child(_conta)

func _process(_dt: float) -> void:
	var preso: Variant = _jogador.inventario.preso
	visible = preso != null
	if visible:
		_figura.texture = Dados.icone(preso["id"])
		_conta.text = "" if preso["n"] == 1 else str(preso["n"])
		position = get_global_mouse_position() - size / 2.0
