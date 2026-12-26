extends Control
class_name MarcaDeNivel
# O nível de uma ferramenta, espada ou escudo, no canto do desenho dela: a mesma plaquinha dourada em toda tela.

const COR := Color("#ffd166")
const LETRA := Color("#2a1c12")
const BEIRA := Color("#2a1c12f0")
const MENOR := 38.0      # desenho menor que isto não leva: viraria sujeira

var nivel := 0:
	set(v):
		nivel = v
		visible = v > 0
		queue_redraw()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _draw() -> void:
	tracar(self, Rect2(Vector2.ZERO, size), nivel)

# Põe (ou troca) a marca deste item em cima de um desenho.
static func por(desenho: Control, id: StringName) -> void:
	var m: MarcaDeNivel = null
	for c in desenho.get_children():
		if c is MarcaDeNivel:
			m = c
	var n := Ficha.nivel(id)
	if m == null:
		if n == 0:
			return
		m = MarcaDeNivel.new()
		desenho.add_child(m)
	m.nivel = n

# No canto de baixo, à direita, de `onde`.
static func tracar(em: CanvasItem, onde: Rect2, n: int) -> void:
	if n <= 0 or onde.size.x < MENOR:
		return
	var r := clampf(onde.size.x * 0.17, 8.0, 14.0)
	var c := onde.end - Vector2(r, r)
	var ponta := func(raio: float) -> PackedVector2Array:
		return PackedVector2Array([c + Vector2(-raio, -raio), c + Vector2(raio, -raio), c + Vector2(raio, raio * 0.45), c + Vector2(0, raio * 1.15), c + Vector2(-raio, raio * 0.45)])
	em.draw_colored_polygon(ponta.call(r + 1.5), BEIRA)
	em.draw_colored_polygon(ponta.call(r - 0.5), COR)
	var fonte := ThemeDB.fallback_font
	var tamanho := roundi(r * 1.55)
	var texto := str(n)
	var largo := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	em.draw_string(fonte, c + Vector2(-largo / 2.0, tamanho * 0.36 - r * 0.12), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, LETRA)
