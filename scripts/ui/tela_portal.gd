extends CanvasLayer
class_name TelaPortal
# O portal aberto: a alavanca, o nome, e a lista dos outros, pra escolher em qual sair. O recém-posto começa pedindo o nome, já com um pronto.

const SOZINHO := "Falta outro portal: ponha mais um em algum lugar, e de um se sai no outro"

var jogador: Jogador
var chave := CheckButton.new()
var recado := Label.new()
var linhas: Array[LinhaDoPortal] = []
var rola := ScrollContainer.new()
var marcada := 0  # a linha em que o direcional do controle está
var _portal: Estrutura
var _novo := false
var _lista := VBoxContainer.new()
var _titulo := TelaQuadro.letra(26, Estilo.OURO)
var de_nome := NomeDoPortal.new()     # só uma das duas aparece
var de_lista := VBoxContainer.new()
var _trocar := Button.new()
var _disse := ""                      # por que não deu pra ir, até a próxima coisa que se faça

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
	var largura := 1080.0 if Toque.usando else 640.0
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	coluna.custom_minimum_size.x = largura
	Tamanhos.placa(self).add_child(coluna)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.clip_text = true
	topo.add_child(_titulo)
	_trocar.text = "Trocar nome"
	_trocar.pressed.connect(_pedir_nome)
	topo.add_child(NomeDoPortal.botao(_trocar, 150.0))
	var sair := Button.new()
	sair.text = "Fechar"
	sair.pressed.connect(fechar)
	topo.add_child(NomeDoPortal.botao(sair, 124.0))
	coluna.add_child(topo)
	de_nome.guardou.connect(_guardar)
	coluna.add_child(de_nome)
	_montar_lista(coluna, largura)
	Eventos.portal_aberto.connect(abrir)
	Jogo.portais.mudou.connect(func() -> void:
		if visible and de_lista.visible:
			_refazer())

func _montar_lista(coluna: VBoxContainer, largura: float) -> void:
	de_lista.add_theme_constant_override("separation", 10)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	chave.text = "Ligado"
	chave.focus_mode = Control.FOCUS_NONE
	chave.toggled.connect(_na_chave)
	linha.add_child(Tamanhos.botao(chave, 190.0))
	recado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	TelaQuadro.letra(16, Estilo.CREME, recado)
	linha.add_child(recado)
	de_lista.add_child(linha)
	rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rola.custom_minimum_size = Vector2(largura, 370 if Toque.usando else 300)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_right", 10)
	margem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margem.mouse_filter = Control.MOUSE_FILTER_PASS
	_lista.add_theme_constant_override("separation", 6)
	_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	margem.add_child(_lista)
	rola.add_child(margem)
	de_lista.add_child(rola)
	coluna.add_child(de_lista)

func abrir(e: Estrutura, novo: bool) -> void:
	_portal = e
	_novo = novo
	visible = true
	get_tree().set_group("so_jogando", "visible", false)
	Jogo.pausar(true)
	Controle.direcional = _andar
	if novo:
		_pedir_nome()
	else:
		_mostrar_lista()

func fechar() -> void:
	visible = false
	de_nome.largar()
	Controle.direcional = Callable()
	get_tree().set_group("so_jogando", "visible", true)
	Jogo.pausar(false)

func _exit_tree() -> void:
	if visible:
		Controle.direcional = Callable()

func _pedir_nome() -> void:
	_titulo.text = "Que nome ele vai ter?"
	_trocar.visible = false
	de_lista.visible = false
	de_nome.comecar(Portais.de(_portal).nome, Jogo.portais.sugerir(_portal))

func _guardar(nome: String) -> void:
	var problema: String = Jogo.portais.batizar(jogador, _portal, nome)
	if problema != "":
		_titulo.text = problema
		return
	de_nome.largar()
	if _novo:
		fechar()
	else:
		_mostrar_lista()

func _mostrar_lista() -> void:
	_novo = false
	_disse = ""
	_trocar.visible = true
	de_nome.visible = false
	de_lista.visible = true
	rola.scroll_vertical = 0
	marcada = 0
	_refazer()
	if Controle.usando and not linhas.is_empty():  # o cursor já no destino guardado: usar e A, e foi
		por_cursor()

# O destino da plaquinha primeiro; depois, do mais perto pro mais longe.
func _refazer() -> void:
	for l in linhas:
		_lista.remove_child(l)
		l.queue_free()
	linhas.clear()
	for c in _lista.get_children():
		c.queue_free()
	_titulo.text = Portais.de(_portal).nome
	var virado: Estrutura = Jogo.portais.destino(_portal)
	var outros: Array[Estrutura] = Jogo.portais.outros(_portal)
	var peso := func(e: Estrutura) -> float: return -1.0 if e == virado else e.position.distance_to(_portal.position)
	outros.sort_custom(func(a: Estrutura, b: Estrutura) -> bool: return peso.call(a) < peso.call(b))
	for e in outros:
		var l := LinhaDoPortal.new(e, _portal, e == virado)
		l.pressed.connect(_ir.bind(e))
		linhas.append(l)
		_lista.add_child(l)
	if outros.is_empty():
		var so := TelaQuadro.letra(18, Estilo.FRACO)
		so.text = SOZINHO
		so.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lista.add_child(so)
	_atualizar()

func _atualizar() -> void:
	chave.set_pressed_no_signal(not _portal.desligada)
	chave.text = "Desligado" if _portal.desligada else "Ligado"
	for l in linhas:
		l.mostrar(Jogo.portais.problema(_portal, l.portal))
	recado.text = _disse if _disse != "" else _dizer()

func _dizer() -> String:
	if _portal.desligada:
		return "Não gasta energia, e ninguém chega por ele"
	var r := Jogo.fabrica.energia.rede(_portal)
	if r == null or r.gera == 0:
		var alguem := linhas.any(func(l: LinhaDoPortal) -> bool: return Jogo.portais.problema(_portal, l.portal) == "")
		return "Aqui não tem energia, mas o outro lado tem: dá pra ir" if alguem else "Sem energia nenhuma: leve um fio até este portal ou até o de lá"
	return r.texto()

func _na_chave(ligada: bool) -> void:
	Sons.tocar("alavanca")
	_disse = Jogo.portais.chave(jogador, _portal, ligada)
	for k in 2:
		Jogo.fabrica.passo(0.0)  # a conta nova já nesta olhada
	_atualizar()

func _ir(pra: Estrutura) -> void:
	_disse = Jogo.portais.motivo(_portal, pra)
	if _disse != "":
		_atualizar()
		return
	fechar()
	var problema: String = Jogo.portais.atravessar(jogador, _portal, pra)
	if problema != "":
		Eventos.aviso.emit(problema)

# O mundo fica parado, mas a fábrica anda, como nas telas das máquinas.
func _process(dt: float) -> void:
	if not visible:
		return
	if get_tree().paused:
		Jogo.fabrica.passo(minf(dt, 0.1))
	if not is_instance_valid(_portal) or _portal.is_queued_for_deletion():
		fechar()
	elif de_lista.visible:
		_atualizar()

# O direcional do controle: de portal em portal, com o cursor junto. Aí o A atravessa.
func _andar(pra: Vector2i) -> void:
	if not de_lista.visible or pra.y == 0 or marcada + pra.y < 0 or marcada + pra.y >= linhas.size():
		return
	linhas[marcada].marcar(false)
	marcada += pra.y
	por_cursor()

func por_cursor() -> void:
	linhas[marcada].marcar(true)
	rola.ensure_control_visible(linhas[marcada])
	await get_tree().process_frame
	if visible and marcada < linhas.size():
		Controle.por_cursor(get_viewport(), linhas[marcada].get_global_rect().get_center())

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()
	elif de_nome.campo.has_focus():  # escrevendo, a letra é letra
		return
	elif event.is_action_pressed("inventario"):
		fechar()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		# espera a tecla deixar de ser "recém apertada", senão o jogador abre de novo no mesmo instante
		await get_tree().physics_frame
		await get_tree().physics_frame
		if visible:
			fechar()
