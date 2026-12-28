extends PanelContainer
class_name FichaDoItem
# O que é o item apontado, em números, com seta pro que melhora ou piora perto do que a pessoa usa. Uma por tela.
# No PC e no controle anda do lado do cursor. No dedo flutua do lado do item marcado (EscolhaNoDedo), onde cobre menos lugares; tocar nela a esconde.

const VERDE := Color("#7bd88f")
const VERMELHO := Color("#ff7a66")

const LARGURA := 300.0
const NO_DEDO := 2.2    # no dedo, de lado e de alto, em lugares da grade: o próximo toque é num deles
const VAO := 10.0      # entre ela e o item
const PERTO := 60.0    # cada tanto de distância pesa como um lugar coberto
const DEDO := 74.0     # pra baixo do item, o que a ponta do dedo tapa

var _escolha: EscolhaNoDedo  # no dedo: de quem ela fala
var _boneco: Control         # no dedo: o que ela nunca cobre; null = a tela não tem boneco
var _ao_lado_de: Slot        # onde ela já se arrumou, e de que tamanho
var _tamanho := Vector2.ZERO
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

func seguir(escolha: EscolhaNoDedo, boneco: Control = null) -> void:
	_escolha = escolha
	_boneco = boneco
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("ficha")
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_escolha.escondida = true)

func _process(_dt: float) -> void:
	if not (get_parent() as CanvasLayer).visible:
		return
	mostrar(_apontado())
	if not visible:
		return
	reset_size()
	if Toque.usando:
		if _ao_lado_de != _escolha.marcado or _tamanho != size:
			_ao_lado_de = _escolha.marcado
			_tamanho = size
			position = _onde_cabe(_ao_lado_de)
		return
	var tela := get_viewport_rect().size
	var onde := get_global_mouse_position() + Vector2(20, 14)
	if onde.x + size.x > tela.x - 6:
		onde.x = get_global_mouse_position().x - size.x - 14
	position = Vector2(onde.x, clampf(onde.y, 6.0, maxf(6.0, tela.y - size.y - 6.0)))

func _apontado() -> StringName:
	if Toque.usando:
		return _escolha.item if _escolha != null and _escolha.mostra_ficha() else &""
	var s := get_viewport().gui_get_hovered_control() as Slot
	return s.item if s != null and _jogador.inventario.preso == null else &""

# Dos lugares em volta do item, o que cobre menos. Boneco, item e dedo ela não cobre nunca; o que é da outra grade, que costuma ser pra onde ele vai, custa o dobro.
func _onde_cabe(s: Slot) -> Vector2:
	var tela := get_viewport_rect().grow(-6)
	var r := s.get_global_rect()
	var nunca: Array[Rect2] = [r.grow(2), Rect2(r.position + Vector2(0, r.size.y), Vector2(r.size.x, DEDO))]
	var xs := [r.end.x + VAO, r.position.x - VAO - size.x, r.get_center().x - size.x / 2.0, tela.position.x, tela.end.x - size.x]
	if _boneco != null:
		var b := _boneco.get_global_rect()
		nunca.append(b)
		xs.append_array([b.end.x + VAO, b.position.x - VAO - size.x])
	var ys := [r.position.y, r.get_center().y - size.y / 2.0, r.end.y - size.y, r.position.y - VAO - size.y, tela.position.y, tela.end.y - size.y]
	var lugares := get_tree().get_nodes_in_group("slot").filter(func(outro: Slot) -> bool: return outro.is_visible_in_tree())
	var melhor := Vector2.ZERO
	var menos := INF
	for x: float in xs:
		for y: float in ys:
			var aqui := Rect2(Vector2(x, y).clamp(tela.position, (tela.end - size).max(tela.position)), size)
			var custo := _vao(aqui, r) / PERTO
			for n in nunca:
				custo += 100.0 * float(aqui.intersects(n))
			for outro: Slot in lugares:
				custo += aqui.intersection(outro.get_global_rect()).get_area() / r.get_area() * (1.0 if outro.get_parent() == s.get_parent() else 2.0)
			if custo < menos:
				menos = custo
				melhor = aqui.position
	return melhor

static func _vao(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x)), maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))).length()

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
	if Toque.usando:
		_curta(id, usa, vem)
		return
	var largura := LARGURA - 24.0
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
		grade.columns = 3
		grade.add_theme_constant_override("h_separation", 14)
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

# No dedo: o nome, a primeira frase e, enquanto couber, de onde vem e os números.
func _curta(id: StringName, usa: StringName, vem: Array) -> void:
	var lado := (_escolha.marcado.size.x if _escolha != null and _escolha.marcado != null else float(Tamanhos.slot(56))) * NO_DEDO
	var largura := lado - 24.0
	_texto(Dados.nome(id), 15, Saque.cor(id, Estilo.OURO), largura)
	var frase := Ficha.serve(id).get_slice(". ", 0)
	var golpes := Ficha.numeros(id).filter(func(n: Dictionary) -> bool: return n.has("icone") and n["valor"] != INF)
	if frase == "" and not golpes.is_empty():  # picareta e machado: o primeiro diz o que ela é, e a tabela toda está na oficina
		frase = "%s em %s golpes" % [golpes[0]["nome"], golpes[0]["texto"]]
	_no_que_sobra(frase, Color(Estilo.CREME, 0.85), largura)
	for l: Dictionary in vem.slice(0, 1):
		_no_que_sobra(l["texto"] if l["quanto"] == "" else "%s: %s" % [l["texto"], l["quanto"]], Estilo.OURO, largura)
	for n in Ficha.numeros(id):
		if n["valor"] == INF or n.has("icone"):  # os golpes por material são muitos, e sem o desenho não dizem nada
			continue
		_linha(n, usa, largura, 12)
		var linha: Control = _coluna.get_child(-1)
		if _coluna.get_combined_minimum_size().y > largura or linha.get_combined_minimum_size().x > largura:
			_coluna.remove_child(linha)
			linha.queue_free()

# O texto comprido demais acaba em reticências; se nem duas linhas dele cabem, não entra. De alto ela é o que é de lado.
func _no_que_sobra(oque: String, cor: Color, largura: float) -> void:
	if oque == "":
		return
	var sobra := largura - _coluna.get_combined_minimum_size().y - _coluna.get_theme_constant("separation")
	_texto(oque, 12, cor, largura)
	var l: Label = _coluna.get_child(-1)
	var cabem := floori(sobra / (l.get_line_height() + l.get_theme_constant("line_spacing")))
	if cabem >= l.get_line_count():
		return
	if cabem >= 2:
		l.max_lines_visible = cabem
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		_coluna.remove_child(l)
		l.queue_free()

func _texto(oque: String, tamanho: int, cor: Color, largura: float) -> void:
	var l := Jornada.texto(oque, Tamanhos.letra(tamanho), cor)
	l.size.x = largura  # texto que quebra linha só sabe a altura depois de ter largura
	l.custom_minimum_size.x = largura
	_coluna.add_child(l)

# "Dano ......... 6 ▲"
func _linha(n: Dictionary, usa: StringName, largura: float, letra := 15) -> void:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.custom_minimum_size.x = largura
	var nome := Jornada.texto(n["nome"], Tamanhos.letra(letra), Estilo.CREME)
	if Toque.usando:  # que quebra linha não sabe a altura antes de ir pra tela
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	linha.add_child(nome)
	linha.add_child(numero(n, usa, letra + 1, 0))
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
