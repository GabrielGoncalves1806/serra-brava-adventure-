extends PanelContainer
class_name FichaDoItem
# O que é o item apontado, em números, com seta pro que melhora ou piora perto do que a pessoa usa. Uma por tela.
# No PC e no controle anda do lado do cursor. No dedo, que não passa por cima de nada, tocar no item já o pega: a ficha dele fica em cima de `sobre` enquanto está na mão.

const VERDE := Color("#7bd88f")
const VERMELHO := Color("#ff7a66")

const FOLGA := 20.0    # no dedo: quanto passa dos lados do que ela cobre

var sobre: Control     # no dedo: o que ela cobre
var item: StringName = &""
var _usa: StringName = &""
var _vem := []         # Origem.linhas do item: muda quando a pessoa vence quem solta
var _coluna := VBoxContainer.new()
var _jogador: Jogador

func _init(jogador: Jogador) -> void:
	_jogador = jogador
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 5
	add_theme_stylebox_override("panel", Estilo.placa(true))
	(get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("#22170ffa")
	_coluna.add_theme_constant_override("separation", 5)
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coluna)

func _process(_dt: float) -> void:
	if not (get_parent() as CanvasLayer).visible:
		return
	mostrar(_apontado())
	if not visible:
		return
	if Toque.usando:
		var ali := sobre.get_global_rect().grow_individual(FOLGA, 0, FOLGA, 0)
		position = ali.position
		custom_minimum_size = ali.size
		reset_size()
		return
	reset_size()
	var tela := get_viewport_rect().size
	var onde := get_global_mouse_position() + Vector2(20, 14)
	if onde.x + size.x > tela.x - 6:
		onde.x = get_global_mouse_position().x - size.x - 14
	position = Vector2(onde.x, clampf(onde.y, 6.0, maxf(6.0, tela.y - size.y - 6.0)))

func _apontado() -> StringName:
	if Toque.usando:
		var preso: Variant = _jogador.inventario.preso
		return preso["id"] if preso != null and sobre != null and sobre.is_visible_in_tree() else &""
	var s := get_viewport().gui_get_hovered_control() as Slot
	return s.item if s != null and _jogador.inventario.preso == null else &""

func mostrar(id: StringName) -> void:
	var usa := Ficha.em_uso(id, _jogador)
	visible = id != &""
	var vem := Origem.linhas(id)
	if id == item and usa == _usa and vem == _vem:
		return
	item = id
	_usa = usa
	_vem = vem
	for c in _coluna.get_children():
		_coluna.remove_child(c)
		c.queue_free()
	if id == &"":
		return
	var largura := (sobre.size.x + FOLGA * 2.0 if Toque.usando else 300.0) - 24.0
	_texto(Dados.nome(id), 17, Saque.cor(id, Estilo.OURO), largura)
	if Dados.item(id).has("raridade"):
		_texto({"raro": "Raro", "unico": "Único"}[Dados.item(id)["raridade"]], 14, Saque.cor(id, Estilo.CREME), largura)
	if Ficha.tipo(id) == "acessorio":
		_texto("Acessório", 14, Estilo.CREME, largura)
	if Ficha.nivel(id) > 0:
		_texto("Nível %d" % Ficha.nivel(id), 14, Estilo.CREME, largura)
	var info := Dados.item(id)
	if Ficha.tipo(id) in ["pick", "axe"]:
		_texto("Golpes pra quebrar", 13, Estilo.FRACO, largura)
		var grade := GridContainer.new()
		grade.columns = 2 if Toque.usando else 3
		grade.add_theme_constant_override("h_separation", 24 if Toque.usando else 14)
		grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_coluna.add_child(grade)
		for n in Ficha.numeros(id):
			if n.has("icone"):
				grade.add_child(numero(n, usa, 16, 26))
	for n in Ficha.numeros(id):
		if not n.has("icone"):
			_linha(n, usa, largura)
	if usa != &"":
		_texto("Comparado com: " + Dados.nome(usa), 13, Estilo.FRACO, largura)
	var serve := Ficha.serve(id)
	if serve != "":
		_texto(serve, 14, Color(Estilo.CREME, 0.8), largura)
	if not vem.is_empty():
		_texto("De onde vem" if Origem.so_de_briga(id) else "Também vem", 13, Estilo.FRACO, largura)
	for l: Dictionary in vem:
		if l["quanto"] == "":
			_texto(l["texto"], 14, Estilo.OURO, largura)
		else:
			_linha({"nome": l["texto"], "texto": l["quanto"], "valor": 0.0, "menor": false}, &"", largura)

func _texto(oque: String, tamanho: int, cor: Color, largura: float) -> void:
	var l := Jornada.texto(oque, Tamanhos.letra(tamanho), cor)
	l.size.x = largura  # texto que quebra linha só sabe a altura depois de ter largura
	l.custom_minimum_size.x = largura
	_coluna.add_child(l)

# "Dano ......... 6 ▲"
func _linha(n: Dictionary, usa: StringName, largura: float) -> void:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.custom_minimum_size.x = largura
	var nome := Jornada.texto(n["nome"], Tamanhos.letra(15), Estilo.CREME)
	linha.add_child(nome)
	linha.add_child(numero(n, usa, 16, 0))
	_coluna.add_child(linha)

# O desenho (se tiver), o número e a seta.
static func numero(n: Dictionary, usa: StringName, letra: int, lado: int, em_coluna := true) -> Control:
	var par := HBoxContainer.new()
	par.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_theme_constant_override("separation", 5)
	var nao: bool = n["valor"] == INF
	if n.has("icone"):
		var i := FichaDoNo._figura(n["icone"], Tamanhos.lado(lado))
		i.modulate.a = 0.35 if nao else 1.0
		par.add_child(i)
	var l := Jornada.texto(n["texto"], Tamanhos.letra(letra), Color(Estilo.CREME, 0.45) if nao else Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	par.add_child(l)
	var pra := Ficha.compara(n, usa)
	if pra != 0 or em_coluna:  # numa coluna, a igual guarda o lugar da seta
		par.add_child(Seta.new(pra, Tamanhos.lado(11)))
	return par

# Tudo numa linha só, pro cartão da Oficina, a ficha da jornada e o alto do baú no dedo. null = item sem número.
static func tira(id: StringName, jogador: Jogador, letra := 15) -> Control:
	if Ficha.tipo(id) in ["", "casaco", "luz", "acessorio"]:
		return null
	var usa := Ficha.em_uso(id, jogador)
	var linha := HFlowContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("h_separation", 14)
	for n in Ficha.numeros(id):
		if n["valor"] == INF or not n.has("icone") and Ficha.tipo(id) in ["pick", "axe"]:
			continue
		var par := numero(n, usa, letra, 20, false)
		if not n.has("icone"):
			var nome := Jornada.texto(n["nome"], Tamanhos.letra(letra - 1), Estilo.FRACO)
			nome.autowrap_mode = TextServer.AUTOWRAP_OFF
			par.add_child(nome)
			par.move_child(nome, 0)
		linha.add_child(par)
	if Ficha.tipo(id) in ["pick", "axe"]:
		var antes := Jornada.texto("Golpes", Tamanhos.letra(letra - 1), Estilo.FRACO)
		antes.autowrap_mode = TextServer.AUTOWRAP_OFF
		antes.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		linha.add_child(antes)
		linha.move_child(antes, 0)
	return linha

# Verde pra cima é melhor, vermelha pra baixo é pior.
class Seta extends Control:
	var _pra := 0

	func _init(pra: int, lado: int) -> void:
		_pra = pra
		custom_minimum_size = Vector2(lado, lado)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if _pra != 0:
			var pe := size.y if _pra > 0 else 0.0
			draw_colored_polygon(PackedVector2Array([Vector2(0, pe), Vector2(size.x, pe), Vector2(size.x / 2.0, size.y - pe)]), VERDE if _pra > 0 else VERMELHO)
