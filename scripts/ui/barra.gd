extends CanvasLayer
class_name Barra
# O que fica sempre na tela: mira, barra rápida, aviso do E e mensagens.

var jogador: Jogador
var slots: Array[Slot] = []
var acao := Button.new()
var mensagem := Label.new()
var _mira := Label.new()
var _vida := ProgressBar.new()
var _dia := Label.new()
var _barra_vida := ProgressBar.new()
var _barra_fome := ProgressBar.new()
var _barra_folego := ProgressBar.new()
var _some_em := 0.0

func montar(dono: Jogador) -> void:
	jogador = dono
	_mira.text = "+"
	_mira.add_theme_font_size_override("font_size", 26)
	_vida.custom_minimum_size = Vector2(120, 8)
	_vida.show_percentage = false
	_vida.max_value = 1.0
	_vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	acao.focus_mode = Control.FOCUS_NONE
	acao.pressed.connect(func() -> void: jogador.interacao.interagir())
	var linha := HBoxContainer.new()
	for i in Inventario.BARRA:
		var s := Slot.new()
		s.pressed.connect(jogador.selecionar.bind(i))
		slots.append(s)
		linha.add_child(s)
	_por(_mira, Control.PRESET_CENTER, 0)
	_por(_vida, Control.PRESET_CENTER, 34)
	_por(acao, Control.PRESET_CENTER, 70)
	_por(mensagem, Control.PRESET_CENTER_BOTTOM, -105)
	_por(linha, Control.PRESET_CENTER_BOTTOM, -20)
	_dia.position = Vector2(16, 12)
	add_child(_dia)
	_barra_vida.position = Vector2(16, 44)
	_barra_vida.custom_minimum_size = Vector2(180, 16)
	_barra_vida.show_percentage = false
	_barra_vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_vida.modulate = Color("#ff6b6b")
	add_child(_barra_vida)
	_barra_fome.position = Vector2(16, 66)
	_barra_fome.custom_minimum_size = Vector2(180, 16)
	_barra_fome.show_percentage = false
	_barra_fome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_fome.modulate = Color("#ffb347")
	add_child(_barra_fome)
	_barra_folego.position = Vector2(16, 88)
	_barra_folego.custom_minimum_size = Vector2(180, 16)
	_barra_folego.show_percentage = false
	_barra_folego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_folego.modulate = Color("#7bd88f")
	_barra_folego.max_value = jogador.estamina_max
	add_child(_barra_folego)
	Eventos.inventario_mudou.connect(atualizar)
	Eventos.aviso.connect(avisar)
	atualizar()

func _por(no: Control, ancora: Control.LayoutPreset, y: float) -> void:
	add_child(no)
	no.set_anchors_preset(ancora)
	no.grow_horizontal = Control.GROW_DIRECTION_BOTH
	no.grow_vertical = Control.GROW_DIRECTION_BEGIN if ancora == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BOTH
	no.offset_top = y
	no.offset_bottom = y

func atualizar() -> void:
	for i in slots.size():
		slots[i].mostrar(jogador.inventario.slots[i], i == jogador.selecionado)

func avisar(texto: String) -> void:
	mensagem.text = texto
	_some_em = 2.5

func _process(dt: float) -> void:
	_some_em -= dt
	mensagem.visible = _some_em > 0
	var no := jogador.interacao.alvo()
	acao.visible = no != null
	if no != null:
		acao.text = "E · " + no.texto_acao()
	var vida := jogador.acoes.vida_restante(jogador.alvo)
	_vida.visible = vida < 1.0
	_vida.value = vida
	_mira.visible = jogador.camera_rig.modo == CameraRig.Modo.PRIMEIRA
	_dia.text = "Dia %d" % (int(Jogo.tempo / Dados.const_("dia_segundos")) + 1)
	_barra_vida.value = jogador.status.vida
	_barra_fome.value = jogador.status.fome
	_barra_folego.value = jogador.estamina
