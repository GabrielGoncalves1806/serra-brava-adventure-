extends Button
class_name Slot
# Quadradinho de item, usado na barra e nas telas.

signal clicado(direito: bool, com_shift: bool)  # só os que pegam item

const DUPLO_MS := 350  # no controle: de um A pro outro

var item: StringName = &""  # o que está nele agora
var quanto := 0
var lugar := {}        # onde ele fica, pro Carreto: {"slot": i}, {"bau": i}, {"maquina": onde} ou {"chao": true}
var diz := ""         # o que ele diz quando está vazio e apontam pra ele
var espera := 0.0      # de 0 a 1: quanto ainda falta pra poder usar o que está nele
var _sombra: Control
var _pega := false
var _icone := TextureRect.new()
var _conta := Label.new()

var _numero: Label
var _pegou_em := -DUPLO_MS

func _init(lado := 60, pega := false) -> void:
	custom_minimum_size = Vector2(lado, lado)
	_pega = pega
	if pega:
		add_to_group("slot")
		gui_input.connect(_ao_mexer)
		_conta.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	focus_mode = Control.FOCUS_NONE
	_icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_conta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	Estilo.contorno(_conta)
	_sombra = Control.new()  # entre o desenho e o número: a conta segue legível
	_sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.draw.connect(func() -> void: RelogioDeEspera.desenhar(_sombra, _sombra.size / 2.0, _sombra.size / 2.0, espera, true))
	add_child(_icone)
	add_child(_sombra)
	add_child(_conta)

# Aperta e já pega, sem esperar soltar. Soltou em cima de outro slot: era arrasto.
func _ao_mexer(event: InputEvent) -> void:
	if Toque.usando:  # no dedo o item não sai do lugar: quem cuida é a EscolhaNoDedo da tela
		for e: EscolhaNoDedo in get_tree().get_nodes_in_group("escolha"):
			if e.is_visible_in_tree():
				e.dedo(self, event)
		accept_event()
		return
	var clique := event as InputEventMouseButton
	if clique == null or not clique.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	if clique.pressed and Controle.usando and clique.button_index == MOUSE_BUTTON_LEFT:
		_no_controle()
	elif clique.pressed:
		clicado.emit(clique.button_index == MOUSE_BUTTON_RIGHT, clique.shift_pressed)
	elif Jogo.inventario != null and Jogo.inventario.preso != null:
		var onde := get_global_transform() * clique.position
		for s: Slot in get_tree().get_nodes_in_group("slot"):
			if s != self and s.cobre(onde):
				s.clicado.emit(clique.button_index == MOUSE_BUTTON_RIGHT, false)
	accept_event()

# O controle não tem Shift: A duas vezes no mesmo item faz o que o Shift + clique faz.
func _no_controle() -> void:
	var inv := Jogo.inventario
	var de_novo := Time.get_ticks_msec() - _pegou_em < DUPLO_MS and inv.preso != null
	_pegou_em = -DUPLO_MS
	if de_novo and not lugar.has("slot"):  # veio de dentro: já está na mão, falta só guardar
		var sobra := inv.devolver_preso()
		inv.preso = null if sobra.is_empty() else sobra
		Eventos.inventario_mudou.emit()
		return
	var livre := inv.preso == null
	clicado.emit(false, false)
	if de_novo and inv.preso == null:
		clicado.emit(false, true)
	elif livre and inv.preso != null:
		_pegou_em = Time.get_ticks_msec()

# O arco na barra mostra quantas flechas ele ainda tem.
func contar(n: int) -> void:
	_conta.text = str(n)
	_conta.add_theme_color_override("font_color", Color("#ff9a7a") if n == 0 else Color.WHITE)

func esperar(falta: float) -> void:
	if not is_equal_approx(falta, espera):
		espera = falta
		_sombra.queue_redraw()

func cobre(ponto: Vector2) -> bool:
	return is_visible_in_tree() and get_global_rect().has_point(ponto)

func numerar(n: int) -> void:
	_numero = Label.new()
	var escrever := func() -> void: _numero.text = Teclas.nome(Teclas.da("barra_%d" % n))
	escrever.call()
	Eventos.teclas_mudaram.connect(escrever)
	_numero.position = Vector2(7, 2)
	_numero.add_theme_font_size_override("font_size", 13)
	_numero.add_theme_color_override("font_color", Estilo.FRACO)
	Estilo.contorno(_numero, 4)
	_numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_numero)

# Vazio: outro desenho no lugar do apagado, e quanto dele se vê.
func trocar_desenho(qual: Texture2D) -> void:
	_icone.texture = qual

func apagar(quanto_se_ve: float) -> void:
	_icone.modulate.a = quanto_se_ve

# vazio = o item que mora ali quando tem, pra aparecer apagado
func mostrar(novo: Variant, destacado: bool, vazio: StringName = &"") -> void:
	item = &"" if novo == null else novo["id"]
	quanto = 0 if novo == null else novo["n"]
	_icone.texture = Dados.icone(vazio) if novo == null and vazio != &"" else (null if novo == null else Dados.icone(item))
	MarcaDeNivel.por(_icone, item)
	_icone.modulate.a = 0.22 if novo == null else 1.0
	_conta.remove_theme_color_override("font_color")
	_conta.text = "" if novo == null or novo["n"] == 1 else str(novo["n"])
	tooltip_text = diz if novo == null and diz != "" else Dados.nome(vazio) if novo == null and vazio != &"" else ("" if _pega or novo == null else Dados.nome(item))  # nos que pegam, quem fala é a FichaDoItem
	add_theme_stylebox_override("normal", Estilo.slot("escolhido" if destacado else "normal"))
	for estado: String in ["hover", "pressed"]:
		add_theme_stylebox_override(estado, Estilo.slot("escolhido" if destacado else "mouse"))
