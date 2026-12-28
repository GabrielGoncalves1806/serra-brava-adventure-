extends ProgressBar
class_name Medidor
# Barra de vida, fome ou fôlego: ícone, fundo escuro e cor cheia. Pulsa quando está acabando.

const ACABANDO := 0.25

var marca := -1.0  # de 0 a 1: um risco neste ponto da barra; -1 = sem

# O ponto que importa nesta barra (na fome, de onde a vida volta a subir).
func marcar(onde: float) -> void:
	marca = onde
	queue_redraw()

func _draw() -> void:
	if marca < 0.0:
		return
	var x := roundf(size.x * marca)
	draw_rect(Rect2(x - 2.0, -2.0, 4.0, size.y + 4.0), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(x - 1.0, -2.0, 2.0, size.y + 4.0), Color(1, 1, 1, 0.9))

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
	var fundo := Estilo.caixa(Estilo.BURACO, Estilo.BORDA_FRACA, 2, 6)
	fundo.set_expand_margin_all(3)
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
