extends PanelContainer
class_name PainelObjetivo
# Canto de cima, à direita: o que fazer agora, numa linha só. Quando algo muda ele abre, mostra os passos e recolhe sozinho.
# Quando conclui, comemora e mostra o que liberou.

const FESTA_S := 6.0
const ABERTO_S := 7.0
const LARGURA := 280.0

var na_luta := false     # no celular, o alto da tela é da BarraDeLuta
var _coluna := VBoxContainer.new()
var _festa := 0.0
var _aberto := true
var _recolhe_em := 0.0  # 0 = fica como está
var _visto := ""        # objetivo e passos feitos que já foram mostrados

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	visible = not Jogo.pausado and not na_luta
	if not visible:
		return
	var cabe := get_combined_minimum_size()
	if size != cabe:  # do tamanho do conteúdo, preso no canto direito: sozinho o Godot só cresce, não encolhe
		offset_left = offset_right - cabe.x
		offset_bottom = offset_top + cabe.y
	pivot_offset.x = cabe.x
	if _festa > 0:
		_festa -= dt
		if _festa <= 0:
			_refazer()
	elif _recolhe_em > 0:
		_recolhe_em -= dt
		if _recolhe_em <= 0:
			_aberto = false
			_refazer()

# No dedo: abre e fica aberto até tocar de novo.
func alternar() -> void:
	if _festa > 0:
		return
	_recolhe_em = 0.0
	_aberto = not _aberto
	_refazer()

func _limpar(destaque: bool) -> void:
	for c in _coluna.get_children():
		_coluna.remove_child(c)
		c.queue_free()
	add_theme_stylebox_override("panel", Jornada.caixa(destaque))
	custom_minimum_size.x = LARGURA if _aberto or destaque else 0.0

func _refazer() -> void:
	if _festa > 0 or Jogo.progressao == null:
		return
	var o := Jogo.progressao.atual()
	var feitos := 0
	for i in o.get("passos", []).size():
		feitos += int(Jogo.progressao.passo_feito(o["id"], i))
	var marca := "%s %d" % [o.get("id", ""), feitos]
	if marca != _visto:
		_visto = marca
		_aberto = true
		_recolhe_em = ABERTO_S
	if o.is_empty():
		_aberto = true
		_recolhe_em = 0.0
	_limpar(false)
	if o.is_empty():
		_coluna.add_child(Jornada.texto("Tudo feito por enquanto!", 16, Jornada.VERDE))
		return
	if not _aberto:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		for par: Array in [[o["name"], Jornada.AMARELO], ["%d/%d" % [feitos, o["passos"].size()], Estilo.FRACO]]:
			var l := Jornada.texto(par[0], 15, par[1])
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			linha.add_child(l)
		_coluna.add_child(linha)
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
