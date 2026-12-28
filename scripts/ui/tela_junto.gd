extends Control
class_name TelaJunto
# "Jogar com um amigo", no menu: as ilhas abertas na rede, cada uma num cartão, e o endereço pra quando ela não aparece.
# Escolher uma conecta, espera a ilha chegar inteira e só então avisa o menu, que abre a partida.

signal voltou
signal pronta   # a ilha está em Salvar: é só abrir

const PROCURANDO := "Procurando ilhas abertas na sua rede..."
const NENHUMA := "Nenhuma apareceu. A ilha está aberta, e os dois na mesma rede? Se sim, digite o endereço que está na tela do seu amigo"
const SEM_NOME := "Escreva o seu nome primeiro"
const TORTO := "Esse endereço não parece certo. São quatro números separados por ponto"
const PELA_METADE := "A ilha não chegou inteira. Tente de novo"
const VEM_S := 15.0       # sem chegar pedaço nenhum da ilha, desiste
const DEMORA_S := 6.0     # sem achar nada, diz o que olhar
const FOLGA := 12.0       # entre o campo e o teclado
const COMPUTADOR := [[3, 5, 27, 5, 27, 20, 3, 20, 3, 5], [15, 20, 15, 25], [9, 26, 21, 26]]  # traços numa folha de 30 × 30
const CELULAR := [[9, 3, 21, 3, 21, 27, 9, 27, 9, 3], [14, 24, 16, 24]]

var nome := LineEdit.new()
var endereco := LineEdit.new()
var recado := Label.new()
var cartoes := VBoxContainer.new()
var teclado := tapa_o_teclado  # os testes põem outro
var _placa: PanelContainer
var _mostra := []         # o que está nos cartões agora
var _ha := 0.0            # s procurando
var _indo := false        # já escolheu uma
var _veio := 0.0          # s desde o último pedaço da ilha

# Quanto da altura da tela o teclado do celular tapa, de 0 a 1.
static func tapa_o_teclado() -> float:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):  # no computador o Godot reclama a cada pergunta
		return 0.0
	return float(DisplayServer.virtual_keyboard_get_height()) / maxf(1.0, DisplayServer.window_get_size().y)

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)

func _ready() -> void:
	_placa = Tamanhos.placa(self)
	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size.x = 1040.0 if Toque.usando else 720.0
	coluna.add_theme_constant_override("separation", 12)
	_placa.add_child(coluna)
	var topo := _linha(coluna)
	var titulo := TelaQuadro.letra(26, Estilo.OURO)
	titulo.text = "Jogar com um amigo"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	var seu := TelaQuadro.letra(15, Estilo.FRACO)
	seu.text = "Seu nome"
	topo.add_child(seu)
	topo.add_child(campo(nome, Junto.NOME_ATE))
	nome.text_changed.connect(func(t: String) -> void: Opcoes.mudar("nome_junto", Junto.limpo(t)))
	topo.add_child(botao("Voltar", 110.0, sair))
	var rola := ScrollContainer.new()
	rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rola.custom_minimum_size.y = 236.0 if Toque.usando else 200.0
	cartoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartoes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cartoes.add_theme_constant_override("separation", 10)
	rola.add_child(cartoes)
	coluna.add_child(rola)
	var pe := _linha(coluna)
	TelaQuadro.letra(15, Estilo.FRACO, recado)
	recado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recado.custom_minimum_size.y = 42.0
	recado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pe.add_child(recado)
	endereco.placeholder_text = "Endereço"
	endereco.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	pe.add_child(campo(endereco, 21))
	endereco.text_submitted.connect(func(_t: String) -> void: por_endereco())
	pe.add_child(botao("Entrar", 110.0, por_endereco))
	Junto.conectou.connect(_conectou)
	Junto.acabou.connect(_acabou)
	Junto.ilha.chegou.connect(_chegou)
	Junto.ilha.veio.connect(func(_quanto: float) -> void: _veio = 0.0)

static func _linha(onde: Container) -> HBoxContainer:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 12)
	onde.add_child(l)
	return l

static func campo(c: LineEdit, ate: int) -> LineEdit:
	c.max_length = ate
	c.custom_minimum_size = Vector2(200, 56 if Toque.usando else 44)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_theme_font_size_override("font_size", Tamanhos.letra(18))
	return c

static func botao(texto: String, largura: float, faz: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(largura, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if faz.is_valid():
		b.pressed.connect(faz)
	return Tamanhos.botao(b, largura)

# dizer: por que se veio parar aqui, se foi uma visita que acabou.
func abrir(dizer := "") -> void:
	visible = true
	_indo = false
	_ha = 0.0
	nome.text = Opcoes.pegar("nome_junto")
	endereco.text = Opcoes.pegar("endereco_junto")
	Junto.procurar(true)
	_mostra = [null]  # nada igual: monta de novo
	_atualizar()
	recado.text = dizer if dizer != "" else PROCURANDO
	set_process(true)

func sair() -> void:
	_largar()
	Opcoes.guardar()
	visible = false
	set_process(false)
	voltou.emit()

func _largar() -> void:
	_indo = false
	Junto.sair()
	Salvar.acabar_visita()

func _process(dt: float) -> void:
	_ha += dt
	_veio += dt
	if _indo and Junto.visitando() and _veio > VEM_S:
		_largar()
		abrir(PELA_METADE)
	_atualizar()
	if not _indo and _ha >= DEMORA_S and recado.text == PROCURANDO and Junto.achadas().is_empty():
		recado.text = NENHUMA
	elif not _indo and recado.text in [PROCURANDO, NENHUMA] and not Junto.achadas().is_empty():
		recado.text = "Não apareceu a que você quer? Digite o endereço que está na tela do seu amigo"
	fugir_do_teclado(_placa.get_parent(), [nome, endereco], size.y, teclado.call())

# O teclado do celular tapa a metade de baixo: a caixa sobe até o campo em que se escreve aparecer. altura = a da tela, nas medidas dela.
static func fugir_do_teclado(caixa: Control, campos: Array, altura: float, tapa: float) -> void:
	var sobe := 0.0
	for c: LineEdit in campos:
		if tapa > 0.0 and c.is_inside_tree() and c.has_focus():
			var fundo: float = c.global_position.y + c.size.y - caixa.position.y
			sobe = maxf(0.0, fundo + FOLGA - altura * (1.0 - tapa))
	if caixa.position.y != -sobe:
		caixa.position.y = -sobe

func _atualizar() -> void:
	var ilhas := Junto.achadas().keys().map(func(ip: String) -> Array:
		var d: Dictionary = Junto.achadas()[ip]
		return [ip, d["ilha"], d["quem"], d["n"], d["cabem"], d["versao"], d["porta"], d["forte"]])
	ilhas.sort_custom(func(a: Array, b: Array) -> bool: return a[7] and not b[7] if a[7] != b[7] else a[0] < b[0])  # o computador primeiro: aguenta melhor
	if ilhas == _mostra:
		return
	_mostra = ilhas
	for c in cartoes.get_children():
		cartoes.remove_child(c)
		c.queue_free()
	for i: Array in ilhas:
		cartoes.add_child(_cartao(i))

func _cartao(i: Array) -> PanelContainer:
	var cartao := PanelContainer.new()
	var caixa := Estilo.caixa(Estilo.BURACO, Estilo.OURO if i[7] else Estilo.BORDA_FRACA, 2, 10)
	caixa.set_content_margin_all(12)
	cartao.add_theme_stylebox_override("panel", caixa)
	var linha := _linha(cartao)
	linha.add_theme_constant_override("separation", 16)
	var figura := TextureRect.new()
	figura.texture = load("res://assets/icones/ui_ilha.png")
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figura.custom_minimum_size = Vector2.ONE * (72.0 if Toque.usando else 60.0)
	linha.add_child(figura)
	var escrito := VBoxContainer.new()
	escrito.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	escrito.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var qual := TelaQuadro.letra(21, Estilo.CREME)
	qual.text = i[1]
	qual.clip_text = true
	escrito.add_child(qual)
	var de := _linha(escrito)
	de.add_theme_constant_override("separation", 8)
	de.add_child(aparelho(i[7]))
	var quem := TelaQuadro.letra(15, Estilo.FRACO)
	quem.text = "ilha de %s" % i[2]
	de.add_child(quem)
	linha.add_child(escrito)
	linha.add_child(lugares(i[3], i[4]))
	var entra := botao("Entrar", 130.0, entrar.bind(i[0], i[6]))
	if i[5] != Salvar.do_jogo:
		entra.text = "Outra versão"
		entra.disabled = true
	elif i[3] >= i[4]:
		entra.text = "Cheia"
		entra.disabled = true
	linha.add_child(entra)
	return cartao

# Um computador ou um celular, em traço.
static func aparelho(forte: bool, lado := 22.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2.ONE * lado
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for t: Array in COMPUTADOR if forte else CELULAR:
			var pontos := PackedVector2Array()
			for k in range(0, t.size(), 2):
				pontos.append(Vector2(t[k], t[k + 1]) / 30.0 * lado)
			c.draw_polyline(pontos, Estilo.FRACO, 2.5, true))
	return c

# Um bonequinho por lugar: aceso, tem alguém.
static func lugares(n: int, cabem: int) -> Control:
	var c := Control.new()
	cabem = clampi(cabem, 1, 8)
	c.custom_minimum_size = Vector2(27.0 * cabem, 30)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for k in cabem:
			var cor := Estilo.OURO if k < n else Estilo.BORDA_FRACA
			var x := 13.0 + k * 27.0
			c.draw_circle(Vector2(x, 8), 6.0, cor, true, -1.0, true)
			c.draw_style_box(Estilo.caixa(cor, cor, 0, 5), Rect2(x - 8, 16, 16, 13)))
	return c

func por_endereco() -> void:
	var partes := endereco.text.strip_edges().split(":")
	var porta := int(partes[1]) if partes.size() == 2 and partes[1].is_valid_int() else Junto.PORTA
	if partes.size() > 2 or partes[0].count(".") != 3 or not partes[0].is_valid_ip_address() or porta < 1024 or porta > 65535:
		recado.text = TORTO
		return
	Opcoes.mudar("endereco_junto", endereco.text.strip_edges())
	entrar(partes[0], porta)

func entrar(ip: String, porta: int) -> void:
	if _indo:
		return
	if Junto.limpo(nome.text) == "":
		recado.text = SEM_NOME
		nome.grab_focus()
		return
	Opcoes.guardar()
	for c: LineEdit in [nome, endereco]:
		c.release_focus()
	_indo = Junto.entrar(ip, porta) == OK
	recado.text = "Batendo na porta..." if _indo else Junto.NAO_ACHEI

func _conectou() -> void:
	if _indo:
		recado.text = "Entrou. A ilha está vindo..."
		_veio = 0.0
		Junto.ilha.pedir()

func _chegou(deu: bool) -> void:
	if not _indo:
		return
	if deu:
		set_process(false)
		pronta.emit()
		return
	_largar()
	abrir(PELA_METADE)

func _acabou(motivo: String) -> void:
	if _indo:
		_largar()
		abrir(motivo)
