extends HBoxContainer
class_name AbasDasOpcoes
# As abas das opções, no jeito das da Jornada: pasta, com a cor e o desenho de cada uma. No controle, LB e RB dos lados.

signal escolheu(aba: int)

const FUNDO := Color("#1d150f")
const DESCE := 7.0   # quanto a escolhida é mais alta que as outras
const DESENHO := 24.0
const ENTRE := 7.0   # do desenho ao nome
# cor e traços (folha de 30 × 30) de cada aba, na ordem delas
const CARAS := [
	[Color("#e8b04b"), [[4, 11, 9, 11, 16, 5, 16, 25, 9, 19, 4, 19, 4, 11], [20, 10, 23, 15, 20, 20], [24, 6, 28.5, 15, 24, 24]]],
	[Color("#7ab8d6"), [[3, 5, 27, 5, 27, 21, 3, 21, 3, 5], [15, 21, 15, 26], [9, 26, 21, 26]]],
	[Color("#9cc46a"), [[2, 24, 11, 10, 16, 17, 20, 12, 28, 24, 2, 24], [20, 5, 23, 3, 25, 6, 22, 8, 20, 5]]],
	[Color("#e0906c"), [[8, 8, 22, 8, 27, 12, 28.5, 22, 24, 23, 20, 18, 10, 18, 6, 23, 1.5, 22, 3, 12, 8, 8], [9, 11, 9, 16], [6.5, 13.5, 11.5, 13.5], [20, 12, 21.5, 12]]],
]

var atual := 0
var _nomes: Array
var _botoes: Array[Button] = []
var _dicas: Array[Label] = []  # no controle, os dois botões que trocam

func _init(nomes: Array) -> void:
	_nomes = nomes
	add_theme_constant_override("separation", 5)
	z_index = 1  # a escolhida cobre a borda da página
	_dicas = [_dica(), _dica()]
	add_child(_dicas[0])
	for i in nomes.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = Tamanhos.ALVO if Toque.usando else 52.0
		for estado: String in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void: escolheu.emit(i))
		b.draw.connect(_desenhar.bind(b, i))
		_botoes.append(b)
		add_child(b)
	add_child(_dicas[1])

func botao(i: int) -> Button:
	return _botoes[i]

func mostrar(i: int) -> void:
	atual = i
	for b in _botoes:
		b.queue_redraw()

# O fundo da página de cada aba: o escuro de sempre, puxado pra cor dela, com a borda da mesma cor.
static func folha(i: int) -> StyleBoxFlat:
	var cor: Color = CARAS[i][0]
	var c := Estilo.caixa(_pagina(cor), Color(cor, 0.75), 2, 0)
	c.corner_radius_bottom_left = 10
	c.corner_radius_bottom_right = 10
	c.set_content_margin_all(10)
	return c

static func _pagina(cor: Color) -> Color:
	return FUNDO.lerp(cor, 0.07)

func _process(_dt: float) -> void:
	for k in 2:
		_dicas[k].visible = Controle.usando
		if Controle.usando:
			_dicas[k].text = Teclas.nome(Teclas.da(["item_antes", "item_depois"][k], true), true)

func _dica() -> Label:
	var l := Estilo.rotulo("")
	l.custom_minimum_size.x = 30
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	l.visible = false
	return l

func _desenhar(b: Button, i: int) -> void:
	var escolhida := i == atual
	var cor: Color = CARAS[i][0]
	var folha_dela := Rect2(0, 0 if escolhida else DESCE, b.size.x, b.size.y - (0.0 if escolhida else DESCE))
	var c := Estilo.caixa(_pagina(cor) if escolhida else FUNDO.lerp(cor, 0.16 if b.is_hovered() else 0.07), cor if escolhida else Color(cor, 0.35), 2, 0)
	c.corner_radius_top_left = 10
	c.corner_radius_top_right = 10
	c.border_width_top = 5 if escolhida else 3
	c.border_width_bottom = 0
	if escolhida:
		folha_dela.size.y += 3.0  # por cima da borda da página: a aba e a página são uma coisa só
	b.draw_style_box(c, folha_dela)
	var fonte := ThemeDB.fallback_font
	var letra := Tamanhos.letra(15)
	var lado := DESENHO * (1.3 if Toque.usando else 1.0)
	var largo := lado + ENTRE + fonte.get_string_size(_nomes[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	var meio := folha_dela.get_center().y + 1.0
	var x := maxf(4.0, (b.size.x - largo) / 2.0)
	var tinta := Color.WHITE if escolhida else cor
	for linha: Array in CARAS[i][1]:
		var pontos := PackedVector2Array()
		for k in range(0, linha.size(), 2):
			pontos.append(Vector2(x, meio - lado / 2.0) + Vector2(linha[k], linha[k + 1]) / 30.0 * lado)
		b.draw_polyline(pontos, cor, 2.6, true)
	b.draw_string(fonte, Vector2(x + lado + ENTRE, meio + letra * 0.36), _nomes[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letra, tinta)
