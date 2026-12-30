extends VBoxContainer
class_name Jornada
# Aba da mochila com as quests: uma aba por caminho em cima, o mapa dela embaixo, e a ficha da quest escolhida do lado, sempre aberta. A tecla da jornada abre direto aqui.

const AMARELO := Color("#ffd166")
const VERDE := Color("#7bd88f")
const ABA := 2
const TAMANHO := Vector2(1160, 680)  # da mochila, no PC, com esta aba aberta

var abas := AbasDaJornada.new()
var arvore := Arvore.new()
var ficha := FichaDoNo.new()
var _mochila: Mochila
var _pagina := PanelContainer.new()
var todos := Button.new()   # pegar todos os prêmios, na ponta das abas: só com mais de um esperando

func montar(dona: Mochila) -> void:
	_mochila = dona
	name = "Jornada"
	add_theme_constant_override("separation", 0)
	abas.escolheu.connect(mudar_aba)
	abas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 8)
	alto.add_child(abas)
	alto.add_child(_montar_todos())
	add_child(alto)
	_pagina.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_pagina)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 0)
	_pagina.add_child(lados)
	arvore.tocou.connect(_mostrar)
	arvore.quer_aba.connect(mudar_aba)
	lados.add_child(arvore)
	ficha.quer.connect(ir_pra, CONNECT_DEFERRED)  # ela se refaz inteira: não no meio do clique
	lados.add_child(ficha)
	visibility_changed.connect(_ao_aparecer)
	Eventos.jornada_mudou.connect(func() -> void:  # não no meio do clique: a ficha se refaz inteira
		if is_visible_in_tree():
			atualizar.call_deferred())

func _montar_todos() -> Button:
	todos.focus_mode = Control.FOCUS_NONE
	todos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	todos.custom_minimum_size.y = 56.0 if Toque.usando else 40.0
	todos.add_theme_font_size_override("font_size", Tamanhos.letra(12))
	todos.pressed.connect(func() -> void: ficha.pedir(""))
	return todos

func _contar_premios() -> void:
	var quantos := 0
	for id: String in Jogo.progressao.esperam():
		quantos += int(Jogo.progressao.premios_de(Jogo.jogador)[id])
	todos.text = "Pegar\ntodos (%d)" % quantos
	todos.visible = quantos > 1
	if quantos == 0:
		ficha.dizer("")

# As teclas da barra vão direto numa aba, e as que sobram ficam com o número seguinte (7, 8); no controle, os botões de trocar de item passam pra do lado.
func _input(event: InputEvent) -> void:
	if is_visible_in_tree():
		var pra := int(event.is_action_pressed("item_depois")) - int(event.is_action_pressed("item_antes"))
		var qual := range(Inventario.BARRA).find_custom(func(i: int) -> bool: return event is InputEventKey and Teclas.apertou(self, event, "barra_%d" % (i + 1)))
		if qual < 0 and event is InputEventKey and event.pressed and not event.echo:
			qual = range(Inventario.BARRA, Caminhos.abas().size()).find_custom(func(i: int) -> bool: return event.physical_keycode == AbasDaJornada.tecla(i)) + Inventario.BARRA
			qual = qual if qual >= Inventario.BARRA else -1
		if pra != 0 or qual >= 0 and qual < Caminhos.abas().size():
			mudar_aba(abas.do_lado(pra) if pra != 0 else Caminhos.abas()[qual])
			get_viewport().set_input_as_handled()
			return
	if not Teclas.apertou(self, event, "jornada"):  # esta se escuta mesmo escondida
		return
	if _mochila.visible and _mochila.abas.current_tab == ABA:
		_mochila.fechar()
	elif _mochila.visible or not Jogo.pausado:
		_mochila.abrir()
		_mochila.abas.current_tab = ABA
		Jogo.progressao.marcar("dica:jornada")
	else:
		return
	get_viewport().set_input_as_handled()

# Abriu a Jornada, por qualquer caminho: cai na aba da quest de agora, com ela escolhida.
func _ao_aparecer() -> void:
	if is_visible_in_tree() and Jogo.progressao != null:
		ficha.dizer("")
		ir_pra(Jogo.progressao.atual()["id"])

func atualizar() -> void:
	_mostrar(ficha.id)

# Leva até a quest, na aba que for.
func ir_pra(id: String) -> void:
	_mostrar(id)
	arvore.ir_pra(id)

# Na aba, a de agora; senão a próxima que dá pra fazer; senão a primeira que ainda não abriu; e na que acabou, a última.
func mudar_aba(ramo: String) -> void:
	if ramo == abas.atual:
		return
	var escolha := Jogo.progressao.atual()
	var nos := Caminhos.do_ramo(ramo)
	for quero: Caminhos.Estado in [Caminhos.Estado.ABERTO, Caminhos.Estado.FECHADO]:
		for n: Dictionary in nos:
			if escolha["ramo"] != ramo and Caminhos.estado(n, Jogo.concluidos) == quero:
				escolha = n
	ir_pra(escolha["id"] if escolha["ramo"] == ramo else nos[-1]["id"])

func _mostrar(id: String) -> void:
	if Caminhos.no(id).is_empty():
		return
	var ramo: String = Caminhos.no(id)["ramo"]
	if is_visible_in_tree():
		abas.novas.erase(ramo)  # olhou
	abas.mostrar(ramo)
	if ramo != arvore.ramo or ficha.id == "":
		arvore.abrir(ramo)
	var borda := Estilo.caixa(AbasDaJornada.pagina(ramo), Color(AbasDaJornada.cor_de(ramo), 0.75), 2, 0)
	borda.corner_radius_bottom_left = 10
	borda.corner_radius_bottom_right = 10
	_pagina.add_theme_stylebox_override("panel", borda)
	arvore.escolhido = id
	ficha.abrir(id)
	_contar_premios()

static func texto(oque: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = oque
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

# Quadradinho e texto; cheio e apagado quando já foi feito.
static func passo(oque: String, feito: bool, letra := 15) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marca := Panel.new()
	marca.custom_minimum_size = Vector2(13, 13)
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = VERDE if feito else Color(1, 1, 1, 0.06)
	estilo.border_color = VERDE if feito else Color(1, 1, 1, 0.55)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	marca.add_theme_stylebox_override("panel", estilo)
	linha.add_child(marca)
	linha.add_child(texto(oque, letra, Color(1, 1, 1, 0.5) if feito else Color.WHITE))
	return linha

const NA_MESA := {"": "", "furn": " na fornalha", "workshop": " na oficina", "mason": " na mesa de pedreiro", "fire": " na fogueira"}

# Do passo de agora: quanto já se tem de cada material, "3/6", e onde se faz. null = não se faz com material.
static func materiais(n: Dictionary, lado: int, letra: int) -> Control:
	var r := Jogo.progressao.receita_de_agora(n)
	if r.is_empty():
		return null
	var linha := HFlowContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("h_separation", 12)
	var leva := Progressao.leva(r)
	for id: String in leva:
		var precisa := int(leva[id])
		var tem := mini(Jogo.inventario.contar(StringName(id)), precisa)
		linha.add_child(_item(id, "%d/%d" % [tem, precisa], lado, letra, VERDE if tem >= precisa else Color.WHITE))
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 2)
	var ordem: String = Jogo.progressao.ordem_de_agora(n) + NA_MESA[r["estacao"]]
	if ordem != n["passos"][Jogo.progressao.passo_de_agora(n)]:
		coluna.add_child(texto(ordem + ":", letra - 1, Color(Estilo.CREME, 0.8)))
	coluna.add_child(linha)
	return coluna

static func premio(recompensa: Dictionary, lado: int, letra: int) -> Control:
	var linha := HFlowContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("h_separation", 12)
	for id: String in recompensa:
		linha.add_child(_item(id, "%d × %s" % [recompensa[id], Dados.nome(StringName(id)).to_lower()], lado, letra, Color.WHITE))
	return linha

static func _item(id: String, texto_dele: String, lado: int, letra: int, cor: Color) -> Control:
	var par := HBoxContainer.new()
	par.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_child(FichaDoNo._figura(id, lado))
	var l := texto(texto_dele, letra, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	par.add_child(l)
	return par

# "Derrubar goblins, 2 de 3"
static func com_conta(n: Dictionary, i: int) -> String:
	var q := Jogo.progressao.quanto(n["id"], i)
	return n["passos"][i] + ("" if q.y == 1 else ", %d de %d" % [q.x, q.y])

static func caixa(destaque: bool) -> StyleBoxFlat:
	return Estilo.placa(destaque)
