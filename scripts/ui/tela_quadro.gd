extends CanvasLayer
class_name TelaQuadro
# O quadro de força aberto: a conta da rede em cima, e embaixo tudo que está ligado, com a chave de cada grupo.

var jogador: Jogador
var barra: BarraDeForca
var recado := Label.new()
var linhas: Array[LinhaDoQuadro] = []
var rola := ScrollContainer.new()
var marcada := 0  # a linha em que o direcional do controle está
var _quadro: Estrutura
var _lista := VBoxContainer.new()
var _visto: Array = []

static func letra(tamanho: int, cor: Color, em: Label = null) -> Label:
	var l := em if em != null else Label.new()
	l.add_theme_font_size_override("font_size", Tamanhos.letra(tamanho))
	l.add_theme_color_override("font_color", cor)
	return l

func montar(dono: Jogador) -> void:
	jogador = dono
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("fecha_ao_desmaiar")
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var largura := 1120.0 if Toque.usando else 600.0
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8 if Toque.usando else 10)
	Tamanhos.placa(self).add_child(coluna)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	var titulo := letra(26, Estilo.OURO)
	titulo.text = "Quadro de força"
	titulo.size_flags_horizontal = Control.SIZE_FILL if Toque.usando else Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	recado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letra(17, Estilo.CREME, recado)
	if Toque.usando:  # a altura é pouca: o recado sobe
		recado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(recado)
	var sair := Button.new()
	sair.text = "Fechar"
	sair.focus_mode = Control.FOCUS_NONE
	sair.pressed.connect(fechar)
	topo.add_child(Tamanhos.botao(sair, 124.0))
	coluna.add_child(topo)
	barra = BarraDeForca.new(largura)
	coluna.add_child(barra)
	if not Toque.usando:
		coluna.add_child(recado)
	rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rola.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	rola.custom_minimum_size = Vector2(largura, 390 if Toque.usando else 268)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_right", 10)
	margem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margem.mouse_filter = Control.MOUSE_FILTER_PASS
	_lista.add_theme_constant_override("separation", 4 if Toque.usando else 6)
	_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	margem.add_child(_lista)
	rola.add_child(margem)
	coluna.add_child(rola)
	Eventos.quadro_aberto.connect(abrir)

func abrir(e: Estrutura) -> void:
	_quadro = e
	visible = true
	rola.scroll_vertical = 0
	marcada = 0
	_montar_lista()
	get_tree().set_group("so_jogando", "visible", false)
	Jogo.pausar(true)
	Controle.direcional = _andar

func fechar() -> void:
	visible = false
	Controle.direcional = Callable()
	get_tree().set_group("so_jogando", "visible", true)
	Jogo.pausar(false)

func _exit_tree() -> void:
	if visible:
		Controle.direcional = Callable()

func _rede() -> Rede:
	return Jogo.fabrica.energia.rede(_quadro)

func _montar_lista() -> void:
	for l in linhas:
		_lista.remove_child(l)
		l.queue_free()
	linhas.clear()
	for g: Dictionary in (_rede().grupos() if _rede() != null else []):
		var l := LinhaDoQuadro.new(g)
		l.chave.toggled.connect(_na_chave.bind(l.tipo))
		linhas.append(l)
		_lista.add_child(l)
	_atualizar()

func _na_chave(ligada: bool, tipo: String) -> void:
	Sons.tocar("alavanca")
	var problema := jogador.interacao.desligar(_quadro, tipo, not ligada)
	if problema != "":
		Eventos.aviso.emit(problema)
	Jogo.fabrica.passo(0.0)  # a conta nova já nesta olhada
	_atualizar()

# O mundo fica parado, mas a fábrica anda, como nas telas das máquinas.
func _process(dt: float) -> void:
	if not visible:
		return
	if get_tree().paused:
		Jogo.fabrica.passo(minf(dt, 0.1))
	if _visto != _o_que_ha():
		_atualizar()

func _o_que_ha() -> Array:
	return _rede().grupos() if _rede() != null else []

# Ninguém troca de lugar com a tela aberta: a ordem nova fica pra próxima vez que abrir.
func _atualizar() -> void:
	_visto = _o_que_ha()
	for l in linhas:
		var dele := _visto.filter(func(g: Dictionary) -> bool: return g["tipo"] == l.tipo and g["ligado"] == l.ligado)
		var outro := _visto.filter(func(g: Dictionary) -> bool: return g["tipo"] == l.tipo and g["ligado"] != l.ligado)
		if not dele.is_empty():
			l.mostrar(dele[0])
			l.visible = true
		elif not outro.is_empty() and not linhas.any(func(o: LinhaDoQuadro) -> bool: return o != l and o.tipo == l.tipo and o.visible and o.ligado != l.ligado):
			l.mostrar(outro[0])
		else:  # a outra metade do grupo juntou com esta
			l.visible = false
	var r := _rede()
	barra.mostrar(r)
	recado.text = _dizer(r)
	recado.add_theme_color_override("font_color", barra.cor().lightened(0.3))
	if Controle.usando and marcada < linhas.size():
		linhas[marcada].marcar(true)

func _dizer(r: Rede) -> String:
	if r == null:
		return LinhaDaRede.SEM_FIO
	if r.gera == 0:
		return "Ninguém está dando energia"
	if r.falta():
		return "Falta força: tudo anda a %d%%" % r.por_cento()
	if r.usa >= r.gera * QuadroVivo.PERTO:
		return "No limite: sobra só %d" % (r.gera - r.usa) if r.gera > r.usa else "No limite: não sobra nada"
	return "Tudo anda na velocidade cheia"

# O direcional do controle: de chave em chave, com o cursor junto. Aí o A liga e desliga.
func _andar(pra: Vector2i) -> void:
	if pra.y == 0:
		return
	var i := marcada + pra.y
	while i >= 0 and i < linhas.size() and not (linhas[i].chave.visible and linhas[i].visible):
		i += pra.y
	if i < 0 or i >= linhas.size():
		if pra.y < 0:  # no alto da lista não há chave: ela só rola até o começo
			rola.scroll_vertical = 0
		return
	linhas[marcada].marcar(false)
	marcada = i
	linhas[i].marcar(true)
	rola.ensure_control_visible(linhas[i])
	await get_tree().process_frame
	if visible and i == marcada and i < linhas.size():
		Controle.por_cursor(get_viewport(), linhas[i].chave.get_global_rect().get_center())

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("inventario") or event.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		# espera a tecla deixar de ser "recém apertada", senão o jogador abre de novo no mesmo instante
		await get_tree().physics_frame
		await get_tree().physics_frame
		fechar()
