extends PanelContainer
class_name FichaDoNo
# O que é a quest escolhida: o que fazer, por que vale, como se faz, o que ganha e o que vem depois. E o botão de seguir.
# Cumprida, com o prêmio ainda por pegar, é aqui que se pega.
# Tocar numa quest de que ela depende, ou que vem depois, leva até lá, mesmo em outra aba.

signal quer(id: String)

var id := ""
var seguir := Button.new()
var voltar := Button.new()  # pra quest de agora, quando a ficha mostra outra
var _coluna := VBoxContainer.new()
var _rolagem := ScrollContainer.new()
var _botoes := HBoxContainer.new()
var _pe := HBoxContainer.new()  # o que ganha e o que vem depois: sempre à vista
var pegar := Button.new()
var _premio := PanelContainer.new()  # no lugar do pé, enquanto o prêmio espera
var _tem := VBoxContainer.new()      # o que ele é
var recado := Label.new()            # por que não deu
var _pedi := -1                      # visitando: o pedido de que se espera a resposta

func _init() -> void:
	custom_minimum_size.x = largura()
	var tudo := VBoxContainer.new()
	tudo.add_theme_constant_override("separation", 10)
	add_child(tudo)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tudo.add_child(_rolagem)
	_coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coluna.add_theme_constant_override("separation", 8)
	_rolagem.add_child(_coluna)
	tudo.add_child(_montar_premio())
	_pe.add_theme_constant_override("separation", 18)
	tudo.add_child(_pe)
	tudo.add_child(recado)
	_botoes.add_theme_constant_override("separation", 8)
	seguir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seguir.focus_mode = Control.FOCUS_NONE
	seguir.pressed.connect(_ao_seguir)
	_botoes.add_child(Tamanhos.botao(seguir))
	voltar.text = "Ir pro de agora"
	voltar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	voltar.focus_mode = Control.FOCUS_NONE
	voltar.pressed.connect(func() -> void: quer.emit(Jogo.progressao.atual()["id"]))
	_botoes.add_child(Tamanhos.botao(voltar))
	tudo.add_child(_botoes)

static func largura() -> float:
	return 440.0 if Toque.usando else 372.0

func _montar_premio() -> Control:
	var folha := Estilo.caixa(Color(Embrulho.OURO, 0.13), Embrulho.OURO, 2, 10)
	folha.set_content_margin_all(12)
	_premio.add_theme_stylebox_override("panel", folha)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	_premio.add_child(coluna)
	coluna.add_child(_tem)
	pegar.text = "Pegar o prêmio"
	pegar.focus_mode = Control.FOCUS_NONE
	pegar.custom_minimum_size.y = 64.0 if Toque.usando else 48.0
	pegar.add_theme_font_size_override("font_size", Tamanhos.letra(17))
	for par: Array in [["normal", Embrulho.OURO], ["hover", Embrulho.OURO.lightened(0.15)], ["pressed", Embrulho.OURO.darkened(0.15)]]:
		pegar.add_theme_stylebox_override(par[0], Estilo.caixa(par[1], Embrulho.FITA, 2, 9))
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		pegar.add_theme_color_override(estado, Color("#33200c"))
	pegar.pressed.connect(func() -> void: pedir(id))
	coluna.add_child(pegar)
	recado.add_theme_font_size_override("font_size", Tamanhos.letra(13))
	recado.add_theme_color_override("font_color", Mochila.PERIGO)
	dizer("")
	Junto.pedidos.respondeu.connect(_respondeu)
	return _premio

# Pegar o prêmio desta missão, ou de todas ("").
func pedir(missao: String) -> void:
	dizer(Jogo.jogador.interacao.resgatar(missao))
	_pedi = Junto.pedidos.ultimo if Junto.visitando() else -1

func dizer(por_que: String) -> void:
	recado.text = por_que
	recado.visible = por_que != ""

# Visitando, quem diz se deu é quem hospeda.
func _respondeu(n: int, motivo: String) -> void:
	if n == _pedi:
		dizer(motivo)

func _por_premio(n: Dictionary) -> void:
	var quantos: int = Jogo.progressao.premios_de(Jogo.jogador).get(n["id"], 0)
	_premio.visible = quantos > 0
	_pe.visible = quantos == 0
	for c in _tem.get_children():
		_tem.remove_child(c)
		c.queue_free()
	if quantos == 0:
		return
	var titulo := Jornada.texto("Seu prêmio está esperando" if quantos == 1 else "%d prêmios seus estão esperando" % quantos, Tamanhos.letra(14), Embrulho.OURO)
	titulo.autowrap_mode = TextServer.AUTOWRAP_OFF  # texto que quebra linha só sabe a altura no quadro seguinte, e a tela pularia
	_tem.add_child(titulo)
	var tudo := {}
	for item: String in n["recompensa"]:
		tudo[item] = int(n["recompensa"][item]) * quantos
	_tem.add_child(Jornada.premio(tudo, Tamanhos.lado(34), Tamanhos.letra(15)))

func abrir(qual: String) -> void:
	if qual != id:
		_rolagem.scroll_vertical = 0
		dizer("")
	id = qual
	for c in _coluna.get_children() + _pe.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var n := Caminhos.no(qual)
	var estado := Caminhos.estado(n, Jogo.concluidos)
	var segue := Jogo.progressao.seguindo() == qual
	var agora: bool = Jogo.progressao.atual()["id"] == qual
	seguir.visible = estado == Caminhos.Estado.ABERTO and (segue or not agora)  # sem escolha, o de agora é o que o jogo já sugere
	seguir.text = "Deixar de seguir" if segue else "Seguir este"
	voltar.visible = not agora
	_botoes.visible = seguir.visible or voltar.visible
	_por_premio(n)
	add_theme_stylebox_override("panel", _lado(n["ramo"]))
	if agora:
		_coluna.add_child(Jornada.texto("O de agora", Tamanhos.letra(13), Estilo.OURO))
	if estado == Caminhos.Estado.FECHADO:
		_do_fechado(n)
	else:
		_do_aberto(n, estado == Caminhos.Estado.FEITO)

# Uma folha encostada na página da aba, só com o risco que separa as duas.
func _lado(ramo: String) -> StyleBoxFlat:
	var c := Estilo.caixa(Color(0, 0, 0, 0.22), Color(AbasDaJornada.cor_de(ramo), 0.35), 0, 0)
	c.border_width_left = 2
	c.corner_radius_bottom_right = 9
	c.set_content_margin_all(14)
	return c

func _do_fechado(n: Dictionary) -> void:
	_coluna.add_child(Jornada.texto("Ainda não abriu", Tamanhos.letra(20), Estilo.FRACO))
	_secao("Abre depois de", "")
	for antes: Dictionary in Caminhos.falta(n, Jogo.concluidos):
		_coluna.add_child(_ponte(antes, antes["ramo"] != n["ramo"]))

func _do_aberto(n: Dictionary, feito: bool) -> void:
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	topo.add_child(_figura(n["icone"], Tamanhos.lado(40)))
	topo.add_child(Jornada.texto(n["nome"], Tamanhos.letra(20), Jornada.VERDE if feito else Color.WHITE))
	_coluna.add_child(topo)
	_coluna.add_child(Jornada.texto(n["desc"], Tamanhos.letra(15), Estilo.CREME))
	for i in n["passos"].size():
		_coluna.add_child(Jornada.passo(Jornada.com_conta(n, i), Jogo.progressao.passo_feito(n["id"], i), Tamanhos.letra(15)))
	if not feito:
		var falta := Jornada.materiais(n, Tamanhos.lado(24), Tamanhos.letra(15))
		if falta != null:
			_coluna.add_child(falta)
			_de_onde_vem(Progressao.leva(Jogo.progressao.receita_de_agora(n)))
			var faz := FichaDoItem.tira(StringName(Jogo.progressao.receita_de_agora(n)["saida"]), Jogo.jogador, 14)
			if faz != null:
				_coluna.add_child(faz)
		_secao("Como se faz", Berco.dizer(n["como"]))
	_secao("Por que vale a pena", n["vale"])
	if Caminhos.repete(n):
		_secao("Este não acaba", "Cada vez que você cumpre, ganha de novo." + ("" if Jogo.progressao.vezes(n["id"]) == 0 else " Já foram %d." % Jogo.progressao.vezes(n["id"])))
	_no_pe("Recompensa" if feito else "Você ganha", Jornada.premio(n["recompensa"], Tamanhos.lado(26), Tamanhos.letra(14)))
	for id: String in n["recompensa"]:
		var numeros := FichaDoItem.tira(StringName(id), Jogo.jogador, 14)
		if numeros != null:
			_coluna.add_child(numeros)
	var depois := Caminhos.depois(n["id"])
	if not depois.is_empty():
		var linha := HBoxContainer.new()
		for d: Dictionary in depois:
			linha.add_child(_quadrinho(d, d["ramo"] != n["ramo"], Tamanhos.lado(32 if depois.size() < 4 else 22)))
		_no_pe("Depois vem", linha)

# Do que falta e só se ganha lutando, de quem vem. O nome da coisa não: quem nunca a viu descobre depois.
func _de_onde_vem(leva: Dictionary) -> void:
	for id: String in leva:
		if Jogo.inventario.contar(StringName(id)) >= int(leva[id]) or not Origem.so_de_briga(StringName(id)):
			continue
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		linha.add_child(_figura(id, Tamanhos.lado(20)))
		linha.add_child(Jornada.texto(Origem.frase(StringName(id)), Tamanhos.letra(14), Estilo.OURO))
		_coluna.add_child(linha)

func _no_pe(titulo: String, oque: Control) -> void:
	var lado := VBoxContainer.new()
	lado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lado.add_child(Jornada.texto(titulo, Tamanhos.letra(13), Estilo.OURO))
	lado.add_child(oque)
	_pe.add_child(lado)

# O nó em miniatura, com a cor do ramo; só a sombra, se ainda não abriu.
func _quadrinho(n: Dictionary, de_fora: bool, lado: int) -> Control:
	var fechado := Caminhos.estado(n, Jogo.concluidos) == Caminhos.Estado.FECHADO
	var caixa := PanelContainer.new()
	var estilo := Estilo.caixa(Color("#41352a") if fechado else Color("#33241a"), Arvore.SOMBRA if fechado and not de_fora else Color(Caminhos.RAMOS[n["ramo"]]["cor"], 0.6 if fechado else 1.0), 2, 7)
	estilo.set_content_margin_all(4)
	caixa.add_theme_stylebox_override("panel", estilo)
	var f := _figura(n["icone"], lado)
	f.modulate = Color(0.05, 0.03, 0.02, 0.9) if fechado else Color.WHITE
	if fechado:
		MarcaDeNivel.por(f, &"")
	caixa.add_child(f)
	caixa.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			quer.emit(n["id"]))
	return caixa

func _secao(titulo: String, texto: String) -> void:
	_coluna.add_child(Jornada.texto(titulo, Tamanhos.letra(13), Estilo.OURO))
	if texto != "":
		_coluna.add_child(Jornada.texto(texto, Tamanhos.letra(14), Color(Estilo.CREME, 0.85)))

# O botão que leva até a quest de que esta depende. A de outra aba diz qual é e onde está; a daqui, só se já abriu.
func _ponte(n: Dictionary, de_fora: bool) -> Button:
	var sabe := de_fora or Caminhos.estado(n, Jogo.concluidos) != Caminhos.Estado.FECHADO
	var b := Button.new()
	b.text = (n["nome"] if sabe else "Outro que ainda não abriu") + ("\nna aba " + Caminhos.RAMOS[n["ramo"]]["nome"] if de_fora else "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.icon = Dados.icone(StringName(n["icone"]))
	b.add_theme_constant_override("icon_max_width", Tamanhos.lado(32))
	b.add_theme_constant_override("h_separation", 12)
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(estado, Caminhos.RAMOS[n["ramo"]]["cor"])
	if not sabe:
		for estado: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
			b.add_theme_color_override(estado, Color(0.05, 0.03, 0.02, 0.9))
	b.custom_minimum_size.y = 56
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # a ficha rola com o dedo em cima dele
	b.pressed.connect(func() -> void: quer.emit(n["id"]))
	return Tamanhos.botao(b)

static func _figura(nome: String, lado: int) -> TextureRect:
	var i := TextureRect.new()
	i.texture = Dados.icone(StringName(nome))
	i.custom_minimum_size = Vector2(lado, lado)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MarcaDeNivel.por(i, StringName(nome))
	return i

func _ao_seguir() -> void:
	if Jogo.progressao.seguindo() == id:
		Jogo.progressao.largar()
	else:
		Jogo.progressao.seguir(id)
	abrir(id)
