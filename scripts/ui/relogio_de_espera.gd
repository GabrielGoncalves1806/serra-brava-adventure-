extends Object
class_name RelogioDeEspera
# A sombra do que ainda falta esperar, por cima do desenho: cheia quando começa, e vai clareando em volta, no sentido do relógio.

const COR := Color(0.04, 0.02, 0.01, 0.72)
const PASSOS := 48

# `raio` é até onde vai em cada lado: num quadrado, a borda; num botão redondo, a volta.
static func desenhar(onde: CanvasItem, meio: Vector2, raio: Vector2, falta: float, quadrado: bool) -> void:
	if falta <= 0.0:
		return
	var de := -PI / 2.0 + TAU * (1.0 - falta)
	var fatias := ceili(PASSOS * falta)
	var passo := TAU * falta / fatias
	for k in fatias:  # fatia por fatia: a volta inteira num polígono só não se preenche
		onde.draw_primitive(PackedVector2Array([meio, _borda(meio, raio, de + passo * k, quadrado), _borda(meio, raio, de + passo * (k + 1), quadrado)]),
			PackedColorArray([COR, COR, COR]), PackedVector2Array())
	var grosso := maxf(2.0, raio.x * 0.09)  # os ponteiros: em fundo escuro a sombra sozinha mal se vê
	for angulo: float in [-PI / 2.0, de]:
		onde.draw_line(meio, _borda(meio, raio, angulo, quadrado), Estilo.OURO, grosso, true)

static func _borda(meio: Vector2, raio: Vector2, angulo: float, quadrado: bool) -> Vector2:
	var d := Vector2.from_angle(angulo)
	if not quadrado:
		return meio + d * raio
	return meio + d * minf(raio.x / maxf(0.0001, absf(d.x)), raio.y / maxf(0.0001, absf(d.y)))
