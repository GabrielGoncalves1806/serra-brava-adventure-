extends RefCounted
class_name Estilo
# A cara de todas as telas: madeira escura, borda clara e ouro no que importa.

const FUNDO := Color("#2b1e15f5")
const BORDA := Color("#9a6f42")
const BURACO := Color("#1a120ce6")      # dentro dos slots e das barras
const BORDA_FRACA := Color("#5a412b")
const OURO := Color("#ffd166")
const CREME := Color("#f6ead2")
const FRACO := Color("#c9b492")

static var _aplicado := false
static var _caixas: Dictionary = {}

# Põe o estilo no tema padrão do Godot: vale pra toda tela, inclusive as que estão em CanvasLayer.
static func aplicar() -> void:
	if _aplicado:
		return
	_aplicado = true
	var t := Theme.new()
	t.set_stylebox("panel", "PanelContainer", painel())
	for par: Array in [["normal", caixa(Color("#4a3524"), BORDA_FRACA, 2, 7)], ["hover", caixa(Color("#624630"), BORDA, 2, 7)],
			["pressed", caixa(Color("#38281b"), OURO, 2, 7)], ["disabled", caixa(Color("#33261b99"), Color("#4a372666"), 2, 7)]]:
		var c: StyleBoxFlat = par[1]
		c.set_content_margin_all(8)
		c.content_margin_left = 16
		c.content_margin_right = 16
		t.set_stylebox(par[0], "Button", c)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREME)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", OURO)
	t.set_color("font_disabled_color", "Button", Color(FRACO, 0.45))
	t.set_color("font_color", "Label", CREME)
	_abas(t)
	_chavinhas(t)
	var campo := caixa(BURACO, BORDA_FRACA, 2, 7)
	campo.set_content_margin_all(9)
	t.set_stylebox("normal", "LineEdit", campo)
	var campo_ativo := caixa(BURACO, OURO, 2, 7)
	campo_ativo.set_content_margin_all(9)
	t.set_stylebox("focus", "LineEdit", campo_ativo)
	t.set_color("font_color", "LineEdit", CREME)
	var trilho := caixa(BURACO, BURACO, 0, 4)
	trilho.content_margin_left = 5
	trilho.content_margin_right = 5
	t.set_stylebox("scroll", "VScrollBar", trilho)
	t.set_stylebox("grabber", "VScrollBar", caixa(BORDA_FRACA, BORDA_FRACA, 0, 4))
	t.set_stylebox("grabber_highlight", "VScrollBar", caixa(BORDA, BORDA, 0, 4))
	t.set_stylebox("grabber_pressed", "VScrollBar", caixa(OURO, OURO, 0, 4))
	t.set_stylebox("slider", "HSlider", _fininha(BURACO))
	t.set_stylebox("grabber_area", "HSlider", _fininha(OURO))
	t.set_stylebox("grabber_area_highlight", "HSlider", _fininha(OURO.lightened(0.2)))
	var balao := caixa(FUNDO, BORDA, 1, 6)
	balao.set_content_margin_all(8)
	t.set_stylebox("panel", "TooltipPanel", balao)
	t.set_color("font_color", "TooltipLabel", CREME)
	ThemeDB.get_default_theme().merge_with(t)

static func _abas(t: Theme) -> void:
	var dentro := caixa(Color(0, 0, 0, 0), BORDA_FRACA, 0, 0)
	dentro.border_width_top = 2
	dentro.content_margin_top = 14
	t.set_stylebox("panel", "TabContainer", dentro)
	for par: Array in [["tab_selected", Color("#5a4029"), OURO], ["tab_unselected", Color("#33241a"), BORDA_FRACA], ["tab_hovered", Color("#4a3524"), BORDA]]:
		for tipo: String in ["TabContainer", "TabBar"]:
			var c := caixa(par[1], par[2], 0, 0)
			c.corner_radius_top_left = 8
			c.corner_radius_top_right = 8
			c.border_width_top = 3
			c.content_margin_left = 20
			c.content_margin_right = 20
			c.content_margin_top = 8
			c.content_margin_bottom = 8
			t.set_stylebox(par[0], tipo, c)
			t.set_color("font_selected_color", tipo, OURO)
			t.set_color("font_unselected_color", tipo, FRACO)
			t.set_color("font_hovered_color", tipo, CREME)
	t.set_constant("side_margin", "TabContainer", 0)

# Desligada: trilho escuro com borda, pino claro à esquerda. Ligada: trilho aceso e o pino do outro lado. Apagada é a mesma, fraca.
static func _chavinhas(t: Theme) -> void:
	for ligada: bool in [false, true]:
		var nome := "checked" if ligada else "unchecked"
		t.set_icon(nome, "CheckButton", _chavinha(ligada, 1.0))
		t.set_icon(nome + "_disabled", "CheckButton", _chavinha(ligada, 0.45))

static func _chavinha(ligada: bool, forca: float) -> ImageTexture:
	var cores := [OURO, Color("#ffeab0"), Color("#fffdf6"), BORDA_FRACA] if ligada else [Color(BURACO, 1.0), FRACO, CREME, Color(BURACO, 1.0)]
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="44" height="24"><g opacity="%s">
		<rect x="1" y="1" width="42" height="22" rx="11" fill="#%s" stroke="#%s" stroke-width="2"/>
		<circle cx="%d" cy="12" r="7.5" fill="#%s" stroke="#%s" stroke-width="1.5"/></g></svg>""" % [forca,
		cores[0].to_html(false), cores[1].to_html(false), 32 if ligada else 12, cores[2].to_html(false), cores[3].to_html(false)]
	var lado := 1.5 if Toque.usando else 1.0  # no celular, maior
	var img := Image.new()
	img.load_svg_from_string(svg, lado * 2.0)  # o dobro dos pontos, pra não borrar na tela densa
	var textura := ImageTexture.create_from_image(img)
	textura.set_size_override(Vector2i(Vector2(44, 24) * lado))
	return textura

static func _fininha(cor: Color) -> StyleBoxFlat:
	var c := caixa(cor, cor, 0, 4)
	c.content_margin_top = 4
	c.content_margin_bottom = 4
	return c

static func caixa(fundo: Color, borda: Color, largura: int, canto: int) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fundo
	c.border_color = borda
	c.set_border_width_all(largura)
	c.set_corner_radius_all(canto)
	return c

# Placa grande, com sombra embaixo.
static func painel(folga := 20) -> StyleBoxFlat:
	var c := caixa(FUNDO, BORDA, 3, 14)
	c.shadow_color = Color(0, 0, 0, 0.45)
	c.shadow_size = 18
	c.shadow_offset = Vector2(0, 6)
	c.set_content_margin_all(folga)
	return c

# Plaquinha por cima do jogo.
static func placa(destaque := false) -> StyleBoxFlat:
	var c := caixa(Color("#2a1c12e0"), OURO if destaque else Color("#9a6f42b0"), 2, 9)
	c.set_content_margin_all(12)
	return c

# "normal", "mouse" ou "escolhido". São poucas e se repetem muito: ficam guardadas.
static func slot(estado: String) -> StyleBoxFlat:
	if not _caixas.has(estado):
		var c := caixa(BURACO, BORDA_FRACA, 2, 8)
		match estado:
			"mouse":
				c.bg_color = Color("#3a2a1df0")
				c.border_color = BORDA
			"escolhido":
				c.bg_color = Color("#4a3420f0")
				c.border_color = OURO
				c.set_border_width_all(3)
		_caixas[estado] = c
	return _caixas[estado]

static func titulo(texto: String, tamanho := 24) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", OURO)
	return l

# Nome de seção, pequeno e apagado.
static func rotulo(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", Tamanhos.letra(14))
	l.add_theme_color_override("font_color", FRACO)
	return l

static func contorno(l: Label, grossura := 6) -> void:
	l.add_theme_constant_override("outline_size", grossura)
	l.add_theme_color_override("font_outline_color", Color(0.07, 0.04, 0.02, 0.85))
