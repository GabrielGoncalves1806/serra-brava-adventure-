extends Control
class_name Arvore
# O desenho da árvore de caminhos: arrasta, aproxima e toca, como o mapa grande. Quem diz o que o nó tocado é, é a FichaDoNo.
# Feito = cheio, com um visto. Aberto = borda da cor do ramo, acesa. Fechado = só a sombra.

signal tocou(id: String)  # "" = tocou no vazio

const LADO := 68.0
const PERTO := 1.7
const LONGE := 0.6              # ou menos, até caber tudo
const ARRASTO := 10.0             # pixels até deixar de ser toque
const FUNDO := Color("#17110c")
const SOMBRA := Color("#6b5a48")

var escolhido := ""
var tapado := 0.0                 # quanto da direita a ficha cobre
var rodape := 0.0                 # e quanto de baixo os botões cobrem
var centro := Vector2.ZERO        # o que está no meio, em nós: x pra direita, y pra cima
var zoom := 1.0
var _de := Vector2.ZERO
var _apertou := false
var _arrastou := false
var _pincou := false
var _dedos: Dictionary = {}       # qual dedo -> onde está
var _icones: Dictionary = {}

func _init() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Pixels entre um nó e outro. No celular a letra é maior, e o nome precisa de lugar.
static func passo() -> Vector2:
	return Vector2(152, 154) if Toque.usando else Vector2(128, 130)

static func lugar(n: Dictionary) -> Vector2:
	return Vector2(n["onde"][0], n["onde"][1])

func _livre() -> Vector2:
	return size - Vector2(tapado, rodape)

func na_tela(onde: Vector2) -> Vector2:
	return _livre() / 2.0 + (onde - centro) * passo() * Vector2(1, -1) * zoom

func na_arvore(ponto: Vector2) -> Vector2:
	return centro + (ponto - _livre() / 2.0) / (passo() * Vector2(1, -1) * zoom)

static func a_vista() -> Array:
	var ramos := Caminhos.RAMOS.keys().filter(func(r: String) -> bool: return Caminhos.ramo_a_vista(r, Jogo.concluidos))
	return Dados.objetivos_arr.filter(func(n: Dictionary) -> bool: return n["ramo"] in ramos)

func no_em(ponto: Vector2) -> String:
	for n: Dictionary in a_vista():
		var falta := (ponto - na_tela(lugar(n))).abs() / zoom
		if maxf(falta.x, falta.y) < LADO * 0.62:
			return n["id"]
	return ""

# Tudo o que se vê, com a beirada: o centro não sai daqui.
func _moldura() -> Rect2:
	var r := Rect2(Vector2.ZERO, Vector2.ZERO)
	for n: Dictionary in a_vista():
		r = r.expand(lugar(n))
	return r

func _menor() -> float:
	var cabe := (size - Vector2(0, rodape)) / (passo() * (_moldura().size + Vector2(1.2, 1.2)))
	return minf(LONGE, minf(cabe.x, cabe.y))

func ir_pra(id: String) -> void:
	centro = lugar(Caminhos.no(id))
	_segurar()

func aproximar(quanto: float, em := Vector2.INF) -> void:
	var ponto := em if em != Vector2.INF else _livre() / 2.0
	var antes := na_arvore(ponto)
	zoom = clampf(zoom * quanto, _menor(), PERTO)
	centro += antes - na_arvore(ponto)
	_segurar()

func _andar(pixels: Vector2) -> void:
	centro += pixels / (passo() * Vector2(1, -1) * zoom)
	_segurar()

func _segurar() -> void:
	var r := _moldura()
	var cabe := _livre() / (passo() * zoom)
	for eixo: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:  # coube tudo: fica no meio
		centro[eixo] = r.get_center()[eixo] if r.size[eixo] + 1.0 < cabe[eixo] else clampf(centro[eixo], r.position[eixo], r.end[eixo])
	queue_redraw()

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()  # o que está aberto pulsa

# O dedo chega aqui como mouse; só interessa quando são dois.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_dedos.clear()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_dedos[event.index] = event.position
		else:
			_dedos.erase(event.index)
		_pincou = _dedos.size() > 1 or _pincou and not _dedos.is_empty()
	elif event is InputEventScreenDrag and _dedos.has(event.index):
		var outros := _dedos.keys().filter(func(i: int) -> bool: return i != event.index)
		if outros.size() == 1:
			var fixo: Vector2 = _dedos[outros[0]]
			var antes: Vector2 = _dedos[event.index]
			var meio: Vector2 = get_global_transform_with_canvas().affine_inverse() * ((fixo + event.position) / 2.0)
			aproximar(fixo.distance_to(event.position) / maxf(1.0, fixo.distance_to(antes)), meio)
			_andar((antes - event.position) / 2.0)
		_dedos[event.index] = event.position

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_de = event.position
					_arrastou = false
				elif _apertou and not _arrastou and not _pincou:
					tocou.emit(no_em(event.position))
				_apertou = event.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var forca: float = event.factor if event.factor > 0 else 1.0
					aproximar(pow(TelaMapa.PASSO, forca if event.button_index == MOUSE_BUTTON_WHEEL_UP else -forca), event.position)
	elif event is InputEventMouseMotion and _apertou and not _pincou:
		if not _arrastou and event.position.distance_to(_de) > ARRASTO:
			_arrastou = true
			_andar(_de - event.position)
		elif _arrastou:
			_andar(-event.relative)
	elif event is InputEventMagnifyGesture:
		aproximar(event.factor, event.position)
	elif event is InputEventPanGesture:
		_andar(event.delta * 12.0)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FUNDO)
	var nos := a_vista()
	for n: Dictionary in nos:
		for de: Dictionary in Caminhos.linhas(n):
			_linha(de, n)
	var agora: String = Jogo.progressao.atual()["id"]
	for n: Dictionary in nos:
		_no(n, n["id"] == agora)

func _linha(de: Dictionary, n: Dictionary) -> void:
	var a := na_tela(lugar(de))
	var b := na_tela(lugar(n))
	var cor: Color = Caminhos.RAMOS[n["ramo"]]["cor"]
	var feitos := Jogo.concluidos
	var forca := 0.95 if feitos.has(n["id"]) else 0.6 if feitos.has(de["id"]) else 0.0  # o que ainda não abriu fica cinza
	draw_line(a, b, Color(0, 0, 0, 0.55), 9.0 * zoom, true)
	draw_line(a, b, Color(cor.darkened(0.15), forca) if forca > 0.0 else Color(SOMBRA, 0.45), 4.5 * zoom, true)
	if de["ramo"] != n["ramo"]:  # onde o ramo nasce, o nome dele
		var nome: String = Caminhos.RAMOS[n["ramo"]]["nome"]
		_escrever((a + b) / 2.0 - Vector2(0, 10.0 * zoom), nome, roundi(Tamanhos.letra(16) * clampf(zoom, 0.7, 1.2)), cor, passo().x * 1.6 * maxf(zoom, 0.6), false)

func _no(n: Dictionary, agora: bool) -> void:
	var em := na_tela(lugar(n))
	var lado := LADO * zoom
	if not Rect2(Vector2.ZERO, size).grow(lado * 1.5).has_point(em):
		return
	var estado := Caminhos.estado(n, Jogo.concluidos)
	var cor: Color = Caminhos.RAMOS[n["ramo"]]["cor"]
	var canto := lado / 2.0 if Caminhos.repete(n) else 13.0 * zoom  # redondo = não acaba
	var folha := Rect2(em - Vector2.ONE * lado / 2.0, Vector2.ONE * lado)
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 420.0)
	if agora:
		_caixa(folha.grow((9.0 + 3.0 * pulso) * zoom), Color(Estilo.OURO, 0.16), Estilo.OURO, 3.0 * zoom, canto + 8.0 * zoom)
	elif estado == Caminhos.Estado.ABERTO:
		_caixa(folha.grow(6.0 * zoom), Color(cor, 0.10 + 0.12 * pulso), Color.TRANSPARENT, 0.0, canto + 6.0 * zoom)
	match estado:
		Caminhos.Estado.FEITO:
			_caixa(folha, cor.darkened(0.45), cor, 3.0 * zoom, canto)
		Caminhos.Estado.ABERTO:
			_caixa(folha, Color("#33241a"), cor, 4.0 * zoom, canto)
		_:
			_caixa(folha, Color("#41352a"), Color(SOMBRA, 0.8), 2.0 * zoom, canto)
	if n["id"] == escolhido:
		_caixa(folha.grow(3.0 * zoom), Color.TRANSPARENT, Color.WHITE, 2.5 * zoom, canto + 3.0 * zoom)
	var icone := _icone(n["icone"])
	if icone != null:
		draw_texture_rect(icone, folha.grow(-11.0 * zoom), false, Color(0.05, 0.03, 0.02, 0.9) if estado == Caminhos.Estado.FECHADO else Color.WHITE)
		if estado != Caminhos.Estado.FECHADO:
			MarcaDeNivel.tracar(self, folha.grow(-5.0 * zoom), Ficha.nivel(StringName(n["icone"])))
	if estado == Caminhos.Estado.FEITO:
		_visto(folha.position + Vector2(lado * 0.93, lado * 0.09))
	if estado != Caminhos.Estado.FECHADO and zoom > 0.62:
		_escrever(em + Vector2(0, lado / 2.0 + 27.0 * zoom), n["nome"], roundi(Tamanhos.letra(14) * zoom), Estilo.FRACO if estado == Caminhos.Estado.FEITO else Color.WHITE, (passo().x - 6.0) * zoom)

func _visto(em: Vector2) -> void:
	draw_circle(em, 12.0 * zoom, Color(0.05, 0.09, 0.05), true, -1.0, true)
	draw_circle(em, 10.0 * zoom, Jornada.VERDE, true, -1.0, true)
	draw_polyline(PackedVector2Array([em + Vector2(-4.5, 0.3) * zoom, em + Vector2(-1.2, 3.8) * zoom, em + Vector2(5.0, -3.6) * zoom]), Color(0.05, 0.12, 0.05), 3.0 * zoom, true)

func _caixa(onde: Rect2, fundo: Color, borda: Color, grossa: float, canto: float) -> void:
	var c := Estilo.caixa(fundo, borda, roundi(grossa), roundi(canto))
	c.anti_aliasing = true
	draw_style_box(c, onde)

func _icone(nome: String) -> Texture2D:
	if not _icones.has(nome):
		_icones[nome] = Dados.icone(StringName(nome))
	return _icones[nome]

# No meio, em até duas linhas.
func _escrever(em: Vector2, texto: String, letra: int, cor: Color, largura: float, com_fundo := true) -> void:
	var fonte := ThemeDB.fallback_font
	var canto := em - Vector2(largura / 2.0, 0)
	var ocupa := fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra, 2)
	if com_fundo:
		draw_rect(Rect2(em - Vector2(ocupa.x / 2.0 + 3.0, letra), Vector2(ocupa.x + 6.0, ocupa.y)), Color(FUNDO, 0.8))  # a linha do tronco passa por trás
	draw_multiline_string_outline(fonte, canto, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra, 2, 5, Color(0.07, 0.04, 0.02, 0.9))
	draw_multiline_string(fonte, canto, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra, 2, cor)
