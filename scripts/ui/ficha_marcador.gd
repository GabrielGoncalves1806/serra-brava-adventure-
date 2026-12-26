extends PanelContainer
class_name FichaMarcador
# A ficha de um marcador, do lado do mapa: nome, cor, à vista ou não. Marcador novo só vale depois do Guardar.

signal guardou(nome: String, cor: int)
signal mudou(dados: Dictionary)  # de um que já existe: vale na hora
signal apagou
signal fechou

const LARGURA := 344.0

var nome := LineEdit.new()
var a_vista := CheckButton.new()
var cor := 0
var _novo := true
var _titulo := Estilo.titulo("", 20)
var _longe := Estilo.rotulo("")
var _cores: Array[Button] = []
var _linha_vista := HBoxContainer.new()
var _apagar := _botao("Apagar", func() -> void: apagou.emit())
var _guardar := _botao("Guardar", _ao_guardar)
var _sair := _botao("", func() -> void: fechou.emit())

func _init() -> void:
	visible = false
	custom_minimum_size.x = LARGURA
	add_theme_stylebox_override("panel", Estilo.painel(14))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 9)
	add_child(coluna)
	var topo := HBoxContainer.new()
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	topo.add_child(_longe)
	coluna.add_child(topo)
	var dedo := Toque.usando  # mais larga e mais baixa: cada botão tem 9 mm
	nome.max_length = Mapa.NOME_ATE
	nome.placeholder_text = "Nome"
	nome.text_changed.connect(func(t: String) -> void: _mudar("nome", t))
	nome.text_submitted.connect(func(_t: String) -> void: nome.release_focus())
	if dedo:
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.size_flags_stretch_ratio = 2.0
		nome.custom_minimum_size.y = 56
		nome.add_theme_font_size_override("font_size", Tamanhos.letra(16))
		topo.add_theme_constant_override("separation", 12)
		topo.add_child(nome)
		topo.move_child(nome, 1)
	else:
		coluna.add_child(nome)
	var prontos := GridContainer.new()
	prontos.columns = 4 if dedo else 3
	for n: String in Mapa.NOMES:
		var b := _botao(n, func() -> void:
			nome.text = n
			_mudar("nome", n))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prontos.add_child(b)
	coluna.add_child(prontos)
	var paleta := GridContainer.new()
	paleta.columns = 4
	for i in Mapa.CORES.size():
		var b := _botao("", escolher_cor.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cores.append(b)
		paleta.add_child(b)
	coluna.add_child(paleta)
	var l := Label.new()
	l.text = "Mostrar\nno mundo" if dedo else "Mostrar no mundo"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_linha_vista.add_child(l)
	a_vista.focus_mode = Control.FOCUS_NONE
	a_vista.toggled.connect(func(sim: bool) -> void: _mudar("a_vista", sim))
	_linha_vista.add_child(Tamanhos.botao(a_vista))
	var fim := HBoxContainer.new()
	if dedo:
		_linha_vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fim.add_child(_linha_vista)
	else:
		coluna.add_child(_linha_vista)
	for b: Button in [_apagar, _guardar, _sair]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = maxf(46, b.custom_minimum_size.y)
		fim.add_child(b)
	coluna.add_child(fim)

func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 40
	b.pressed.connect(acao)
	return Tamanhos.botao(b)

# m: {nome, cor, a_vista}. novo = ainda não está no mapa.
func abrir(m: Dictionary, novo: bool, longe: float) -> void:
	_novo = false  # preencher não é mudar
	visible = false
	_titulo.text = "Marcador novo" if novo else "Marcador"
	nome.text = m["nome"]
	a_vista.button_pressed = m["a_vista"]
	_pintar(m["cor"])
	distancia(longe)
	_linha_vista.visible = not novo
	_apagar.visible = not novo
	_guardar.visible = novo
	_sair.text = "Cancelar" if novo else "Pronto"
	_novo = novo
	visible = true
	reset_size()

func distancia(m: float) -> void:
	_longe.text = "a %d m" % roundi(m)

func fechar() -> void:
	visible = false
	nome.release_focus()

func escolher_cor(i: int) -> void:
	_pintar(i)
	_mudar("cor", i)

func _pintar(escolhida: int) -> void:
	cor = escolhida
	for i in _cores.size():
		var caixa := Estilo.caixa(Mapa.CORES[i], Color.WHITE if i == cor else Color("#00000088"), 4 if i == cor else 2, 8)
		for estado: String in ["normal", "hover", "pressed"]:
			_cores[i].add_theme_stylebox_override(estado, caixa)

func _mudar(oque: String, valor: Variant) -> void:
	if visible and not _novo:
		mudou.emit({oque: valor})

func _ao_guardar() -> void:
	if nome.text.strip_edges() != "":
		guardou.emit(nome.text, cor)
