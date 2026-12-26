extends PanelContainer
class_name TelaOpcoes
# Usada na pausa e no menu. Cada mudança vale na hora; guarda ao sair.

signal fechou
signal arrumar  # os botões do celular

# chave, nome, mínimo, máximo, passo, como mostrar o número
const BARRAS := [
	["geral", "Volume geral", 0.0, 1.0, 0.05, "%d%%"],
	["efeitos", "Efeitos", 0.0, 1.0, 0.05, "%d%%"],
	["musica", "Música", 0.0, 1.0, 0.05, "%d%%"],
	["sensibilidade", "Sensibilidade", 0.2, 3.0, 0.1, "%d%%"],
	["campo_visao", "Campo de visão", 50.0, 100.0, 1.0, "%d°"],
]

const FORA_DA_ROLAGEM := 235.0  # título, botões de baixo e folga
const FORA_NO_CELULAR := 220.0  # lá os dois botões ficam lado a lado
const TITULO_DO_MENU := 109.0   # o nome do jogo em cima
const BOTAO_DE_MEDIR := 59.0    # no menu não tem
const TOQUES := ["Botões e cruz (split)", "Direto na tela (touch)"]

var _grade := GridContainer.new()
var _rolagem := ScrollContainer.new()  # na tela baixa do celular nem tudo cabe
var _medir := Button.new()
var _arrumar: Button  # só no celular
var _onde_arruma: Label  # fora da partida, no lugar dele
var controles: TelaControles  # no lugar das opções enquanto está aberta; no celular não tem
var _coluna := VBoxContainer.new()

func _init() -> void:
	custom_minimum_size.x = 780 if Toque.usando else 460
	add_theme_stylebox_override("panel", Estilo.painel())
	var coluna := _coluna
	coluna.add_theme_constant_override("separation", 14)
	add_child(coluna)
	var titulo := Estilo.titulo("Opções")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	_grade.columns = 3
	_grade.add_theme_constant_override("h_separation", 14)
	_grade.add_theme_constant_override("v_separation", 7)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(_grade)
	coluna.add_child(_rolagem)
	for b: Array in BARRAS:
		_barra(b)
	for par: Array in [["Inverter Y", "inverter_y"], ["Câmera inclina ao rolar", "inclina_camera"], ["Minimapa", "minimapa"], ["Número do golpe", "numero_do_golpe"], ["Quadros por segundo", "mostrar_fps"]]:
		_chave(par[0], par[1])
	if Toque.usando:
		_texto("Toque")
		var toque := Button.new()
		toque.text = TOQUES[int(Toque.direto())]
		toque.pressed.connect(func() -> void:
			Opcoes.mudar("modo_toque", int(not Toque.direto()))
			toque.text = TOQUES[int(Toque.direto())])
		_grade.add_child(toque)
		_arrumar = Button.new()
		_grade.add_child(_arrumar)
		_arrumar.text = "Arrumar"
		_arrumar.pressed.connect(func() -> void: arrumar.emit())
		_texto("")
		_onde_arruma = _texto("Os botões se arrumam dentro da partida, na Pausa.")
		_onde_arruma.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_onde_arruma.add_theme_font_size_override("font_size", Tamanhos.letra(15))
		_onde_arruma.add_theme_color_override("font_color", Estilo.FRACO)
		_texto("")
	else:
		_texto("Controles")
		var mapear := Button.new()
		mapear.text = "Ver e trocar"
		mapear.pressed.connect(_abrir_controles)
		_grade.add_child(mapear)
		_texto("")
	_texto("Qualidade")
	var qual := Button.new()
	qual.text = Qualidade.NOMES[Qualidade.nivel()]
	qual.pressed.connect(func() -> void:
		Opcoes.mudar("qualidade", (Qualidade.nivel() + 1) % Qualidade.NOMES.size())
		qual.text = Qualidade.NOMES[Qualidade.nivel()]
		Eventos.qualidade_mudou.emit())
	_grade.add_child(qual)
	_texto("")
	for no in _grade.get_children():
		if no is BaseButton:
			no.mouse_filter = Control.MOUSE_FILTER_PASS  # o arrasto do dedo passa pra lista
			Tamanhos.botao(no, 120.0)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.pressed.connect(fechar)
	_medir.text = "Medir desempenho (uns 35 s)"
	_medir.pressed.connect(func() -> void: get_tree().call_group("desempenho", "medir"))
	var pe: BoxContainer = coluna
	if Toque.usando:
		pe = HBoxContainer.new()
		coluna.add_child(pe)
	for b: Button in [_medir, voltar]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pe.add_child(Tamanhos.botao(b))

func _process(_dt: float) -> void:
	_medir.visible = Jogo.jogador != null  # no menu não tem ilha pra medir
	if _arrumar != null:  # nem botão pra arrumar; o lugar na grade fica, e a linha de baixo diz onde se arruma
		_arrumar.modulate.a = float(_medir.visible)
		_arrumar.disabled = not _medir.visible
		for i in range(_onde_arruma.get_index() - 1, _onde_arruma.get_index() + 2):
			_grade.get_child(i).visible = not _medir.visible

	_rolagem.custom_minimum_size.y = minf(_grade.get_combined_minimum_size().y, get_viewport_rect().size.y - _fora())

func _fora() -> float:
	var fora := FORA_NO_CELULAR if Toque.usando else FORA_DA_ROLAGEM
	if _medir.visible:
		return fora
	return fora + TITULO_DO_MENU - (0.0 if Toque.usando else BOTAO_DE_MEDIR)

func _abrir_controles() -> void:
	if controles == null:
		controles = TelaControles.new()
		controles.fechou.connect(func() -> void: _coluna.visible = true)
		add_child(controles)
	else:
		controles.mostrar(Controle.usando)
	_coluna.visible = false
	controles.visible = true

# Da tela de controles volta pras opções; das opções, pra quem as abriu.
func fechar() -> void:
	if controles != null and controles.visible:
		controles.fechar()
		return
	Opcoes.guardar()
	visible = false
	fechou.emit()

func _chave(nome: String, chave: String) -> void:
	_texto(nome)
	var c := CheckButton.new()
	c.button_pressed = Opcoes.pegar(chave)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.toggled.connect(func(ligado: bool) -> void: Opcoes.mudar(chave, ligado))
	_grade.add_child(c)
	_texto("")

func _barra(b: Array) -> void:
	_texto(b[1])
	var barra := Volume.new()
	barra.min_value = b[2]
	barra.max_value = b[3]
	barra.step = b[4]
	barra.value = Opcoes.pegar(b[0])
	barra.custom_minimum_size = Vector2(220, 64 if Toque.usando else 0)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_grade.add_child(barra)
	var numero := _texto("")
	numero.custom_minimum_size.x = 52
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var mostrar := func(v: float) -> void: numero.text = b[5] % roundi(v * 100.0 if b[3] <= 3.0 else v)
	mostrar.call(barra.value)
	barra.value_changed.connect(func(v: float) -> void:
		Opcoes.mudar(b[0], v)
		mostrar.call(v)
		if b[0] == "campo_visao" and Jogo.jogador != null:
			Jogo.jogador.camera_rig.ajustar_lente())

func _texto(oque: String) -> Label:
	var l := Label.new()
	l.text = oque
	l.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	_grade.add_child(l)
	return l

# Barra dentro de lista que rola: o dedo de lado é dela; pra cima ou pra baixo é da lista, e o valor volta.
class Volume extends HSlider:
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
