extends CanvasLayer
class_name Mochila
# Tab: inventário e todas as receitas. E numa estação: só as receitas dela.

signal quer_mapa  # o botão, pra quem não tem a tecla nem o minimapa

const AJUDA := "Clique pega e larga · Direito divide · Shift+clique troca de lado · {barra} põe na barra"
const AJUDA_TOQUE := "Toque num item e depois no lugar novo · Segure pra dividir · Dois toques: veste"
const TAMANHO := Vector2(960, 600)  # no PC
const ABAS := [["mochila", "Mochila"], ["oficina", "Oficina"], ["jornada", "Jornada"], ["diario", "Diário"]]  # desenho e nome, na ordem

var jogador: Jogador
var slots: Array[Slot] = []
var oficina := Oficina.new()
var cartoes := oficina.cartoes
var busca := oficina.busca
var rolagem := oficina.rolagem
var abas := TabContainer.new()
var paginas := VBoxContainer.new()  # na aba do diário, embaixo, as páginas achadas
var caderno := CadernoDeBichos.new()  # e em cima os bichos
var pescaria := CadernoDePesca.new()  # e os peixes
var parede := CadernoDeTrofeus.new()  # e o que se pendura
var cozinha := CadernoDePratos.new()  # e os pratos
var _jornada := Jornada.new()
var guardar := Button.new()  # nos baús de perto
var _titulo: Label  # só no PC
var _dica := Label.new()
var _retrato := Retrato.new()
var _medidores: Array[Medidor] = [
	Medidor.new(Dados.icone(&"ui_vida"), Color("#ee4b5e"), Vector2(184, 16)),
	Medidor.new(Dados.icone(&"assada"), Color("#f5a03a"), Vector2(184, 16)),
	Medidor.new(Dados.icone(&"ui_folego"), Color("#5fcf74"), Vector2(184, 16)),
]
var _trilho: Array[BotaoDedo] = []  # as abas do celular
var _ultima := 0  # a aba em que ele fechou, sem contar a que a mesa abriu
var _da_mesa := false
var _grade: GradeItens
var ficha: FichaDoItem
var escolha: EscolhaNoDedo  # só no dedo

func montar(dono: Jogador) -> void:
	jogador = dono
	_medidores[1].marcar(Status.FOME_CHEIA / _medidores[1].max_value)
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.gui_input.connect(_fora_do_painel)
	add_child(fundo)
	var painel := Tamanhos.placa(self, true)
	abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ficha = FichaDoItem.new(dono)
	abas.add_child(_aba_inventario())
	oficina.montar(dono)
	abas.add_child(oficina)
	_jornada.montar(self)
	abas.add_child(_jornada)
	abas.add_child(_aba_diario())
	abas.get_tab_bar().focus_mode = Control.FOCUS_NONE
	if Toque.usando:
		_deitar(painel)
	else:
		painel.custom_minimum_size = TAMANHO
		abas.tab_changed.connect(func(i: int) -> void: painel.custom_minimum_size = Jornada.TAMANHO if i == Jornada.ABA else TAMANHO)  # a árvore precisa de lugar
		var coluna := VBoxContainer.new()
		painel.add_child(coluna)
		coluna.add_child(_topo())
		coluna.add_child(abas)
	abas.tab_changed.connect(func(_i: int) -> void: _guardar_o_preso())
	add_child(ficha)
	add_child(ItemNoMouse.new(dono))
	if Toque.usando:
		escolha = EscolhaNoDedo.new(func(de: Slot, pra: Slot, n: int) -> String: return jogador.interacao.levar(null, de.lugar, pra.lugar, de.item, n))
		escolha.disse.connect(func(texto: String) -> void: _dica.text = texto)
		ficha.seguir(escolha, _retrato)
		add_child(escolha)
	Eventos.estacao_aberta.connect(abrir)
	Eventos.inventario_mudou.connect(_atualizar)
	Eventos.objetivo_concluido.connect(func(_id: String) -> void: _ao_concluir.call_deferred())
	Eventos.receitas_novas.connect(func(_ids: Array) -> void:
		if visible:
			oficina.somar())

func _topo() -> Control:
	var topo := HBoxContainer.new()
	_titulo = Label.new()
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.add_theme_font_size_override("font_size", 26)
	_titulo.add_theme_color_override("font_color", Estilo.OURO)
	topo.add_child(_titulo)
	topo.add_child(_botao("Mapa", _ver_mapa))
	topo.add_child(_botao("Fechar", fechar))
	return topo

# No celular a altura é pouca e a largura sobra: as abas vão pro lado, perto do dedão.
func _deitar(painel: Control) -> void:
	abas.tabs_visible = false
	abas.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var trilho := VBoxContainer.new()
	trilho.add_theme_constant_override("separation", 6)
	var grupo := ButtonGroup.new()
	for i in ABAS.size():
		var b := BotaoDedo.new(ABAS[i][0], ABAS[i][1])
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = i == 0
		b.pressed.connect(func() -> void: abas.current_tab = i)
		_trilho.append(b)
		trilho.add_child(b)
	abas.tab_changed.connect(func(i: int) -> void: _trilho[i].button_pressed = true)
	var vao := Control.new()
	vao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	trilho.add_child(vao)
	for par: Array in [["mapa", "Mapa", _ver_mapa], ["fechar", "Fechar", fechar]]:
		var b := BotaoDedo.new(par[0], par[1])
		b.pressed.connect(par[2])
		trilho.add_child(b)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 14)
	lados.add_child(trilho)
	lados.add_child(abas)
	painel.add_child(lados)

func _ver_mapa() -> void:
	fechar()
	quer_mapa.emit()

func _aba_inventario() -> Control:
	var aba := VBoxContainer.new()
	aba.name = "Inventário"
	aba.add_theme_constant_override("separation", 12)
	var lados := HBoxContainer.new()
	lados.alignment = BoxContainer.ALIGNMENT_CENTER
	lados.add_theme_constant_override("separation", 24 if Toque.usando else 28)
	aba.add_child(lados)
	_grade = GradeItens.new(jogador, Tamanhos.slot_da_mochila(72))
	var corpo := _coluna_do_corpo()
	lados.add_child(corpo[0])
	lados.add_child(_coluna_do_boneco())
	if corpo[1] != null:
		lados.add_child(corpo[1])
	_grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grade.rapido.connect(func(i: int) -> void: jogador.inventario.trocar_de_fileira(i))
	slots = _grade.slots
	guardar.pressed.connect(_guardar_nos_baus)
	guardar.focus_mode = Control.FOCUS_NONE
	guardar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guardar.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	guardar.custom_minimum_size.y = 72
	_grade.canto.add_child(Tamanhos.botao(guardar))
	lados.add_child(_grade)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size.y = 46
	_dica.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	aba.add_child(_dica)
	return aba

# Os lugares do corpo, criados na ordem do inventário. No PC, o que se veste de um lado do boneco e os acessórios do outro; no celular, que é baixo, tudo em duas colunas do mesmo lado.
func _coluna_do_corpo() -> Array[Control]:
	var lugares := {}
	for nome: String in ["Casaco", "2ª mão", "Cintura", "Armadura"]:
		lugares[nome] = _grade.novo_slot(Tamanhos.slot_da_mochila(72))
	var acessorios: Array[Slot] = []
	for i in Inventario.ACESSORIOS:
		acessorios.append(_grade.novo_slot(Tamanhos.slot_da_mochila(72)))
	var coluna := GridContainer.new()
	coluna.columns = 2 if Toque.usando else 1
	coluna.add_theme_constant_override("h_separation", 8)
	if Toque.usando:
		lugares["Jogar fora"] = _chao()
		for casa: Control in [_casa("Armadura", lugares["Armadura"]), _casa("Acessório", acessorios[0]), _casa("Casaco", lugares["Casaco"]), _casa("Acessório", acessorios[1]),
				_casa("2ª mão", lugares["2ª mão"]), _casa("Acessório", acessorios[2]), _casa("Cintura", lugares["Cintura"]), _casa("Jogar fora", lugares["Jogar fora"])]:
			coluna.add_child(casa)
		return [coluna, null]
	for nome: String in ["Armadura", "Casaco", "2ª mão", "Cintura"]:
		coluna.add_child(_casa(nome, lugares[nome]))
	var outra := VBoxContainer.new()
	for s in acessorios:
		outra.add_child(_casa("Acessório", s))
	return [coluna, outra]

func _casa(nome: String, slot: Slot) -> Control:
	var casa := VBoxContainer.new()
	var rotulo := Estilo.rotulo(nome)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	casa.add_child(rotulo)
	casa.add_child(slot)
	return casa

# Com a tela cheia quase não há lugar fora dela: aqui se larga no chão, tocando ou arrastando.
func _chao() -> Slot:
	var s := Slot.new(Tamanhos.slot_da_mochila(72), true)
	s.lugar = {"chao": true}
	s.clicado.connect(func(direito: bool, _com_shift: bool) -> void: jogador.interacao.largar_do_mouse(not direito))
	s.draw.connect(func() -> void: BotaoDedo.tracar(s, "largar", Rect2(s.size * 0.25, s.size * 0.5), Estilo.FRACO))
	return s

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

func _aba_diario() -> Control:
	var aba := ScrollContainer.new()
	aba.name = "Diário"
	aba.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paginas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paginas.add_theme_constant_override("separation", 8)
	var folha := VBoxContainer.new()
	folha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folha.add_theme_constant_override("separation", 14)
	folha.add_child(Estilo.titulo("Bichos", Tamanhos.letra(20)))
	folha.add_child(caderno)
	folha.add_child(Estilo.titulo("Peixes", Tamanhos.letra(20)))
	folha.add_child(pescaria)
	folha.add_child(Estilo.titulo("Pratos", Tamanhos.letra(20)))
	folha.add_child(cozinha)
	folha.add_child(Estilo.titulo("Troféus", Tamanhos.letra(20)))
	folha.add_child(parede)
	folha.add_child(Estilo.titulo("Páginas", Tamanhos.letra(20)))
	folha.add_child(paginas)
	aba.add_child(folha)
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
		Tamanhos.botao(b)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		paginas.add_child(b)
	var resto := "Você achou todas as páginas." if faltam == 0 else ("Falta uma página." if faltam == 1 else "Faltam %d páginas. Procure nas ruínas da ilha." % faltam)
	paginas.add_child(Estilo.rotulo(resto))

func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(acao)
	return b

# _input roda antes da interface: Tab fecha mesmo com a busca em foco.
func _input(event: InputEvent) -> void:
	if Teclas.apertou(self, event, "inventario") and (visible or not Jogo.pausado):
		if visible:
			fechar()
		else:
			abrir()
		get_viewport().set_input_as_handled()
	elif visible and abas.current_tab == 0 and Tamanhos.pediu_arrumar(self, event):
		_guardar_nos_baus()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()

# O que os baús de perto já têm volta pra eles; a frase diz quanto foi.
func _guardar_nos_baus() -> void:
	var foi := jogador.interacao.guardar_perto()
	_atualizar()
	_dica.text = foi

func abrir(estacao: StringName = &"") -> void:
	if _titulo != null:
		_titulo.text = "Mochila" if estacao == &"" else _de_titulo(Craft.ESTACOES[String(estacao)].trim_prefix("uma "))
	_da_mesa = estacao != &""
	abas.current_tab = 1 if _da_mesa else (_ultima if Toque.usando else 0)
	visible = true
	get_tree().set_group("so_jogando", "visible", false)
	Jogo.pausar(true)
	_listar_paginas()
	caderno.atualizar()
	pescaria.atualizar()
	cozinha.atualizar()
	parede.atualizar()
	oficina.abrir(estacao)
	_atualizar()

func _de_titulo(texto: String) -> String:
	return texto.left(1).to_upper() + texto.substr(1)

func fechar() -> void:
	_guardar_o_preso()
	if visible and not _da_mesa:
		_ultima = abas.current_tab
	visible = false
	busca.release_focus()
	get_tree().set_group("so_jogando", "visible", true)
	Jogo.pausar(false)

func _guardar_o_preso() -> void:
	if escolha != null:
		escolha.limpar()
	var sobra := jogador.inventario.devolver_preso()
	if not sobra.is_empty():
		Jogo.drops.soltar(sobra["id"], sobra["n"], jogador.corpo.position + Vector3.UP, Interacao.ATRASO_LARGADO)

# Clicar fora joga no chão: esquerdo tudo, direito um.
func _fora_do_painel(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if not Toque.usando and clique != null and clique.pressed and clique.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		jogador.interacao.largar_do_mouse(clique.button_index == MOUSE_BUTTON_LEFT)

func _ao_concluir() -> void:
	if visible:
		_jornada.atualizar()

func _atualizar() -> void:
	if not visible:
		return
	_grade.atualizar()
	guardar.text = "Guardar nos baús" + Tamanhos.tecla_de_arrumar()
	_dica.text = AJUDA_TOQUE if Toque.usando else Teclas.dizer(AJUDA)
	_retrato.vestir(jogador.mao(), jogador.segunda(), jogador.vestido(), jogador.inventario.veste(), jogador.lampiao.aceso)
	_retrato.dizer(jogador.inventario.defesa())
	_medidores[2].max_value = jogador.estamina_max
	for par: Array in [[0, jogador.status.vida], [1, jogador.status.fome], [2, jogador.estamina]]:
		_medidores[par[0]].value = par[1]
	oficina.atualizar()

# O que ainda não dá pra construir não gasta material.
static func _tem_uso(r: Dictionary) -> bool:
	var saida := StringName(r["saida"])
	return not Dados.item(saida).has("place") or Acoes.SOLTOS.has(saida) or Construcao.conhece(saida)

static func categoria(r: Dictionary) -> String:
	var saida: String = r["saida"]
	var item := Dados.item(StringName(saida))
	if saida.begins_with("semente_") or saida == "enxada":
		return "Agricultura"
	if item.has("tool") or item.has("light") or item.has("acessorio"):
		return "Ferramentas"
	if item.has("place"):
		return "Construções"
	return "Comida" if item.has("food") else "Materiais"
