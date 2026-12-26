extends CanvasLayer
class_name Cortina
# A tela escura de quem dorme: a lua atravessa o céu enquanto a noite passa. Enquanto dura, nenhum comando novo vale.

const NOITE := Color("#070b18")
const LUA := Color("#e9eefb")
const ESTRELAS := 70

var _tela := Control.new()

func _ready() -> void:
	layer = 6
	visible = false
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	add_child(_tela)

func _process(_dt: float) -> void:
	visible = Jogo.sono != null and Jogo.sono.apagou()
	if visible:
		_tela.modulate.a = smoothstep(0.0, 1.0, Jogo.sono.escuro())
		_tela.queue_redraw()

# Só o que aperta: soltar passa, senão o dedo que já estava na tela ficava preso.
func _input(event: InputEvent) -> void:
	if Jogo.sono != null and Jogo.sono.apagou() and event.is_pressed():
		get_viewport().set_input_as_handled()

func _desenhar() -> void:
	var t := _tela.size
	var passou: float = Jogo.sono.passou()
	_tela.draw_rect(Rect2(Vector2.ZERO, t), NOITE)
	var brilha := 1.0 - smoothstep(0.75, 1.0, passou)
	for i in ESTRELAS:
		var onde := Vector2(fposmod(i * 0.61803, 1.0), fposmod(i * 0.41421 + 0.13, 1.0) * 0.85) * t
		_tela.draw_circle(onde, 1.0 + (i % 3) * 0.6, Color(LUA, (0.25 + 0.2 * (i % 4)) * brilha))
	var raio := t.y * 0.055
	var lua := Vector2(lerpf(0.22, 0.78, passou) * t.x, t.y * (0.62 - 0.3 * sin(passou * PI)))
	for k in 3:  # o clarão em volta
		_tela.draw_circle(lua, raio * (1.5 + k * 0.55), Color(LUA, 0.05))
	_tela.draw_circle(lua, raio, LUA)
	for c: Vector3 in [Vector3(-0.35, -0.2, 0.24), Vector3(0.3, 0.3, 0.18), Vector3(0.2, -0.45, 0.12)]:
		_tela.draw_circle(lua + Vector2(c.x, c.y) * raio, c.z * raio, Color("#c3cce2"))
