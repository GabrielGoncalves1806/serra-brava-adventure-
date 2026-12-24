extends ProgressBar
class_name Medidor
# Barra de vida, fome ou fôlego: ícone, fundo escuro e cor cheia. Pulsa quando está acabando.

const ACABANDO := 0.25

func _init(icone: Texture2D, cor: Color, tamanho := Vector2(190, 18)) -> void:
	custom_minimum_size = tamanho
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pintar(self, cor)
	if icone == null:
		return
	var figura := TextureRect.new()
	figura.texture = icone
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figura.size = Vector2.ONE * (tamanho.y + 10)
	figura.position = Vector2(-tamanho.y - 14, -5)
	add_child(figura)

# Mesmo estilo dos quadradinhos da barra de itens.
static func pintar(barra: ProgressBar, cor: Color) -> void:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.1, 0.12, 0.14, 0.75)
	fundo.border_color = Color(1, 1, 1, 0.18)
	fundo.set_border_width_all(1)
	fundo.set_corner_radius_all(5)
	fundo.set_expand_margin_all(2)
	barra.add_theme_stylebox_override("background", fundo)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor
	cheio.border_color = cor.lightened(0.35)
	cheio.border_width_top = 2
	cheio.set_corner_radius_all(4)
	barra.add_theme_stylebox_override("fill", cheio)

func _process(_dt: float) -> void:
	var baixo := value < max_value * ACABANDO
	modulate = Color.WHITE.lerp(Color(1.6, 1.6, 1.6), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)) if baixo else Color.WHITE
