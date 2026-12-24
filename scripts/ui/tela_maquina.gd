extends CanvasLayer
class_name TelaMaquina
# O que tem dentro da máquina e a mochila, lado a lado. Clicar num item passa ele pro outro lado.

const AMARELO := Color("#ffd166")
const VERDE := Color("#8fd694")

var jogador: Jogador
var mochila: Array[Slot] = []
var dentro: Array[Slot] = []  # primeiro o que entra, depois o que sai
var a_mao := Button.new()     # fornalha: as receitas de sempre
var _estrutura: Estrutura
var _ids: Array[StringName] = []  # item de cada slot de `dentro`
var _titulo := Label.new()
var _estado := Label.new()
var _miolo := HBoxContainer.new()

func montar(dono: Jogador) -> void:
	jogador = dono
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var painel := PanelContainer.new()
	centro.add_child(painel)
	var folga := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		folga.add_theme_constant_override("margin_" + lado, 16)
	painel.add_child(folga)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	folga.add_child(coluna)
	var topo := HBoxContainer.new()
	_titulo.add_theme_font_size_override("font_size", 22)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	a_mao.text = "Fundir à mão"
	a_mao.focus_mode = Control.FOCUS_NONE
	a_mao.pressed.connect(func() -> void:
		fechar()
		Eventos.estacao_aberta.emit(StringName(_estrutura.dados()["estacao"])))
	topo.add_child(a_mao)
	var sair := Button.new()
	sair.text = "Fechar"
	sair.focus_mode = Control.FOCUS_NONE
	sair.pressed.connect(fechar)
	topo.add_child(sair)
	coluna.add_child(topo)
	_miolo.alignment = BoxContainer.ALIGNMENT_CENTER
	_miolo.add_theme_constant_override("separation", 14)
	coluna.add_child(_miolo)
	_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_estado)
	coluna.add_child(_rotulo("Sua mochila"))
	var grade := GridContainer.new()
	grade.columns = Inventario.BARRA * 2
	for i in Inventario.TAMANHO:
		var s := Slot.new(60)
		s.pressed.connect(_guardar.bind(i))
		mochila.append(s)
		grade.add_child(s)
	coluna.add_child(grade)
	Eventos.peca_aberta.connect(abrir)
	Eventos.inventario_mudou.connect(_atualizar)

func _rotulo(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.modulate.a = 0.65
	return l

func abrir(e: Estrutura) -> void:
	_estrutura = e
	_titulo.text = String(e.dados()["nome"]).capitalize()
	for c in _miolo.get_children():
		_miolo.remove_child(c)
		c.queue_free()
	dentro.clear()
	_ids.clear()
	if Jogo.fabrica.peca(e) is Bau:
		_montar_bau()
	else:
		_montar_lado("Entra", Maquina.lista(e.tipo, "entra"))
		var sai := Maquina.lista(e.tipo, "sai")
		if not sai.is_empty():
			var seta := _rotulo("→")
			seta.add_theme_font_size_override("font_size", 34)
			_miolo.add_child(seta)
			_montar_lado("Sai", sai)
	a_mao.visible = e.dados().has("estacao")
	visible = true
	Jogo.pausar(true)
	_atualizar()

func _montar_lado(titulo: String, ids: Array[StringName]) -> void:
	var coluna := VBoxContainer.new()
	coluna.add_child(_rotulo(titulo))
	var linha := HBoxContainer.new()
	for id in ids:
		var s := Slot.new(72)
		s.pressed.connect(_retirar.bind(id))
		dentro.append(s)
		_ids.append(id)
		linha.add_child(s)
	coluna.add_child(linha)
	_miolo.add_child(coluna)

func _montar_bau() -> void:
	var grade := GridContainer.new()
	grade.columns = Inventario.BARRA * 2
	for i in Inventario.TAMANHO:
		var s := Slot.new(60)
		s.pressed.connect(_retirar_do_bau.bind(i))
		dentro.append(s)
		grade.add_child(s)
	_miolo.add_child(grade)

func fechar() -> void:
	visible = false
	Jogo.pausar(false)

# Roda antes das outras telas: a mochila não abre por cima desta.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("inventario") or event.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		# espera a tecla deixar de ser "recém apertada", senão o jogador abre de novo no mesmo instante
		await get_tree().physics_frame
		await get_tree().physics_frame
		fechar()

func _guardar(i: int) -> void:
	var s: Variant = jogador.inventario.slots[i]
	if s != null:
		_avisar(jogador.interacao.guardar(_estrutura, s["id"], s["n"]))

func _retirar(id: StringName) -> void:
	if Jogo.fabrica.peca(_estrutura).conteudo().has(id):
		_avisar(jogador.interacao.retirar(_estrutura, id, Inventario.PILHA))

func _retirar_do_bau(i: int) -> void:
	var s: Variant = (Jogo.fabrica.peca(_estrutura) as Bau).slots.slots[i]
	if s != null:
		_avisar(jogador.interacao.retirar(_estrutura, s["id"], s["n"]))

func _avisar(problema: String) -> void:
	_atualizar()
	if problema != "":
		_dizer(problema, AMARELO)

func _dizer(texto: String, cor: Color) -> void:
	_estado.text = texto
	_estado.add_theme_color_override("font_color", cor)

func _atualizar() -> void:
	if not visible:
		return
	for i in mochila.size():
		mochila[i].mostrar(jogador.inventario.slots[i], false)
	if Jogo.fabrica.peca(_estrutura) is Bau:
		var bau: Bau = Jogo.fabrica.peca(_estrutura)
		for i in dentro.size():
			dentro[i].mostrar(bau.slots.slots[i], false)
		_dizer("Clique num item pra passar pro outro lado", Color(1, 1, 1, 0.65))
		return
	var m: Maquina = Jogo.fabrica.peca(_estrutura)
	var entram := Maquina.lista(m.tipo, "entra").size()
	for i in dentro.size():
		var n: int = (m.entrada if i < entram else m.saida).get(_ids[i], 0)
		dentro[i].mostrar({"id": _ids[i], "n": n} if n > 0 else null, i >= entram and n > 0, _ids[i])
	var parada := Jogo.fabrica.motivo(_estrutura)
	var andando := "Dando energia" if _estrutura.dados().has("fonte") else "Trabalhando"
	_dizer(parada if parada != "" else andando, AMARELO if parada != "" else VERDE)
