extends PanelContainer
class_name PainelObjetivo
# Canto de cima, à direita: o que fazer agora. Quando conclui, comemora e mostra o que liberou.

const FESTA_S := 6.0

var _coluna := VBoxContainer.new()
var _festa := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size.x = 280
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16
	offset_top = 14
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coluna)
	Eventos.jornada_mudou.connect(_refazer)
	Eventos.objetivo_concluido.connect(_comemorar)
	_refazer()

func _process(dt: float) -> void:
	visible = not Jogo.pausado
	if _festa > 0 and visible:
		_festa -= dt
		if _festa <= 0:
			_refazer()

func _limpar(destaque: bool) -> void:
	for c in _coluna.get_children():
		_coluna.remove_child(c)
		c.queue_free()
	add_theme_stylebox_override("panel", Jornada.caixa(destaque))
	size = Vector2.ZERO  # encolhe pro conteúdo novo

func _refazer() -> void:
	if _festa > 0 or Jogo.progressao == null:
		return
	_limpar(false)
	var o := Jogo.progressao.atual()
	if o.is_empty():
		_coluna.add_child(Jornada.texto("Tudo feito por enquanto!", 16, Jornada.VERDE))
		return
	_coluna.add_child(Jornada.texto(o["name"], 16, Jornada.AMARELO))
	for i in o["passos"].size():
		_coluna.add_child(Jornada.passo(o["passos"][i], Jogo.progressao.passo_feito(o["id"], i)))

func _comemorar(id: String) -> void:
	_festa = FESTA_S
	_limpar(true)
	var o: Dictionary = Dados.objetivos().filter(func(x: Dictionary) -> bool: return x["id"] == id)[0]
	_coluna.add_child(Jornada.texto("Objetivo concluído!", 18, Jornada.VERDE))
	_coluna.add_child(Jornada.texto(o["name"], 15, Color.WHITE))
	var libera := Progressao.libera(id)
	if not libera.is_empty():
		_coluna.add_child(Jornada.icones(libera, "Liberou"))
	if is_inside_tree():
		modulate = Color(2.2, 2.2, 1.6)
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.6)
