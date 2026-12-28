extends CanvasLayer
class_name TelaMapa
# O mapa aberto: arrasta, aproxima e marca. O jogo para, como na mochila.

const ESCALA := Vector2(0.5, 18.0)  # pixels por metro
const PASSO := 1.25
const ARRASTO := 10.0     # pixels até deixar de ser toque
const DEDO := 26.0        # de quão longe se pega um marcador
const MOLDURA := 14.0

var jogador: Jogador
var desenho := DesenhoMapa.new()
var ficha := FichaMarcador.new()
var _por_cima := Control.new()
var _margem := MarginContainer.new()
var _topo := HBoxContainer.new()  # no celular some com a ficha aberta: as duas não cabem na altura
var _marcado := -1             # id do marcador da ficha; -1 = nenhum
var _lugar := Vector3.INF      # onde o marcador novo vai ficar; INF = nenhum
var _de := Vector2.ZERO
var _apertou := false
var _arrastou := false
var _dedos: Dictionary = {}    # qual dedo -> onde está
var _pincou := false           # vale até tirar todos os dedos

func montar(dono: Jogador) -> void:
	jogador = dono
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("fecha_ao_desmaiar")
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margem)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.painel(MOLDURA))
	_margem.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	_topo.add_theme_constant_override("separation", 10)
	_topo.add_child(Estilo.titulo("Mapa", 26))
	var ajuda := Estilo.rotulo("Toque num lugar pra marcar" if Toque.usando else "Clique num lugar pra marcar · Arrastar anda · Roda aproxima")
	ajuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_topo.add_child(ajuda)
	for par: Array in [["Marcar aqui", func() -> void: _propor(jogador.corpo.position)], ["Onde estou", ir_pra_mim], ["-", func() -> void: aproximar(1.0 / PASSO)], ["+", func() -> void: aproximar(PASSO)], ["Fechar", fechar]]:
		var b := Button.new()
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(48, 44)
		b.pressed.connect(par[1])
		_topo.add_child(Tamanhos.botao(b))
	coluna.add_child(_topo)
	desenho.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desenho.mouse_filter = Control.MOUSE_FILTER_STOP
	desenho.gui_input.connect(_mexer)
	coluna.add_child(desenho)
	_por_cima.set_anchors_preset(Control.PRESET_FULL_RECT)
	_por_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_cima.draw.connect(_enfeitar)
	desenho.add_child(_por_cima)
	ficha.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ficha.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ficha.offset_right = -10
	ficha.offset_top = 10
	desenho.add_child(ficha)
	ficha.guardou.connect(_guardar)
	ficha.fechou.connect(_largar)
	ficha.mudou.connect(func(dados: Dictionary) -> void: Jogo.mapa.mudar(jogador, _marcado, dados))
	ficha.apagou.connect(func() -> void:
		Jogo.mapa.apagar(jogador, _marcado)
		_largar())
	desenho.escala = 4.0

func abrir() -> void:
	var lado := int(Toque.recuo()) if Toque.usando else 24  # o corte da câmera do aparelho
	for par: Array in [["margin_left", lado], ["margin_right", lado], ["margin_top", 12], ["margin_bottom", 12]]:
		_margem.add_theme_constant_override(par[0], par[1])
	visible = true
	get_tree().set_group("so_jogando", "visible", false)
	Jogo.pausar(true)
	ir_pra_mim()

func fechar() -> void:
	_largar()
	_apertou = false
	_dedos.clear()
	visible = false
	get_tree().set_group("so_jogando", "visible", true)
	Jogo.pausar(false)

func ir_pra_mim() -> void:
	desenho.centro = _aqui()

func _aqui() -> Vector2:
	return Vector2(jogador.corpo.position.x, jogador.corpo.position.z)

# em: o ponto da tela que não sai do lugar; INF = o meio.
func aproximar(quanto: float, em := Vector2.INF) -> void:
	var ponto := em if em != Vector2.INF else desenho.size / 2.0
	var antes := desenho.no_mundo(ponto)
	var menor := clampf(minf(desenho.size.x, desenho.size.y) / (Mundo.ATE - Mundo.DE) * 0.9, ESCALA.x, 2.0)  # o mundo quase todo cabe
	desenho.escala = clampf(desenho.escala * quanto, menor, ESCALA.y)
	_andar(antes - desenho.no_mundo(ponto))

func _andar(metros: Vector2) -> void:
	desenho.centro = (desenho.centro + metros).clamp(Vector2.ONE * Mundo.DE, Vector2.ONE * Mundo.ATE)

func _input(event: InputEvent) -> void:
	if Teclas.apertou(self, event, "mapa"):
		if Jogo.pausado and not visible:
			return
		if visible:
			fechar()
		else:
			abrir()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		if ficha.visible:
			_largar()
		else:
			fechar()
		get_viewport().set_input_as_handled()
	elif visible:
		_pinca(event)

# O dedo já chega no mapa como mouse; aqui só interessa quando são dois.
func _pinca(event: InputEvent) -> void:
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
			var meio: Vector2 = desenho.get_global_transform_with_canvas().affine_inverse() * ((fixo + event.position) / 2.0)
			aproximar(fixo.distance_to(event.position) / maxf(1.0, fixo.distance_to(antes)), meio)
			_andar((antes - event.position) / 2.0 / desenho.escala)
		_dedos[event.index] = event.position

func _mexer(event: InputEvent) -> void:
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
					aproximar(pow(PASSO, forca if event.button_index == MOUSE_BUTTON_WHEEL_UP else -forca), event.position)
	elif event is InputEventMouseMotion and _apertou and not _pincou:
		if not _arrastou and event.position.distance_to(_de) > ARRASTO:
			_arrastou = true
			_andar((_de - event.position) / desenho.escala)
		elif _arrastou:
			_andar(-event.relative / desenho.escala)
	elif event is InputEventMagnifyGesture:
		aproximar(event.factor, event.position)
	elif event is InputEventPanGesture:
		_andar(event.delta * 12.0 / desenho.escala)

# Num marcador, abre a ficha dele. No vazio, propõe um novo.
func _tocar(ponto: Vector2) -> void:
	var perto := DEDO
	var qual := {}
	for m: Dictionary in Jogo.mapa.marcadores:
		var d := desenho.na_tela(Vector2(m["lugar"].x, m["lugar"].z)).distance_to(ponto)
		if d < perto:
			perto = d
			qual = m
	if qual.is_empty():
		var onde := desenho.no_mundo(ponto)
		if Mundo.dentro(Vector3i(floori(onde.x), 0, floori(onde.y))):
			_propor(Vector3(onde.x, Jogo.mundo.altura(floori(onde.x), floori(onde.y)), onde.y))
		return
	_lugar = Vector3.INF
	_marcado = qual["id"]
	_mostrar_ficha(qual, false, qual["lugar"])

func _propor(lugar: Vector3) -> void:
	var mudou_de_lugar := _lugar != Vector3.INF
	_lugar = lugar
	_marcado = -1
	var n := Jogo.mapa.marcadores.size()
	var m := {"nome": "Marcador %d" % (n + 1), "cor": n % Mapa.CORES.size(), "a_vista": true}
	if mudou_de_lugar:  # tocou em outro canto antes de guardar: o que já escolheu fica
		m.merge({"nome": ficha.nome.text, "cor": ficha.cor}, true)
	_mostrar_ficha(m, true, lugar)

func _mostrar_ficha(m: Dictionary, novo: bool, lugar: Vector3) -> void:
	var onde := Vector2(lugar.x, lugar.z)
	ficha.abrir(m, novo, onde.distance_to(_aqui()))
	if Toque.usando and _topo.visible:
		_topo.visible = false
		await get_tree().process_frame  # o mapa cresce pro lugar dos botões
	_descobrir(onde)

# O lugar não fica escondido atrás da ficha nem fora da tela.
func _descobrir(onde: Vector2) -> void:
	var livre := Rect2(Vector2.ZERO, desenho.size - Vector2(ficha.size.x + 20.0, 0)).grow(-40.0)
	var ponto := desenho.na_tela(onde)
	desenho.centro += (ponto - ponto.clamp(livre.position, livre.end)) / desenho.escala

func _guardar(nome: String, cor: int) -> void:
	var problema := Jogo.mapa.criar(jogador, _lugar, nome, cor)
	if problema == "":
		_largar()
	else:
		Eventos.aviso.emit(problema)

func _largar() -> void:
	ficha.fechar()
	_topo.visible = true
	_marcado = -1
	_lugar = Vector3.INF

func _process(_dt: float) -> void:
	if visible:
		desenho.olhar(desenho.centro, desenho.escala)
		_por_cima.queue_redraw()

func _enfeitar() -> void:
	DesenhoMapa.seta(_por_cima, desenho.na_tela(_aqui()), DesenhoMapa.frente(jogador), 13.0)
	for m: Dictionary in Jogo.mapa.marcadores:
		_desenhar(m["lugar"], m["nome"], Color(Mapa.CORES[m["cor"]], 1.0 if m["a_vista"] else 0.4), m["id"] == _marcado)
	for e in Portais.no_mapa():
		var la := desenho.na_tela(Vector2(e["lugar"].x, e["lugar"].z))
		DesenhoMapa.portal(_por_cima, la, 11.0, e["ligado"])
		_escrever(la, e["nome"], 1.0 if e["ligado"] else 0.6)
	for c in Jogo.caidos.marcas():
		var lugar := Vector2(c["lugar"].x, c["lugar"].z)
		DesenhoMapa.mochila(_por_cima, desenho.na_tela(lugar), 12.0)
		_escrever(desenho.na_tela(lugar), "%s · %d m" % [c["nome"], roundi(lugar.distance_to(_aqui()))], 1.0)
	for a in DesenhoMapa.amigos():
		DesenhoMapa.seta(_por_cima, desenho.na_tela(a["onde"]), a["pra"], 12.0, a["cor"])
		_escrever(desenho.na_tela(a["onde"]), a["nome"], a["cor"].a)
	if _lugar != Vector3.INF:
		_desenhar(_lugar, ficha.nome.text, Mapa.CORES[ficha.cor], true)

func _desenhar(lugar: Vector3, nome: String, cor: Color, escolhido: bool) -> void:
	var onde := desenho.na_tela(Vector2(lugar.x, lugar.z))
	if escolhido:
		_por_cima.draw_arc(onde, 19.0, 0, TAU, 32, Color.WHITE, 3.0, true)
	DesenhoMapa.losango(_por_cima, onde, 10.0, cor)
	_escrever(onde, nome, cor.a)

func _escrever(onde: Vector2, nome: String, forca: float) -> void:
	var letra := ThemeDB.fallback_font
	var canto := onde + Vector2(-150, 32)
	_por_cima.draw_string_outline(letra, canto, nome, HORIZONTAL_ALIGNMENT_CENTER, 300, 16, 6, Color(0.07, 0.04, 0.02, 0.85 * forca))
	_por_cima.draw_string(letra, canto, nome, HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color(Estilo.CREME, forca))
