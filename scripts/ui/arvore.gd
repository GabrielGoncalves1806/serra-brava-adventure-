extends Control
class_name Arvore
# O mapa de quests de uma aba: arrasta, aproxima e toca, como o mapa grande. Quem diz o que o nó tocado é, é a FichaDoNo.
# Feito = cheio, com um visto. Aberto = borda da cor do ramo, acesa. Fechado = só a sombra e, se o que falta é de outra aba, o nome do que falta.
# O lugar de cada um sai da Arrumacao; o espaço entre eles, do tamanho da tela, pra caber sem arrastar.

signal tocou(id: String)
signal quer_aba(ramo: String)

const LADO := 68.0
const PERTO := 1.7
const ARRASTO := 10.0             # pixels até deixar de ser toque
const FUNDO := Color("#17110c")
const SOMBRA := Color("#6b5a48")
const FOLGA := Vector2(170, 176)  # daí pra cima, um nó fica perdido do outro
const BEIRA := 8.0
const AVISO := 40.0               # o que a aba fechada diz, no alto

var ramo := Caminhos.TRONCO
var escolhido := ""
var centro := Vector2.ZERO        # o que está no meio da tela, em pixels do desenho
var zoom := 1.0
var _onde := {}                   # id -> coluna e fileira
var _tamanho := Vector2.ONE       # quantas colunas e fileiras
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
	resized.connect(_segurar)

func abrir(qual: String) -> void:
	ramo = qual
	_onde = Arrumacao.da_aba(qual)
	_tamanho = Vector2.ONE
	for id: String in _onde:
		_tamanho = _tamanho.max(Vector2(_onde[id]) + Vector2.ONE)
	zoom = 1.0
	_segurar()

# O menor lugar de um nó com o nome embaixo. Na aba que não couber assim, se arrasta.
static func aperto() -> Vector2:
	return Vector2(116, 128) if Toque.usando else Vector2(112, 116)

func _fechada() -> bool:
	return not Caminhos.ramo_a_vista(ramo, Jogo.concluidos)

func _alto() -> float:
	return AVISO if _fechada() else 0.0

# Pixels entre um nó e outro.
func passo() -> Vector2:
	return ((size - Vector2(BEIRA * 2.0, _alto())) / _tamanho).clamp(aperto(), FOLGA)

# O meio do nó, em pixels do desenho: o nome fica embaixo, então ele sobe um pouco no lugar dele.
func lugar(id: String) -> Vector2:
	return (Vector2(_onde[id]) + Vector2(0.5, 0.5)) * passo() - Vector2(0, Tamanhos.letra(17))

func na_tela(ponto: Vector2) -> Vector2:
	return (size + Vector2(0, _alto())) / 2.0 + (ponto - centro) * zoom

func no_desenho(ponto: Vector2) -> Vector2:
	return centro + (ponto - (size + Vector2(0, _alto())) / 2.0) / zoom

func no_em(ponto: Vector2) -> String:
	for id: String in _onde:
		var falta := (ponto - na_tela(lugar(id))).abs() / zoom
		if maxf(falta.x, falta.y) < LADO * 0.66:
			return id
	return ""

# As abas que este nó abre, embaixo dele: ramo -> onde. Só na principal, que é uma fileira só e tem lugar.
func portas(id: String) -> Dictionary:
	var r := {}
	if ramo == Caminhos.TRONCO and _tamanho.y == 1.0:
		var alto := Tamanhos.letra(12) + 14.0
		for outro: String in Caminhos.abas():
			if Caminhos.abre_com(outro).get("id", "") == id:
				var largo := minf(passo().x - 3.0, Tamanhos.letra(112))
				var em := lugar(id) + Vector2(-largo / 2.0, LADO / 2.0 + Tamanhos.letra(13) * 3.0 + 14.0 + r.size() * (alto + 6.0))
				r[outro] = Rect2(na_tela(em), Vector2(largo, alto) * zoom)
	return r

func ir_pra(id: String) -> void:
	centro = lugar(id)
	_segurar()

func aproximar(quanto: float, em := Vector2.INF) -> void:
	var ponto := em if em != Vector2.INF else size / 2.0
	var antes := no_desenho(ponto)
	var cabe := size / (passo() * _tamanho)
	zoom = clampf(zoom * quanto, minf(1.0, minf(cabe.x, cabe.y)), PERTO)  # de longe, até ver a aba inteira
	centro += antes - no_desenho(ponto)
	_segurar()

func _andar(pixels: Vector2) -> void:
	centro += pixels / zoom
	_segurar()

# Coube: fica no meio. Não coube: a beirada do desenho não passa da beirada da tela.
func _segurar() -> void:
	var tudo := passo() * _tamanho
	var meia := (size - Vector2(0, _alto())) / 2.0 / zoom
	for eixo: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		centro[eixo] = tudo[eixo] / 2.0 if tudo[eixo] <= meia[eixo] * 2.0 + 1.0 else clampf(centro[eixo], meia[eixo], tudo[eixo] - meia[eixo])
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
					_tocar(event.position)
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

func _tocar(ponto: Vector2) -> void:
	for id: String in _onde:
		var abre := portas(id)
		for outro: String in abre:
			if abre[outro].has_point(ponto):
				quer_aba.emit(outro)
				return
	if no_em(ponto) != "":
		tocou.emit(no_em(ponto))

func _draw() -> void:
	var nos := Caminhos.do_ramo(ramo)
	for mao in 3:  # primeiro a sombra de todas, depois as apagadas, e as acesas por cima
		for n: Dictionary in nos:
			for de: Dictionary in n["pede"].map(Caminhos.no):
				if de["ramo"] == ramo and (mao == 0 or Jogo.concluidos.has(de["id"]) == (mao == 2)):
					_linha(de, n, mao == 0)
	var agora: String = Jogo.progressao.atual()["id"]
	for n: Dictionary in nos:
		_no(n, n["id"] == agora)
		var abre := portas(n["id"])
		for outro: String in abre:
			_porta(outro, abre[outro])
	if _fechada():
		_escrever(Vector2(size.x / 2.0, 14.0 + Tamanhos.letra(16)), "Abre com %s" % Caminhos.abre_com(ramo)["nome"], Tamanhos.letra(16), Estilo.OURO, size.x - 20.0, false)

func _linha(de: Dictionary, n: Dictionary, sombra: bool) -> void:
	var cor: Color = Caminhos.RAMOS[ramo]["cor"]
	var feitos := Jogo.concluidos
	var forca := 0.95 if feitos.has(n["id"]) else 0.6 if feitos.has(de["id"]) else 0.0  # o que ainda não abriu fica cinza
	var sobe := Vector2(0.5, 0.5) * passo() - Vector2(0, Tamanhos.letra(17))
	var pontos := PackedVector2Array()
	for p: Vector2 in Arrumacao.linha(Vector2(_onde[de["id"]]), Vector2(_onde[n["id"]])):
		pontos.append(na_tela(p * passo() + sobe))
	if sombra:
		draw_polyline(pontos, Color("#0c0805"), 9.0 * zoom, true)
	else:
		draw_polyline(pontos, cor.darkened(0.15).lerp(AbasDaJornada.pagina(ramo), 1.0 - forca) if forca > 0.0 else SOMBRA.darkened(0.45), 4.5 * zoom, true)

func _no(n: Dictionary, agora: bool) -> void:
	var em := na_tela(lugar(n["id"]))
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
	if Jogo.progressao.esperam().has(n["id"]):
		Embrulho.tracar(self, folha.position + Vector2(lado * 0.93, lado * 0.09), (17.0 if Toque.usando else 14.0) * zoom)
	elif estado == Caminhos.Estado.FEITO:
		_visto(folha.position + Vector2(lado * 0.93, lado * 0.09))
	var embaixo := em + Vector2(0, lado / 2.0 + (10.0 + Tamanhos.letra(13)) * zoom)
	var letra := roundi(Tamanhos.letra(13) * zoom)
	if estado != Caminhos.Estado.FECHADO:
		_escrever(embaixo, n["nome"], letra, Estilo.FRACO if estado == Caminhos.Estado.FEITO else Color.WHITE, (passo().x - 6.0) * zoom)
	else:
		var de_fora := Caminhos.falta(n, Jogo.concluidos).filter(func(o: Dictionary) -> bool: return o["ramo"] != ramo)
		if not de_fora.is_empty() and not _fechada():  # o que falta está em outra aba: diz o quê, na cor de lá
			_escrever(embaixo, "Falta " + de_fora[0]["nome"], letra, Color(Caminhos.RAMOS[de_fora[0]["ramo"]]["cor"], 0.8), (passo().x - 6.0) * zoom)

func _porta(outro: String, onde: Rect2) -> void:
	var cor := AbasDaJornada.cor_de(outro)
	var c := Estilo.caixa(FUNDO.lerp(cor, 0.12), Color(cor, 0.6), 2, 0)
	c.corner_radius_top_left = 7
	c.corner_radius_top_right = 7
	draw_style_box(c, onde)
	var lado := onde.size.y - 8.0 * zoom
	draw_texture_rect(_icone(Caminhos.RAMOS[outro]["icone"]), Rect2(onde.position + Vector2.ONE * 4.0 * zoom, Vector2.ONE * lado), false, AbasDaJornada.tinta(outro))
	var letra := roundi(Tamanhos.letra(12) * zoom)
	var largo := onde.size.x - lado - 11.0 * zoom
	while letra > 8 and not cabe(Caminhos.RAMOS[outro]["nome"], letra, largo):
		letra -= 1
	draw_string(ThemeDB.fallback_font, onde.position + Vector2(lado + 7.0 * zoom, onde.size.y / 2.0 + letra * 0.36), Caminhos.RAMOS[outro]["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, letra, cor)

func _visto(em: Vector2) -> void:
	draw_circle(em, 12.0 * zoom, Color(0.05, 0.09, 0.05), true, -1.0, true)
	draw_circle(em, 10.0 * zoom, Jornada.VERDE, true, -1.0, true)
	draw_polyline(PackedVector2Array([em + Vector2(-4.5, 0.3) * zoom, em + Vector2(-1.2, 3.8) * zoom, em + Vector2(5.0, -3.6) * zoom]), Color(0.05, 0.12, 0.05), 3.0 * zoom, true)

func _caixa(onde: Rect2, fundo: Color, borda: Color, grossa: float, canto: float) -> void:
	var c := Estilo.caixa(fundo, borda, roundi(grossa), roundi(canto))
	c.anti_aliasing = true
	draw_style_box(c, onde)

static func cabe(texto: String, letra: int, largura: float) -> bool:
	var fonte := ThemeDB.fallback_font
	var maior := Array(texto.split(" ")).map(func(p: String) -> float: return fonte.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x).max() as float
	return maior <= largura and fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra).y < fonte.get_height(letra) * 2.5

func _icone(nome: String) -> Texture2D:
	if not _icones.has(nome):
		_icones[nome] = Dados.icone(StringName(nome))
	return _icones[nome]

# No meio, em até duas linhas: a letra encolhe até caber, sem partir palavra.
func _escrever(em: Vector2, texto: String, letra: int, cor: Color, largura: float, com_fundo := true) -> void:
	var fonte := ThemeDB.fallback_font
	while letra > 8 and not cabe(texto, letra, largura):
		letra -= 1
	var canto := em - Vector2(largura / 2.0, 0)
	var ocupa := fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra, 2)
	if com_fundo:
		draw_rect(Rect2(em - Vector2(ocupa.x / 2.0 + 3.0, letra), Vector2(ocupa.x + 6.0, ocupa.y)), Color(AbasDaJornada.pagina(ramo), 0.8))  # se uma linha passar por trás
	draw_multiline_string_outline(fonte, canto, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra, 2, 5, Color(0.07, 0.04, 0.02, 0.9))
	draw_multiline_string(fonte, canto, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, letra, 2, cor)
