extends Control
class_name Jornada
# Aba da mochila com a árvore de caminhos. A tecla da jornada abre direto nela.

const AMARELO := Color("#ffd166")
const VERDE := Color("#7bd88f")
const ABA := 2
const TAMANHO := Vector2(1160, 680)  # da mochila, no PC, com esta aba aberta

var arvore := Arvore.new()
var ficha := FichaDoNo.new()
var _mochila: Mochila
var _botoes := HBoxContainer.new()

func montar(dona: Mochila) -> void:
	_mochila = dona
	name = "Jornada"
	arvore.set_anchors_preset(Control.PRESET_FULL_RECT)
	arvore.tocou.connect(_mostrar)
	add_child(arvore)
	_botoes.add_theme_constant_override("separation", 8)
	_botoes.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_botoes.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_botoes.offset_left = 10
	_botoes.offset_bottom = -10
	for par: Array in [["O de agora", _ao_de_agora], ["-", func() -> void: arvore.aproximar(1.0 / TelaMapa.PASSO)], ["+", func() -> void: arvore.aproximar(TelaMapa.PASSO)]]:
		var b := Button.new()
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(44, 40)
		b.pressed.connect(par[1])
		_botoes.add_child(Tamanhos.botao(b))
	add_child(_botoes)
	arvore.rodape = 104.0 if Toque.usando else 58.0
	ficha.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	ficha.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ficha.offset_left = -FichaDoNo.largura()
	ficha.fechou.connect(_mostrar.bind(""))
	add_child(ficha)

# Escuta mesmo escondida.
func _input(event: InputEvent) -> void:
	if not Teclas.apertou(self, event, "jornada"):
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

# A mochila abriu: mostra o nó de agora, no meio.
func abrir() -> void:
	_ao_de_agora()

func atualizar() -> void:
	ficha.abrir(ficha.id)
	arvore.queue_redraw()

func _ao_de_agora() -> void:
	var id: String = Jogo.progressao.atual()["id"]
	_mostrar(id)
	arvore.ir_pra(id)

func _mostrar(id: String) -> void:
	arvore.escolhido = id
	arvore.tapado = FichaDoNo.largura() if id != "" else 0.0
	ficha.abrir(id)
	arvore.queue_redraw()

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
