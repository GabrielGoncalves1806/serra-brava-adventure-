extends BoxContainer
class_name Oficina
# Aba da mochila com as receitas. No PC, busca e filtros em cima da lista; no celular, do lado, pra lista ficar com a altura.

const CATEGORIAS := {"Todos": "todos", "Ferramentas": "machado2", "Agricultura": "cenoura", "Construções": "bloco_tabua", "Comida": "assada", "Materiais": "tabua"}  # nome -> desenho
const DESENHO_DA_ESTACAO := {&"fire": "fogueira", &"workshop": "oficina", &"mason": "mesa_pedreiro"}

var jogador: Jogador
var cartoes: Array[CartaoReceita] = []
var busca := LineEdit.new()
var rolagem := ScrollContainer.new()
var _lista := VBoxContainer.new()
var faltam := Estilo.rotulo("")  # quantas ele ainda não conhece
var _vazio: Label
var _estacao: StringName = &""
var _categoria := "Todos"
var _filtros: Dictionary = {}  # categoria -> Button
var _da_estacao: HBoxContainer  # só no celular: o filtro da mesa que está perto
var _grupo := ButtonGroup.new()

func montar(dono: Jogador) -> void:
	jogador = dono
	name = "Oficina"
	vertical = not Toque.usando
	add_theme_constant_override("separation", 12 if Toque.usando else 4)
	busca.placeholder_text = "Buscar..." if Toque.usando else "Buscar item ou material..."
	busca.text_changed.connect(func(_t: String) -> void: refazer())
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_lista)
	_lista.add_child(faltam)  # já entra aqui: solto, ele sobrava na memória de quem nunca abre a mochila
	var filtros: Container = GridContainer.new() if Toque.usando else HFlowContainer.new()
	for c: String in CATEGORIAS:
		_filtros[c] = _filtro(c, CATEGORIAS[c], func() -> void:
			_categoria = c
			if Toque.usando:
				_estacao = &""
			refazer())
		filtros.add_child(_filtros[c])
	if not Toque.usando:
		for no: Control in [busca, filtros, rolagem]:
			add_child(no)
		return
	(filtros as GridContainer).columns = 2
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", 8)
	busca.custom_minimum_size.y = Tamanhos.ALVO
	busca.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	_da_estacao = HBoxContainer.new()
	for no: Control in [busca, _da_estacao, filtros]:
		lado.add_child(no)
	add_child(rolagem)
	add_child(lado)

func _filtro(nome: String, desenho: String, acao: Callable) -> Button:
	var b: Button = BotaoDedo.new(desenho, nome) if Toque.usando else Button.new()
	if not Toque.usando:
		b.text = nome
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_group = _grupo
	b.pressed.connect(acao)
	return b

# Perto de uma mesa, o celular já abre nas receitas dela; "Todos" mostra o resto.
func abrir(estacao: StringName) -> void:
	_estacao = estacao
	_categoria = "Todos"
	busca.text = ""
	_filtros[_categoria].button_pressed = true
	if Toque.usando:
		_filtrar_a_de_perto()
	rolagem.scroll_vertical = 0
	refazer()

func _filtrar_a_de_perto() -> void:
	for c in _da_estacao.get_children():
		_da_estacao.remove_child(c)
		c.queue_free()
	var perto := _estacoes()
	if _estacao == &"" and not perto.is_empty():
		_estacao = perto[0]
	if _estacao == &"":
		return
	var qual := _estacao
	var nome: String = Craft.ESTACOES[String(qual)].trim_prefix("uma ")
	var b := _filtro(nome.left(1).to_upper() + nome.substr(1), DESENHO_DA_ESTACAO[qual], func() -> void:
		_estacao = qual
		_categoria = "Todos"
		refazer())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_da_estacao.add_child(b)
	b.button_pressed = true

func _estacoes() -> Array:
	return Jogo.construcao.estacoes_perto(jogador.corpo.position)

# Só mexe nos textos, sem recriar nada: a rolagem fica onde estava depois de fabricar.
func atualizar() -> void:
	var estacoes := _estacoes()
	var nos_baus := Despensa.contar(Despensa.baus(jogador))
	_vazio.visible = true
	for c in cartoes:  # esconde em vez de recriar: a ferramenta que ele já tem sai, e a rolagem não pula
		c.visible = not Craft.superada(c.receita, jogador.inventario)
		_vazio.visible = _vazio.visible and not c.visible
		c.atualizar(jogador.inventario, estacoes, nos_baus)

# O que dá pra fazer agora vem primeiro. A ordem só se refaz aqui: fabricando, nada muda de lugar embaixo do dedo.
func refazer() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		if c != faltam:
			c.queue_free()
	cartoes.clear()
	_vazio = Label.new()
	_vazio.text = "Nenhuma receita aqui."
	_lista.add_child(_vazio)
	_lista.add_child(faltam)
	somar()

# As que faltam na lista, no fim dela: conheceu uma receita fabricando, com a tela aberta.
func somar() -> void:
	var estacoes := _estacoes()
	var nos_baus := Despensa.contar(Despensa.baus(jogador))
	var conhecidas := Craft.visiveis(Jogo.receitas, _estacao)
	var ja := cartoes.map(func(c: CartaoReceita) -> String: return c.receita["id"])
	var agora: Array[CartaoReceita] = []
	var depois: Array[CartaoReceita] = []
	for r: Dictionary in Dados.receitas():
		if conhecidas.has(r["id"]) and not ja.has(r["id"]) and Mochila._tem_uso(r) and _bate_com_filtro(r):
			var c := CartaoReceita.new(r)
			c.pedido.connect(_fabricar.bind(c))
			(agora if Craft.motivo(r, jogador.inventario, estacoes, nos_baus) == "" else depois).append(c)
	for c: CartaoReceita in agora + depois:
		_lista.add_child(c)
		_lista.move_child(c, cartoes.size())
		cartoes.append(c)
	var n := Craft.visiveis(Descobertas.todas(), _estacao).size() - conhecidas.size()
	faltam.text = "%d receitas ainda vão aparecer, conforme você pega material novo" % n if n > 1 else "Uma receita ainda vai aparecer, com material novo"
	faltam.visible = n > 0 and _categoria == "Todos" and busca.text == ""
	atualizar()

func _fabricar(receita: Dictionary, cartao: CartaoReceita) -> void:
	var problema := jogador.interacao.fabricar(receita)
	if problema != "":
		cartao.parar()
		Eventos.aviso.emit(problema)

func _bate_com_filtro(r: Dictionary) -> bool:
	if _categoria != "Todos" and Mochila.categoria(r) != _categoria:
		return false
	var texto := Dados.nome(StringName(r["saida"])) + " " + String(r["desc"])
	for id: String in r["custo"]:
		texto += " " + Dados.nome(StringName(id))
	return busca.text == "" or texto.to_lower().contains(busca.text.to_lower())
