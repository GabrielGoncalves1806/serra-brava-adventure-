extends HSlider
class_name BarraQueRola
# Barra dentro de lista que rola: o dedo de lado é dela; pra cima ou pra baixo é da lista, e o valor volta.

var _era := 0.0
var _andou := Vector2.ZERO

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS

func _gui_input(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique != null and clique.button_index == MOUSE_BUTTON_LEFT:
		mouse_filter = Control.MOUSE_FILTER_PASS
		_andou = Vector2.ZERO
		if clique.pressed:
			_era = value
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_andou += event.relative
		if absf(_andou.x) > 6.0 and absf(_andou.x) > absf(_andou.y):
			mouse_filter = Control.MOUSE_FILTER_STOP

func _notification(oque: int) -> void:
	if oque == NOTIFICATION_SCROLL_BEGIN:
		editable = false  # larga a barra
		editable = true
		value = _era
