extends Control
class_name DesenhoToque
# Um botão redondo do Toque: madeira, borda e um desenho, ou a figura do item com o verbo embaixo. Só desenha.

# traços numa folha de 30 × 30
const TRACOS := {
	"pular": [[7, 16, 15, 8, 23, 16], [15, 9, 15, 21], [8, 25, 22, 25]],
	"rolar": [[24.5, 15, 23.2, 19.2, 19.6, 21.9, 15.2, 21.9, 11.7, 19.2, 10.4, 15, 11.7, 10.8, 15.2, 8.1, 19.6, 8.1, 23.2, 10.8, 24.5, 15], [2.5, 10, 7, 10], [1, 15, 6.5, 15], [2.5, 20, 7, 20], [6, 25.5, 27, 25.5]],
	"defender": [[15, 3.5, 24.5, 7, 24.5, 15, 21.5, 21.5, 15, 26.5, 8.5, 21.5, 5.5, 15, 5.5, 7, 15, 3.5], [15, 9, 15, 20.5], [10, 13, 20, 13]],
	"lampiao": [[9, 26, 21, 26], [10, 22.5, 20, 22.5], [10, 22.5, 8, 16.5, 10, 11.5], [20, 22.5, 22, 16.5, 20, 11.5], [7.5, 11.5, 22.5, 11.5, 18.5, 7.5, 11.5, 7.5, 7.5, 11.5], [11.5, 7.5, 12, 3.5, 18, 3.5, 18.5, 7.5], [15, 13.5, 17.5, 17.5, 15, 20.5, 12.5, 17.5, 15, 13.5]],
	"pausa": [[11, 8, 11, 22], [19, 8, 19, 22]],
	"camera": [[4, 10, 9, 10, 11, 7, 19, 7, 21, 10, 26, 10, 26, 23, 4, 23, 4, 10], [19, 16, 17, 19.5, 13, 19.5, 11, 16, 13, 12.5, 17, 12.5, 19, 16]],
	"mochila": [[7, 25, 7, 14, 10, 9, 20, 9, 23, 14, 23, 25, 7, 25], [11, 9, 11, 5, 19, 5, 19, 9], [11, 25, 11, 18, 19, 18, 19, 25]],
	"mapa": [[4, 9, 11, 6, 19, 9, 26, 6, 26, 21, 19, 24, 11, 21, 4, 24, 4, 9], [11, 6, 11, 21], [19, 9, 19, 24]],
	"girar": [[23, 11, 19, 7.5, 13, 7, 8, 10.5, 6.5, 16, 9, 21.5, 14.5, 23.5, 20, 21.5, 22.5, 17], [23.5, 5, 23, 11, 17, 11]],
	"direcional": [[13, 4.5, 15, 2.5, 17, 4.5], [13, 25.5, 15, 27.5, 17, 25.5], [4.5, 13, 2.5, 15, 4.5, 17], [25.5, 13, 27.5, 15, 25.5, 17]],
}
const FUNDO := Color("#2a1c12cc")
const FOLEGO := Color("#5fcf74")

var tracos := ""
var figura: Texture2D
var texto := ""
var destaque := false
var apertado := false
var pino := Vector2.ZERO  # só o direcional: quanto o dedo empurrou, em pixels
var folego := 1.0
var espera := 0.0      # de 0 a 1: quanto ainda falta pra poder usar o que ele mostra
var _antes := []
var _lado := 0.0  # o de fábrica: a letra acompanha quando a pessoa muda o tamanho

func _init(desenho: String, lado: float, ouro := false) -> void:
	tracos = desenho
	destaque = ouro
	size = Vector2(lado, lado)
	_lado = lado
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(_dt: float) -> void:
	var agora := [figura, texto, apertado, pino, snappedf(folego, 0.01), snappedf(espera, 0.01)]
	if agora != _antes:
		_antes = agora
		queue_redraw()

func _draw() -> void:
	var meio := size / 2.0
	var raio := size.x / 2.0
	var direcional := tracos == "direcional"
	draw_circle(meio, raio, Color("#1a120c88") if direcional else (FUNDO.lightened(0.25) if apertado else FUNDO), true, -1.0, true)
	if direcional:
		draw_arc(meio, raio - 5.0, 0, TAU, 64, Color("#1a120ccc"), 10.0, true)
		if folego > 0.005:
			draw_arc(meio, raio - 5.0, -PI / 2.0, -PI / 2.0 + TAU * folego, 64, FOLEGO, 7.0, true)
	else:
		draw_arc(meio, raio - 2.0, 0, TAU, 64, Estilo.OURO if destaque or apertado else Estilo.BORDA, 4.0, true)
	if TRACOS.has(tracos):
		var folha := size.x * (0.9 if direcional else 0.56)
		for linha: Array in TRACOS[tracos]:
			var pontos := PackedVector2Array()
			for k in range(0, linha.size(), 2):
				pontos.append(meio + (Vector2(linha[k], linha[k + 1]) / 30.0 - Vector2(0.5, 0.5)) * folha)
			draw_polyline(pontos, Color(Estilo.CREME, 0.7 if direcional else 1.0), 4.5, true)
	if direcional:
		draw_circle(meio + pino, raio * 0.43, Color("#4a3524"), true, -1.0, true)
		draw_arc(meio + pino, raio * 0.43, 0, TAU, 48, Estilo.FRACO, 5.0, true)
	if figura != null:
		var lado := size.x * 0.52
		draw_texture_rect(figura, Rect2(meio - Vector2(lado / 2.0, lado * 0.68), Vector2(lado, lado)), false)
	if texto != "":
		var letra := roundi((23 if figura != null or destaque else 21) * size.x / _lado)
		var y := size.y * 0.83 if figura != null else meio.y + letra * 0.36
		draw_string(ThemeDB.fallback_font, Vector2(0, y), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, letra, Estilo.CREME)
	RelogioDeEspera.desenhar(self, meio, Vector2.ONE * (raio - 5.0), espera, false)
