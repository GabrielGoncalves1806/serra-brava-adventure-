extends VBoxContainer
class_name TelaControles
# Dentro das opções, no PC: cada ação com a sua tecla ou o seu botão do controle. Clica na linha e aperta a nova.

signal fechou

const FORA := 305.0           # título, lados, aviso, botões e folga
const FORA_NO_MENU := 420.0   # lá tem o nome do jogo em cima
const CERTEZA := "Certeza?"

var controle := false      # o lado que está aberto
var esperando := ""        # a ação que espera a tecla nova
var linhas := {}           # ação -> o botão dela
var aviso := Label.new()
var volta := Button.new()  # ao padrão
var lados: Array[Button] = []
var _colunas := HBoxContainer.new()
var _rolagem := ScrollContainer.new()
var _fixos := Estilo.rotulo("")

func _init() -> void:
	add_theme_constant_override("separation", 10)
	var titulo := Estilo.titulo("Controles")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	var topo := HBoxContainer.new()
	topo.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(topo)
	for nome: String in ["Teclado e mouse", "Controle"]:
		var b := _botao(nome, mostrar.bind(nome == "Controle"))
		b.toggle_mode = true
		b.custom_minimum_size.x = 200
		lados.append(b)
		topo.add_child(b)
	_colunas.add_theme_constant_override("separation", 34)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.add_child(_colunas)
	add_child(_rolagem)
	for l: Label in [_fixos, aviso]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(l)
	aviso.custom_minimum_size.y = 24
	aviso.add_theme_color_override("font_color", Estilo.OURO)
	var pe := HBoxContainer.new()
	add_child(pe)
	volta.pressed.connect(_voltar_ao_padrao)
	volta.focus_mode = Control.FOCUS_NONE
	for b: Button in [volta, _botao("Voltar", fechar)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pe.add_child(b)
	mostrar(Controle.usando)

func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE  # senão o Espaço que se acabou de escolher aperta o botão de novo
	b.pressed.connect(acao)
	return b

func mostrar(no_controle: bool) -> void:
	_parar()
	controle = no_controle
	for i in 2:
		lados[i].set_pressed_no_signal(controle == (i == 1))
	linhas.clear()
	_rolagem.scroll_vertical = 0
	for c in _colunas.get_children():
		_colunas.remove_child(c)
		c.queue_free()
	var alturas := [0, 0]
	for i in 2:
		var coluna := VBoxContainer.new()
		coluna.custom_minimum_size.x = 390
		coluna.add_theme_constant_override("separation", 5)
		_colunas.add_child(coluna)
	for a: Array in Teclas.ASSUNTOS_DO_CONTROLE if controle else Teclas.ASSUNTOS:
		var qual := 0 if alturas[0] <= alturas[1] else 1
		alturas[qual] += a[1].size() + 1
		var titulo := Estilo.titulo(a[0], 17)
		_colunas.get_child(qual).add_child(titulo)
		for acao: String in a[1]:
			_colunas.get_child(qual).add_child(_linha(acao))
	_fixos.text = Teclas.FIXOS_DO_CONTROLE if controle else Teclas.FIXOS
	_dizer("Clique numa ação e aperte %s" % _o_que())
	_escrever()

func _linha(acao: String) -> Control:
	var l := HBoxContainer.new()
	var nome := Label.new()
	nome.text = Teclas.nome_da_acao(acao, controle)
	nome.add_theme_font_size_override("font_size", 16)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(nome)
	var b := _botao("", _pedir.bind(acao))
	b.custom_minimum_size = Vector2(176, 32)
	b.add_theme_font_size_override("font_size", 15)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	linhas[acao] = b
	l.add_child(b)
	return l

func _escrever() -> void:
	volta.text = "Voltar ao padrão"
	for acao: String in linhas:
		var c := Teclas.da(acao, controle)
		var emprestada := c == Teclas.NENHUMA  # defender usa a de colocar até ganhar uma só dela
		if emprestada:
			c = Teclas.da(Teclas.JUNTO[acao])
		linhas[acao].text = "Aperte..." if acao == esperando else Teclas.grande(Teclas.nome(c, controle))
		linhas[acao].add_theme_color_override("font_color", Estilo.OURO if acao == esperando else Color(Estilo.FRACO, 0.7) if emprestada else Estilo.CREME)

func _o_que() -> String:
	return "o botão novo no controle" if controle else "a tecla nova, ou um botão do mouse"

func _dizer(oque: String) -> void:
	aviso.text = oque

func _pedir(acao: String) -> void:
	esperando = acao
	Controle.escuta = _do_controle
	_dizer("%s: aperte %s. %s" % [Teclas.nome_da_acao(acao, controle), _o_que(), Teclas.CANCELA])
	_escrever()

func _parar() -> void:
	esperando = ""
	Controle.escuta = Callable()

func _escolher(codigo: int) -> void:
	var acao := esperando
	_parar()
	_dizer(Teclas.trocar(acao, codigo, controle))
	_escrever()

func _cancelar() -> void:
	_parar()
	_dizer("Ficou como estava")
	_escrever()

# O Controle entrega aqui o botão, em vez de apertar o que ele faz.
func _do_controle(b: int) -> void:
	if controle and b != JOY_BUTTON_START:
		_escolher(b)
	else:
		_cancelar()

func _input(event: InputEvent) -> void:
	if esperando == "" or not event is InputEventKey and not event is InputEventMouseButton or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or controle and event is InputEventMouseButton:
		_cancelar()
	elif not controle and not event.is_echo():
		_escolher(Teclas.codigo_de(event))

func _voltar_ao_padrao() -> void:
	if volta.text != CERTEZA:
		volta.text = CERTEZA
		return
	Teclas.voltar_ao_padrao(controle)
	_parar()
	_dizer("Tudo no padrão")
	_escrever()

func _process(_dt: float) -> void:
	var sobra := get_viewport_rect().size.y - (FORA if Jogo.jogador != null else FORA_NO_MENU)
	_rolagem.custom_minimum_size = Vector2(_colunas.get_combined_minimum_size().x + 14.0, minf(_colunas.get_combined_minimum_size().y, sobra))

func _notification(oque: int) -> void:
	if oque == NOTIFICATION_EXIT_TREE or oque == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_parar()

func fechar() -> void:
	_parar()
	visible = false
	Opcoes.guardar()
	fechou.emit()
