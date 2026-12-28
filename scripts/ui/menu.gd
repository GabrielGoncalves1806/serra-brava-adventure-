extends Control
class_name Menu
# Primeira tela: continuar, começar e escolher partida. Só aponta o arquivo; quem monta o jogo é a Principal.

const JOGO := "res://scenes/principal.tscn"
const LARGURA := 420

var opcoes := TelaOpcoes.new()
var capa := Capa.new()
var _inicio := VBoxContainer.new()
var _novo := VBoxContainer.new()
var _partidas := VBoxContainer.new()
var _lista := VBoxContainer.new()
var _nome := LineEdit.new()
var junto := TelaJunto.new()  # no meio da tela, e não na coluna
var _coluna := VBoxContainer.new()

func _ready() -> void:
	Opcoes.carregar()
	Estilo.aplicar()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.tempo = 0.0  # a música do menu é a de dia
	add_child(capa)
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margem.add_theme_constant_override("margin_left", 80)
	add_child(margem)
	var coluna := _coluna
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.custom_minimum_size.x = LARGURA
	coluna.add_theme_constant_override("separation", 26)
	margem.add_child(coluna)
	coluna.add_child(capa.logo)
	_montar_novo()
	_montar_partidas()
	opcoes.fechou.connect(_mostrar.bind(_inicio))
	for pagina: Control in [_inicio, _novo, _partidas, opcoes]:
		pagina.custom_minimum_size.x = maxf(pagina.custom_minimum_size.x, LARGURA)
		pagina.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # o logo é mais largo que os botões
		coluna.add_child(pagina)
	add_child(junto)
	junto.voltou.connect(_mostrar.bind(_inicio))
	junto.pronta.connect(_entrar)
	var musica := Musica.new()
	musica._falta = 1.0
	add_child(musica)
	add_child(Controle.new())
	_mostrar(_inicio)
	if Junto.recado != "":  # uma visita acabou sem ele pedir
		_jogar_junto(Junto.recado)
		Junto.recado = ""
	capa.abrir()

func _notification(oque: int) -> void:
	if Toque.voltou(oque):
		if junto.visible:
			junto.sair()
		elif _inicio.visible:
			get_tree().quit()
		else:
			_mostrar(_inicio)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _inicio.visible:
		if junto.visible:
			junto.sair()
		elif opcoes.visible:
			opcoes.fechar()
		else:
			_mostrar(_inicio)

func _jogar_junto(dizer := "") -> void:
	_mostrar(junto)
	junto.abrir(dizer)

func _mostrar(pagina: Control) -> void:
	_coluna.visible = pagina != junto
	for p: Control in [_inicio, _novo, _partidas, opcoes]:
		p.visible = p == pagina
	capa.encolher(pagina == opcoes)
	if pagina == _inicio:
		_montar_inicio()
	elif pagina == _partidas:
		_listar()
	elif pagina == _novo:
		_nome.text = "Ilha %d" % (Salvar.partidas().size() + 1)
		_nome.grab_focus()
		_nome.select_all()

func _montar_inicio() -> void:
	_esvaziar(_inicio)
	var boas := Salvar.partidas().filter(func(p: Dictionary) -> bool: return p["serve"])
	if not boas.is_empty():
		_inicio.add_child(botao("Continuar · %s, dia %d" % [boas[0]["nome"], boas[0]["dia"]], _jogar.bind(boas[0]["caminho"])))
	_inicio.add_child(botao("Novo mundo", _mostrar.bind(_novo)))
	if not Salvar.partidas().is_empty():
		_inicio.add_child(botao("Partidas", _mostrar.bind(_partidas)))
	_inicio.add_child(botao("Jogar com um amigo", _jogar_junto))
	_inicio.add_child(botao("Opções", _mostrar.bind(opcoes)))
	_inicio.add_child(botao("Sair", get_tree().quit))

func _montar_novo() -> void:
	_novo.add_child(Jornada.texto("Nome do mundo", 18, Jornada.AMARELO))
	_nome.max_length = 24
	_nome.custom_minimum_size.y = 44
	_nome.text_submitted.connect(func(_t: String) -> void: _criar())
	_novo.add_child(_nome)
	_novo.add_child(botao("Criar", _criar))
	_novo.add_child(botao("Voltar", _mostrar.bind(_inicio)))

func _montar_partidas() -> void:
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size.y = 330
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_lista)
	_partidas.add_child(rolagem)
	_partidas.add_child(botao("Voltar", _mostrar.bind(_inicio)))

func _listar() -> void:
	_esvaziar(_lista)
	for p: Dictionary in Salvar.partidas():
		var linha := HBoxContainer.new()
		var fuso: int = Time.get_time_zone_from_system()["bias"] * 60
		var quando := Time.get_datetime_dict_from_unix_time(int(p["quando"]) + fuso)
		var data := "%02d/%02d às %02d:%02d" % [quando["day"], quando["month"], quando["hour"], quando["minute"]]
		var jogar := botao("%s\nDia %d · %s" % [p["nome"], p["dia"], data], _jogar.bind(p["caminho"]))
		if not p["serve"]:
			jogar.text = "%s\nNão abre: arquivo quebrado, ou de quando a ilha era pequena" % p["caminho"].get_file()
			jogar.disabled = true
		jogar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(jogar)
		var apagar := botao("Apagar", Callable())
		apagar.custom_minimum_size.x = 92
		apagar.alignment = HORIZONTAL_ALIGNMENT_CENTER
		apagar.pressed.connect(func() -> void:
			if apagar.text == "Apagar":
				apagar.text = "Certeza?"
				return
			Salvar.apagar(p["caminho"])
			_mostrar(_partidas if not Salvar.partidas().is_empty() else _inicio))
		linha.add_child(apagar)
		_lista.add_child(linha)

func _criar() -> void:
	var nome := _nome.text.strip_edges()
	Salvar.comecar(nome if nome != "" else "Ilha sem nome", randi_range(1, 99999))
	_entrar()

func _jogar(caminho: String) -> void:
	if Salvar.abrir(caminho):
		_entrar()

# A tela de carregar fica na raiz, e quem a fecha é a Principal.
func _entrar() -> void:
	if Carregando.atual != null:  # dois toques no mesmo botão
		return
	Carregando.abrir(get_tree().root, Carregando.primeira_vez(), capa)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(JOGO)

static func botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.y = 72 if Toque.usando else 48
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # nas partidas, o arrasto do dedo rola a lista
	b.add_theme_font_size_override("font_size", 18)
	for estado: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var caixa := Jornada.caixa(estado in ["hover", "pressed", "focus"])
		caixa.content_margin_left = 16
		if estado == "focus":
			caixa.draw_center = false
		elif estado == "hover":
			caixa.bg_color = Color(0.2, 0.17, 0.13, 0.85)
		b.add_theme_stylebox_override(estado, caixa)
	if acao.is_valid():
		b.pressed.connect(acao)
	return b

func _esvaziar(no: Node) -> void:
	for c in no.get_children():
		no.remove_child(c)
		c.queue_free()
