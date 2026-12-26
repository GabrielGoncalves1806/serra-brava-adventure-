extends PanelContainer
class_name FichaDoNo
# O que é o nó tocado: o que fazer, por que vale, como se faz, o que ganha e o que vem depois. E o botão de seguir.

signal fechou

var id := ""
var seguir := Button.new()
var _coluna := VBoxContainer.new()
var _rolagem := ScrollContainer.new()
var _pe := HBoxContainer.new()  # o que ganha e o que vem depois: sempre à vista

func _init() -> void:
	visible = false
	custom_minimum_size.x = largura()
	add_theme_stylebox_override("panel", Estilo.painel(14))
	var tudo := VBoxContainer.new()
	tudo.add_theme_constant_override("separation", 10)
	add_child(tudo)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tudo.add_child(_rolagem)
	_coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coluna.add_theme_constant_override("separation", 8)
	_rolagem.add_child(_coluna)
	_pe.add_theme_constant_override("separation", 18)
	tudo.add_child(_pe)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 8)
	seguir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seguir.focus_mode = Control.FOCUS_NONE
	seguir.pressed.connect(_ao_seguir)
	pe.add_child(Tamanhos.botao(seguir))
	var sair := Button.new()
	sair.text = "Esconder"
	sair.focus_mode = Control.FOCUS_NONE
	sair.pressed.connect(func() -> void: fechou.emit())
	pe.add_child(Tamanhos.botao(sair))
	tudo.add_child(pe)

static func largura() -> float:
	return 460.0 if Toque.usando else 372.0

func abrir(qual: String) -> void:
	if qual != id:
		_rolagem.scroll_vertical = 0
	id = qual
	visible = qual != ""
	for c in _coluna.get_children() + _pe.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	if qual == "":
		return
	var n := Caminhos.no(qual)
	var estado := Caminhos.estado(n, Jogo.concluidos)
	seguir.visible = estado == Caminhos.Estado.ABERTO
	var segue := Jogo.progressao.seguindo() == qual
	seguir.disabled = not segue and Jogo.progressao.atual()["id"] == qual  # sem escolha, é o que o jogo já sugere
	seguir.text = "Deixar de seguir" if segue else "É o de agora" if seguir.disabled else "Seguir este"
	if estado == Caminhos.Estado.FECHADO:
		_do_fechado(n)
	else:
		_do_aberto(n, estado == Caminhos.Estado.FEITO)

func _do_fechado(n: Dictionary) -> void:
	_coluna.add_child(Jornada.texto("Ainda não abriu", Tamanhos.letra(20), Estilo.FRACO))
	_secao("Abre depois de", "")
	for antes: Dictionary in Caminhos.falta(n, Jogo.concluidos):
		var sabe := Caminhos.estado(antes, Jogo.concluidos) != Caminhos.Estado.FECHADO
		_coluna.add_child(_com_icone(antes, antes["nome"] if sabe else "Outro que ainda não abriu"))

func _do_aberto(n: Dictionary, feito: bool) -> void:
	var ramo: Dictionary = Caminhos.RAMOS[n["ramo"]]
	_coluna.add_child(Jornada.texto(ramo["nome"], Tamanhos.letra(13), ramo["cor"]))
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
			var faz := FichaDoItem.tira(StringName(Jogo.progressao.receita_de_agora(n)["saida"]), Jogo.jogador, 14)
			if faz != null:
				_coluna.add_child(faz)
		_secao("Como se faz", n["como"])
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
			linha.add_child(_quadrinho(d, Tamanhos.lado(32 if depois.size() < 4 else 22)))
		_no_pe("Depois vem", linha)

func _no_pe(titulo: String, oque: Control) -> void:
	var lado := VBoxContainer.new()
	lado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lado.add_child(Jornada.texto(titulo, Tamanhos.letra(13), Estilo.OURO))
	lado.add_child(oque)
	_pe.add_child(lado)

# O nó em miniatura, com a cor do ramo; só a sombra, se ainda não abriu.
func _quadrinho(n: Dictionary, lado: int) -> Control:
	var fechado := Caminhos.estado(n, Jogo.concluidos) == Caminhos.Estado.FECHADO
	var caixa := PanelContainer.new()
	var estilo := Estilo.caixa(Color("#41352a") if fechado else Color("#33241a"), Arvore.SOMBRA if fechado else Caminhos.RAMOS[n["ramo"]]["cor"], 2, 7)
	estilo.set_content_margin_all(4)
	caixa.add_theme_stylebox_override("panel", estilo)
	var f := _figura(n["icone"], lado)
	f.modulate = Color(0.05, 0.03, 0.02, 0.9) if fechado else Color.WHITE
	if fechado:
		MarcaDeNivel.por(f, &"")
	caixa.add_child(f)
	return caixa

func _secao(titulo: String, texto: String) -> void:
	_coluna.add_child(Jornada.texto(titulo, Tamanhos.letra(13), Estilo.OURO))
	if texto != "":
		_coluna.add_child(Jornada.texto(texto, Tamanhos.letra(14), Color(Estilo.CREME, 0.85)))

func _com_icone(n: Dictionary, texto: String) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.add_child(_quadrinho(n, Tamanhos.lado(32)))
	var nome := Jornada.texto(texto, Tamanhos.letra(16), Color.WHITE)
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(nome)
	return linha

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
