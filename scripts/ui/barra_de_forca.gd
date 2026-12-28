extends Control
class_name BarraDeForca
# A conta da rede numa barra só: a moldura é o que se gera, o uso enche por dentro, e o que falta sai pra fora em vermelho.

const GERA := Color("#7cc8ee")
const FOLGA := Color("#6fb85a")
const LIMITE := Color("#f2c33c")
const FALTA := Color("#e0452f")
const RISCOS_ATE := 40  # mais que isso, os risquinhos viram borrão

var gera := 0
var usa := 0

func _init(largura: float) -> void:
	custom_minimum_size = Vector2(largura, 86 if Toque.usando else 90)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func mostrar(r: Rede) -> void:
	gera = r.gera if r != null else 0
	usa = r.usa if r != null else 0
	queue_redraw()

func cor() -> Color:
	return FALTA if usa > gera else LIMITE if gera > 0 and usa >= gera * QuadroVivo.PERTO else FOLGA

func _escrever(texto: String, x: float, y: float, letra: int, tinta: Color, pra_tras: float) -> void:
	var fonte := ThemeDB.fallback_font
	var largo := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	draw_string(fonte, Vector2(clampf(x - largo * pra_tras, 0.0, maxf(0.0, size.x - largo)), y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, letra, tinta)

func _draw() -> void:
	var grande := Tamanhos.letra(25 if Toque.usando else 28)
	var miuda := Tamanhos.letra(16)
	var y := grande * 1.18
	var alto := size.y - y - 3.0
	var todo := float(maxi(1, maxi(gera, usa)))
	var marca := size.x * gera / todo
	var cheio := size.x * usa / todo
	var meio := y + alto / 2.0 + miuda * 0.34
	var diz_usa := "Usa %d" % usa
	_escrever(diz_usa, 2.0, grande * 0.86, grande, cor().lightened(0.25), 0.0)
	var depois := ThemeDB.fallback_font.get_string_size(diz_usa + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, grande).x
	var diz_gera := "Gera %d" % gera
	var largo := ThemeDB.fallback_font.get_string_size(diz_gera, HORIZONTAL_ALIGNMENT_LEFT, -1, grande).x
	_escrever(diz_gera, maxf(marca - 2.0, depois + largo), grande * 0.86, grande, GERA, 1.0)
	if gera > 0:
		draw_style_box(Estilo.caixa(Estilo.BURACO, Color.BLACK, 0, 9), Rect2(0, y, marca, alto))
	if usa > gera:  # o que passa da moldura
		var de := maxf(0.0, marca - 10.0)
		draw_style_box(Estilo.caixa(FALTA, FALTA.darkened(0.35), 3, 9), Rect2(de, y + alto * 0.12, cheio - de, alto * 0.76))
		_escrever("faltam %d" % (usa - gera), (marca + cheio) / 2.0, meio, miuda, Color.WHITE, 0.5)
	if gera == 0:
		return
	if usa > 0:
		draw_style_box(Estilo.caixa(LIMITE if usa > gera else cor(), Color.BLACK, 0, 7), Rect2(4, y + 4, maxf(6.0, minf(cheio, marca) - 8.0), alto - 8.0))
	if gera - usa >= 1 and (marca - cheio) > miuda * 5.0:
		_escrever("sobra %d" % (gera - usa), (cheio + marca) / 2.0, meio, miuda, FOLGA.lightened(0.35), 0.5)
	if gera <= RISCOS_ATE:
		for k in range(1, gera):
			var x := marca * k / gera
			draw_line(Vector2(x, y + alto * 0.74), Vector2(x, y + alto - 5.0), Color(0, 0, 0, 0.4) if k < usa else Color(1, 1, 1, 0.16), 2.0)
	var moldura := Estilo.caixa(Color.TRANSPARENT, GERA, 3, 9)
	draw_style_box(moldura, Rect2(0, y, marca, alto))
	if usa > gera:
		draw_line(Vector2(marca - 1.0, y - 5.0), Vector2(marca - 1.0, size.y), GERA, 5.0)
