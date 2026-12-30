extends Control
class_name Embrulho
# O sinal de prêmio esperando: o mesmo desenho na missão, na aba dela, na aba da Jornada e no quadro da tela.

const OURO := Color("#ffd166")
const FITA := Color("#fff1c4")

func _init(lado := 22.0) -> void:
	custom_minimum_size = Vector2.ONE * lado
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	tracar(self, size / 2.0, minf(size.x, size.y) / 2.7)

static func tracar(c: CanvasItem, meio: Vector2, r: float) -> void:
	c.draw_circle(meio, r * 1.35, Color("#2a1c10"), true, -1.0, true)
	c.draw_circle(meio, r * 1.2, OURO, true, -1.0, true)
	c.draw_rect(Rect2(meio + Vector2(-0.62, -0.18) * r, Vector2(1.24, 0.82) * r), Color("#8f2f2a"))
	c.draw_rect(Rect2(meio + Vector2(-0.74, -0.44) * r, Vector2(1.48, 0.34) * r), Color("#b5423a"))
	c.draw_rect(Rect2(meio + Vector2(-0.13, -0.44) * r, Vector2(0.26, 1.08) * r), FITA)
	for lado: float in [-1.0, 1.0]:
		c.draw_arc(meio + Vector2(lado * 0.24, -0.6) * r, r * 0.2, 0, TAU, 14, FITA, r * 0.12)
