extends CanvasLayer
class_name Mochila
# Tab: inventário e todas as receitas. E numa estação: só as receitas dela.

const CATEGORIAS := ["Todos", "Ferramentas", "Agricultura", "Construções", "Comida", "Materiais"]

var jogador: Jogador
var slots: Array[Slot] = []
var cartoes: Array[CartaoReceita] = []
var busca := LineEdit.new()
var rolagem := ScrollContainer.new()
var abas := TabContainer.new()
var _jornada := Jornada.new()
var _titulo := Label.new()
var _dica := Label.new()
var _lista := VBoxContainer.new()
var _estacao: StringName = &""
var _categoria := "Todos"
var _pego := -1  # slot clicado, esperando o destino

func montar(dono: Jogador) -> void:
	jogador = dono
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(720, 560)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	painel.add_child(coluna)
	var topo := HBoxContainer.new()
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.add_theme_font_size_override("font_size", 22)
	topo.add_child(_titulo)
	topo.add_child(_botao("Fechar", fechar))
	coluna.add_child(topo)
	abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abas.add_child(_aba_inventario())
	abas.add_child(_aba_oficina())
	_jornada.montar(self)
	abas.add_child(_jornada)
	abas.get_tab_bar().focus_mode = Control.FOCUS_NONE
	coluna.add_child(abas)
	Eventos.estacao_aberta.connect(abrir)
	Eventos.inventario_mudou.connect(_atualizar)
	Eventos.objetivo_concluido.connect(func(_id: String) -> void: _ao_liberar.call_deferred())

func _aba_inventario() -> Control:
	var aba := VBoxContainer.new()
	aba.name = "Inventário"
	var grade := GridContainer.new()
	grade.columns = Inventario.BARRA
	grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in Inventario.TAMANHO:
		var s := Slot.new(84)
		s.pressed.connect(_clicar_slot.bind(i))
		slots.append(s)
		grade.add_child(s)
	aba.add_child(grade)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aba.add_child(_dica)
	return aba

func _aba_oficina() -> Control:
	var aba := VBoxContainer.new()
	aba.name = "Oficina"
	busca.placeholder_text = "Buscar item ou material..."
	busca.text_changed.connect(func(_t: String) -> void: _refazer_lista())
	aba.add_child(busca)
	var filtros := HFlowContainer.new()
	for c: String in CATEGORIAS:
		filtros.add_child(_botao(c, func() -> void:
			_categoria = c
			_refazer_lista()))
	aba.add_child(filtros)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_lista)
	aba.add_child(rolagem)
	return aba

func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(acao)
	return b

# _input roda antes da interface: Tab fecha mesmo com a busca em foco, e as outras teclas são só texto.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario") and (visible or not Jogo.pausado):
		if visible:
			fechar()
		else:
			abrir()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()

func abrir(estacao: StringName = &"") -> void:
	_estacao = estacao
	_pego = -1
	_categoria = "Todos"
	busca.text = ""
	_titulo.text = "Mochila" if estacao == &"" else Craft.ESTACOES[String(estacao)].trim_prefix("uma ").capitalize()
	abas.current_tab = 0 if estacao == &"" else 1
	visible = true
	Jogo.pausar(true)
	_jornada.atualizar()
	_refazer_lista()
	_atualizar()

func fechar() -> void:
	visible = false
	busca.release_focus()
	Jogo.pausar(false)

func _clicar_slot(i: int) -> void:
	if _pego < 0:
		_pego = i if jogador.inventario.slots[i] != null else -1
		_atualizar()
		return
	var de := _pego
	_pego = -1
	jogador.inventario.mover(de, i)
	_atualizar()

# Concluiu fabricando: a receita nova aparece sem precisar fechar a mochila.
func _ao_liberar() -> void:
	if visible:
		_jornada.atualizar()
		_refazer_lista()

# Só mexe nos textos, sem recriar nada: a rolagem fica onde estava depois de fabricar.
func _atualizar() -> void:
	if not visible:
		return
	for i in slots.size():
		slots[i].mostrar(jogador.inventario.slots[i], i == _pego)
	_dica.text = "A primeira fileira é a sua barra rápida. Clique num item e depois no destino."
	if _pego >= 0 and jogador.inventario.slots[_pego] != null:
		_dica.text = Dados.nome(jogador.inventario.slots[_pego]["id"]) + ": clique no destino."
	var estacoes: Array = Jogo.construcao.estacoes_perto(jogador.corpo.position)
	for c in cartoes:
		c.atualizar(jogador.inventario, estacoes)

func _refazer_lista() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	cartoes.clear()
	var liberadas := Craft.visiveis(Jogo.concluidos, _estacao)
	for r: Dictionary in Dados.receitas():
		if liberadas.has(r["id"]) and _tem_uso(r) and _bate_com_filtro(r):
			var c := CartaoReceita.new(r)
			c.pedido.connect(_fabricar)
			cartoes.append(c)
			_lista.add_child(c)
	if cartoes.is_empty():
		var vazio := Label.new()
		vazio.text = "Nenhuma receita aqui."
		_lista.add_child(vazio)
	_atualizar()

func _fabricar(receita: Dictionary) -> void:
	var estacoes: Array = Jogo.construcao.estacoes_perto(jogador.corpo.position)
	if not Craft.fabricar(receita, jogador.inventario, estacoes):
		Eventos.aviso.emit("Não coube na mochila")

# Máquina do M7 ainda não faz nada: não deixa gastar material nela.
static func _tem_uso(r: Dictionary) -> bool:
	var saida := StringName(r["saida"])
	return r["estacao"] != "saw" and (not Dados.item(saida).has("place") or saida == &"terra" or Construcao.conhece(saida))

func _bate_com_filtro(r: Dictionary) -> bool:
	if _categoria != "Todos" and categoria(r) != _categoria:
		return false
	var texto := Dados.nome(StringName(r["saida"])) + " " + String(r["desc"])
	for id: String in r["custo"]:
		texto += " " + Dados.nome(StringName(id))
	return busca.text == "" or texto.to_lower().contains(busca.text.to_lower())

static func categoria(r: Dictionary) -> String:
	var saida: String = r["saida"]
	var item := Dados.item(StringName(saida))
	if saida.begins_with("semente_") or saida == "enxada":
		return "Agricultura"
	if item.has("tool") or item.has("light"):
		return "Ferramentas"
	if item.has("place"):
		return "Construções"
	return "Comida" if item.has("food") else "Materiais"
