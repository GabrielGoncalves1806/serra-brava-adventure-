extends CanvasLayer
class_name Mochila
# Tab: inventário e todas as receitas. E numa estação: só as receitas dela.

signal quer_mapa  # o botão, pra quem não tem a tecla nem o minimapa

const AJUDA := "Clique pega e larga · Direito divide · Shift+clique troca de lado · 1 a 6 põe na barra"
const AJUDA_TOQUE := "Toque pega e larga · Arrastar também vale · Toque fora joga no chão"
const CATEGORIAS := ["Todos", "Ferramentas", "Agricultura", "Construções", "Comida", "Materiais"]

var jogador: Jogador
var slots: Array[Slot] = []
var cartoes: Array[CartaoReceita] = []
var busca := LineEdit.new()
var rolagem := ScrollContainer.new()
var abas := TabContainer.new()
var paginas := VBoxContainer.new()  # a aba do diário
var _jornada := Jornada.new()
var _titulo := Label.new()
var _dica := Label.new()
var _retrato := Retrato.new()
var _medidores: Array[Medidor] = [
	Medidor.new(Dados.icone(&"ui_vida"), Color("#ee4b5e"), Vector2(184, 16)),
	Medidor.new(Dados.icone(&"assada"), Color("#f5a03a"), Vector2(184, 16)),
	Medidor.new(Dados.icone(&"ui_folego"), Color("#5fcf74"), Vector2(184, 16)),
]
var _lista := VBoxContainer.new()
var _vazio: Label
var _estacao: StringName = &""
var _categoria := "Todos"
var _filtros: Dictionary = {}  # categoria -> Button
var _grade: GradeItens

func montar(dono: Jogador) -> void:
	jogador = dono
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.gui_input.connect(_fora_do_painel)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(800, 600)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	painel.add_child(coluna)
	var topo := HBoxContainer.new()
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.add_theme_font_size_override("font_size", 26)
	_titulo.add_theme_color_override("font_color", Estilo.OURO)
	topo.add_child(_titulo)
	topo.add_child(_botao("Mapa", func() -> void:
		fechar()
		quer_mapa.emit()))
	topo.add_child(_botao("Fechar", fechar))
	coluna.add_child(topo)
	abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abas.add_child(_aba_inventario())
	abas.add_child(_aba_oficina())
	_jornada.montar(self)
	abas.add_child(_jornada)
	abas.add_child(_aba_diario())
	abas.get_tab_bar().focus_mode = Control.FOCUS_NONE
	coluna.add_child(abas)
	abas.tab_changed.connect(func(_i: int) -> void: _guardar_o_preso())
	add_child(ItemNoMouse.new(dono))
	Eventos.estacao_aberta.connect(abrir)
	Eventos.inventario_mudou.connect(_atualizar)
	Eventos.objetivo_concluido.connect(func(_id: String) -> void: _ao_liberar.call_deferred())

func _aba_inventario() -> Control:
	var aba := VBoxContainer.new()
	aba.name = "Inventário"
	aba.add_theme_constant_override("separation", 12)
	var lados := HBoxContainer.new()
	lados.alignment = BoxContainer.ALIGNMENT_CENTER
	lados.add_theme_constant_override("separation", 34)
	aba.add_child(lados)
	_grade = GradeItens.new(jogador, 72)
	lados.add_child(_coluna_do_corpo())
	lados.add_child(_coluna_do_boneco())
	_grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grade.rapido.connect(func(i: int) -> void: jogador.inventario.trocar_de_fileira(i))
	_grade.apontou.connect(_descrever)
	slots = _grade.slots
	lados.add_child(_grade)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size.y = 46
	aba.add_child(_dica)
	return aba

# O casaco e a segunda mão, na ordem do inventário.
func _coluna_do_corpo() -> Control:
	var coluna := VBoxContainer.new()
	for nome: String in ["Casaco", "2ª mão"]:
		var rotulo := Estilo.rotulo(nome)
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		coluna.add_child(rotulo)
		coluna.add_child(_grade.novo_slot(72))
	return coluna

func _coluna_do_boneco() -> Control:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	coluna.add_child(_retrato)
	for m: Medidor in _medidores:
		var folga := MarginContainer.new()  # o ícone fica pra fora da barra
		folga.add_theme_constant_override("margin_left", 36)
		folga.add_child(m)
		coluna.add_child(folga)
	return coluna

# O que é o item: a descrição da receita dele, ou pra que serve.
func _descrever(id: StringName) -> void:
	if id == &"":
		_dica.text = AJUDA_TOQUE if Toque.usando else AJUDA
		return
	var item := Dados.item(id)
	var serve := "Comida: clique esquerdo com ela na mão" if item.has("food") else ("Plante num canteiro" if item.has("seed") else "")
	for r: Dictionary in Dados.receitas():
		if r["saida"] == String(id) and r["desc"] != "" and serve == "":
			serve = r["desc"]
	_dica.text = Dados.nome(id) + ("" if serve == "" else ". " + serve)

func _aba_diario() -> Control:
	var aba := ScrollContainer.new()
	aba.name = "Diário"
	aba.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paginas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paginas.add_theme_constant_override("separation", 8)
	aba.add_child(paginas)
	return aba

# Um botão pra cada página achada; as outras só contam quantas faltam.
func _listar_paginas() -> void:
	for c in paginas.get_children():
		paginas.remove_child(c)
		c.queue_free()
	var todas := Dados.diario()
	var faltam := 0
	for i in todas.size():
		if not Jogo.progressao.feito("pagina:%d" % (i + 1)):
			faltam += 1
			continue
		var b := _botao("%s\nAchada %s" % [todas[i]["titulo"], todas[i]["onde"]], func() -> void: Eventos.pagina_lida.emit(i + 1))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 64
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		paginas.add_child(b)
	var resto := "Você achou todas as páginas." if faltam == 0 else ("Falta uma página." if faltam == 1 else "Faltam %d páginas. Procure nas ruínas da ilha." % faltam)
	paginas.add_child(Estilo.rotulo(resto))

func _aba_oficina() -> Control:
	var aba := VBoxContainer.new()
	aba.name = "Oficina"
	busca.placeholder_text = "Buscar item ou material..."
	busca.text_changed.connect(func(_t: String) -> void: _refazer_lista())
	aba.add_child(busca)
	var filtros := HFlowContainer.new()
	var grupo := ButtonGroup.new()
	for c: String in CATEGORIAS:
		var b := _botao(c, func() -> void:
			_categoria = c
			_refazer_lista())
		b.toggle_mode = true
		b.button_group = grupo
		_filtros[c] = b
		filtros.add_child(b)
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
	_categoria = "Todos"
	_filtros[_categoria].button_pressed = true
	busca.text = ""
	_titulo.text = "Mochila" if estacao == &"" else _de_titulo(Craft.ESTACOES[String(estacao)].trim_prefix("uma "))
	abas.current_tab = 0 if estacao == &"" else 1
	visible = true
	get_tree().set_group("so_jogando", "visible", false)
	Jogo.pausar(true)
	_jornada.atualizar()
	_listar_paginas()
	_refazer_lista()
	_atualizar()

func _de_titulo(texto: String) -> String:
	return texto.left(1).to_upper() + texto.substr(1)

func fechar() -> void:
	_guardar_o_preso()
	visible = false
	busca.release_focus()
	get_tree().set_group("so_jogando", "visible", true)
	Jogo.pausar(false)

func _guardar_o_preso() -> void:
	var sobra := jogador.inventario.devolver_preso()
	if not sobra.is_empty():
		Jogo.drops.soltar(sobra["id"], sobra["n"], jogador.corpo.position + Vector3.UP, Interacao.ATRASO_LARGADO)

# Clicar fora joga no chão: esquerdo tudo, direito um.
func _fora_do_painel(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		jogador.interacao.largar_do_mouse(clique.button_index == MOUSE_BUTTON_LEFT)

# Concluiu fabricando: a receita nova aparece sem precisar fechar a mochila.
func _ao_liberar() -> void:
	if visible:
		_jornada.atualizar()
		_refazer_lista()

# Só mexe nos textos, sem recriar nada: a rolagem fica onde estava depois de fabricar.
func _atualizar() -> void:
	if not visible:
		return
	_grade.atualizar()
	_descrever(_grade.sobre)
	_retrato.vestir(jogador.mao(), jogador.segunda(), jogador.vestido())
	_medidores[2].max_value = jogador.estamina_max
	for par: Array in [[0, jogador.status.vida], [1, jogador.status.fome], [2, jogador.estamina]]:
		_medidores[par[0]].value = par[1]
	var estacoes: Array = Jogo.construcao.estacoes_perto(jogador.corpo.position)
	_vazio.visible = true
	for c in cartoes:  # esconde em vez de recriar: a ferramenta que ele já tem sai, e a rolagem não pula
		c.visible = not Craft.superada(c.receita, jogador.inventario)
		_vazio.visible = _vazio.visible and not c.visible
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
	_vazio = Label.new()
	_vazio.text = "Nenhuma receita aqui."
	_lista.add_child(_vazio)
	_atualizar()

func _fabricar(receita: Dictionary) -> void:
	var estacoes: Array = Jogo.construcao.estacoes_perto(jogador.corpo.position)
	if not Craft.fabricar(receita, jogador.inventario, estacoes):
		Eventos.aviso.emit("Não coube na mochila")

# O que ainda não dá pra construir não gasta material.
static func _tem_uso(r: Dictionary) -> bool:
	var saida := StringName(r["saida"])
	return not Dados.item(saida).has("place") or Acoes.SOLTOS.has(saida) or Construcao.conhece(saida)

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
