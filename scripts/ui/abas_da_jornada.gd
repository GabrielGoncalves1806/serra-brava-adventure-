extends HBoxContainer
class_name AbasDaJornada
# As abas da Jornada, em cima do mapa: uma por caminho, com a cor, o desenho e quanto já foi.
# Clique, dedo, a tecla do lugar na barra (1 a 8) e a do número seguinte nas que sobram, e os botões de trocar de item no controle.

signal escolheu(ramo: String)

const FUNDO := Color("#1d150f")
const APAGADA := Color("#7d6b57")
const DO_LADO := 8.0
const ENTRE := 7.0          # do desenho ao nome
const DESCE := 7.0          # quanto a escolhida é mais alta que as outras

var atual := Caminhos.TRONCO
var novas := {}             # ramo -> true: abriu quest ou ganhou prêmio, e a pessoa ainda não olhou
var _botoes := {}
var _icones := {}          # guardados aqui, senão somem e o Godot pinta de branco
static var _medidas := {}
var _dicas: Array[Label] = []  # no controle, os dois botões que trocam

func _init() -> void:
	add_theme_constant_override("separation", 5)
	z_index = 1  # a escolhida cobre a borda da página
	_dicas = [_dica("item_antes"), _dica("item_depois")]
	add_child(_dicas[0])
	for ramo: String in Caminhos.abas():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = Tamanhos.ALVO if Toque.usando else 58.0
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for estado: String in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void: escolheu.emit(ramo))
		b.draw.connect(_desenhar.bind(b, ramo))
		_botoes[ramo] = b
		add_child(b)
	add_child(_dicas[1])
	Eventos.objetivo_concluido.connect(_ao_concluir)
	Eventos.jornada_mudou.connect(func() -> void: mostrar(atual))

# A tecla de cada lugar: as da barra, que se trocam nas opções, e daí em diante o número mesmo.
static func tecla(lugar: int) -> int:
	return Teclas.da("barra_%d" % (lugar + 1)) if lugar < Inventario.BARRA else KEY_1 + lugar

# [lado do desenho, letra do nome] pra todo nome caber numa aba desta largura. Igual em todas: com oito, apertam juntas.
static func medidas(largo: float) -> Array:
	var chave := Vector2(largo, Tamanhos.letra(15))
	if not _medidas.has(chave):
		for aperta in 7:
			_medidas[chave] = [Tamanhos.lado(30) - aperta * 3, Tamanhos.letra(15) - aperta]
			if Caminhos.RAMOS.values().all(func(e: Dictionary) -> bool: return DO_LADO + _medidas[chave][0] + ENTRE + ThemeDB.fallback_font.get_string_size(e["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, _medidas[chave][1]).x <= largo - 4.0):
				break
	return _medidas[chave]

func botao(ramo: String) -> Button:
	return _botoes[ramo]

func mostrar(ramo: String) -> void:
	atual = ramo
	for b: Button in _botoes.values():
		b.queue_redraw()

# A do lado; da última volta pra primeira.
func do_lado(pra: int) -> String:
	var todas := _botoes.keys()
	return todas[posmod(todas.find(atual) + pra, todas.size())]

func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	for d in _dicas:
		d.visible = Controle.usando
	for ramo: String in novas:  # a marca pulsa
		_botoes[ramo].queue_redraw()

# Prêmio ganho numa aba, e quest que abriu em outra: as duas chamam.
func _ao_concluir(id: String) -> void:
	novas[Caminhos.no(id)["ramo"]] = true
	for n: Dictionary in Caminhos.depois(id):
		if Caminhos.estado(n, Jogo.concluidos) == Caminhos.Estado.ABERTO:
			novas[n["ramo"]] = true
	if is_visible_in_tree():
		novas.erase(atual)
	mostrar(atual)

func _dica(acao: String) -> Label:
	var l := Estilo.rotulo(Teclas.nome(Teclas.da(acao, true), true))
	l.custom_minimum_size.x = 30
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	l.visible = false
	return l

func _desenhar(b: Button, ramo: String) -> void:
	var e: Dictionary = Caminhos.RAMOS[ramo]
	var aberta := Caminhos.ramo_a_vista(ramo, Jogo.concluidos)
	var escolhida := ramo == atual
	var cor := cor_de(ramo)
	var folha := Rect2(0, 0 if escolhida else DESCE, b.size.x, b.size.y - (0.0 if escolhida else DESCE))
	var c := Estilo.caixa(pagina(ramo) if escolhida else FUNDO.lerp(cor, 0.16 if b.is_hovered() else 0.07), cor if escolhida else Color(cor, 0.35), 2, 0)
	c.corner_radius_top_left = 10
	c.corner_radius_top_right = 10
	c.border_width_top = 5 if escolhida else 3
	c.border_width_bottom = 0
	if escolhida:
		folha.size.y += 3.0  # por cima da borda da página: a aba e a página são uma coisa só
	b.draw_style_box(c, folha)
	var medida := medidas(b.size.x)
	var lado: int = medida[0]
	var meio := folha.get_center().y + 1.0
	var x := DO_LADO
	b.draw_texture_rect(_icone(e["icone"]), Rect2(x, meio - lado / 2.0, lado, lado), false, tinta(ramo))
	x += lado + ENTRE
	var fonte := ThemeDB.fallback_font
	var grande: int = medida[1]
	var miuda := Tamanhos.letra(12)
	b.draw_string(fonte, Vector2(x, meio - 3.0), e["nome"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - x - 4.0, grande, Color.WHITE if escolhida else cor)
	var embaixo := Vector2(x, meio + miuda + 2.0)
	var quanto := Caminhos.quantos(ramo, Jogo.concluidos)
	var conta := "%d de %d" % [quanto.x, quanto.y] if aberta else "Abre com"
	var tem_tecla := not Toque.usando and not Controle.usando
	if not aberta and x + fonte.get_string_size(conta, HORIZONTAL_ALIGNMENT_LEFT, -1, miuda).x + miuda + 17.0 > b.size.x - (16.0 if tem_tecla else 0.0):
		conta = "Com"  # aba estreita: o desenho não encosta na tecla nem sai pela borda
	b.draw_string(fonte, embaixo, conta, HORIZONTAL_ALIGNMENT_LEFT, -1, miuda, Estilo.FRACO if aberta else APAGADA)
	x += fonte.get_string_size(conta, HORIZONTAL_ALIGNMENT_LEFT, -1, miuda).x + 7.0
	if not aberta:
		b.draw_texture_rect(_icone(Caminhos.abre_com(ramo)["icone"]), Rect2(x, embaixo.y - miuda - 2.0, miuda + 6.0, miuda + 6.0), false)
	elif Jogo.progressao.atual()["ramo"] == ramo:  # a bandeira: é daqui a quest de agora
		BotaoDedo.tracar(b, "jornada", Rect2(x, embaixo.y - miuda, miuda + 2.0, miuda + 2.0), Estilo.OURO)
	if tem_tecla:
		b.draw_string(fonte, Vector2(0, embaixo.y), Teclas.nome(tecla(_botoes.keys().find(ramo))), HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 9.0, 12, Color(Estilo.FRACO, 0.6))
	var em := Vector2(b.size.x - 8.0, folha.position.y + 5.0)
	if Jogo.progressao.esperam().any(func(id: String) -> bool: return Caminhos.no(id)["ramo"] == ramo):
		Embrulho.tracar(b, em, 10.0 if Toque.usando else 8.0)  # na quina, pra não tapar o nome
	elif novas.has(ramo):
		var raio := (8.0 if Toque.usando else 6.0) + sin(Time.get_ticks_msec() / 260.0)
		b.draw_circle(em, raio + 3.0, Color("#17110c"), true, -1.0, true)
		b.draw_circle(em, raio, Estilo.OURO, true, -1.0, true)

func _icone(nome: String) -> Texture2D:
	return _icones.get_or_add(nome, Dados.icone(StringName(nome)))

static func cor_de(ramo: String) -> Color:
	return Caminhos.RAMOS[ramo]["cor"] if Caminhos.ramo_a_vista(ramo, Jogo.concluidos) else APAGADA

# O desenho da aba fechada fica apagado.
static func tinta(ramo: String) -> Color:
	return Color.WHITE if Caminhos.ramo_a_vista(ramo, Jogo.concluidos) else Color(0.36, 0.31, 0.27)

# O fundo da página de cada aba: o escuro de sempre, puxado pra cor dela.
static func pagina(ramo: String) -> Color:
	return Arvore.FUNDO.lerp(cor_de(ramo), 0.07)
