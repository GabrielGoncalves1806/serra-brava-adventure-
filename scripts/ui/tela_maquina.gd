extends CanvasLayer
class_name TelaMaquina
# O que tem dentro da máquina ou do baú, e a mochila embaixo. O item vai preso no mouse; Shift+clique manda direto.

const VERDE := Color("#8fd694")

var jogador: Jogador
var mochila: Array[Slot] = []
var dentro: Array[Slot] = []  # primeiro o que entra, depois o que sai
var painel: PainelFornalha    # só com uma fornalha aberta
var braco: PainelDentro       # só com uma máquina de braço
var virar := Button.new()     # o kit elétrico, quando ele já existe pra essa pessoa
var _estrutura: Estrutura
var _ids: Array[StringName] = []  # item de cada slot de `dentro`
var _visto: Array = []            # o que a tela está mostrando, pra só refazer quando muda
var _titulo := Label.new()
var _estado := Label.new()
var _miolo := BoxContainer.new()
var _grade: GradeItens
var _tira: HBoxContainer  # só no dedo: os números do que ele pegou, no lugar do recado

func montar(dono: Jogador) -> void:
	jogador = dono
	layer = 3
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.gui_input.connect(_fora_do_painel)
	add_child(fundo)
	var placa := Tamanhos.placa(self)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	placa.add_child(coluna)
	var topo := HBoxContainer.new()
	_titulo.add_theme_font_size_override("font_size", 26)
	_titulo.add_theme_color_override("font_color", Estilo.OURO)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	virar.text = "Virar elétrica"
	virar.focus_mode = Control.FOCUS_NONE
	virar.pressed.connect(_eletrificar)
	topo.add_child(Tamanhos.botao(virar, 170.0))
	var sair := Button.new()
	sair.text = "Fechar"
	sair.focus_mode = Control.FOCUS_NONE
	sair.pressed.connect(fechar)
	topo.add_child(Tamanhos.botao(sair, 124.0))
	coluna.add_child(topo)
	_miolo.alignment = BoxContainer.ALIGNMENT_CENTER
	_miolo.add_theme_constant_override("separation", 14)
	var corpo: BoxContainer = coluna
	if Toque.usando:  # a altura é pouca: a mochila vai do lado, e o recado sobe
		corpo = BoxContainer.new()
		corpo.add_theme_constant_override("separation", 24)
		corpo.alignment = BoxContainer.ALIGNMENT_CENTER
		coluna.add_child(corpo)
		_miolo.vertical = true
		_titulo.size_flags_horizontal = Control.SIZE_FILL
		_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_estado.add_theme_font_size_override("font_size", Tamanhos.letra(15))
		topo.add_theme_constant_override("separation", 14)
		topo.add_child(_estado)
		topo.move_child(_estado, 1)
		_tira = HBoxContainer.new()
		_tira.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tira.add_theme_constant_override("separation", 14)
		topo.add_child(_tira)
		topo.move_child(_tira, 2)
	else:
		coluna.add_child(_estado)
	corpo.add_child(_miolo)
	corpo.move_child(_miolo, mini(1, corpo.get_child_count() - 1))
	_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grade = GradeItens.new(dono, Tamanhos.slot(56))
	_grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grade.rapido.connect(_mandar)
	mochila = _grade.slots
	corpo.add_child(_grade)
	if not Toque.usando:
		add_child(FichaDoItem.new(dono))
	add_child(ItemNoMouse.new(dono))
	Eventos.peca_aberta.connect(abrir)
	Eventos.inventario_mudou.connect(_atualizar)

func abrir(e: Estrutura) -> void:
	if Jogo.fabrica.peca(e) is Bau:
		jogador.interacao.abrir_bau(e)
	_estrutura = e
	_titulo.text = String(e.dados()["nome"]).capitalize()
	for c in _miolo.get_children():
		_miolo.remove_child(c)
		c.queue_free()
	dentro.clear()
	_ids.clear()
	painel = null
	braco = null
	if Jogo.fabrica.peca(e) is Bau:
		_montar_bau()
	elif e.tipo in Maquina.FORNALHAS:
		painel = PainelFornalha.new(Jogo.fabrica.peca(e))
		painel.mexeu.connect(_na_fornalha)
		_miolo.add_child(painel)
	elif PainelDentro.TITULO.has(e.tipo):
		braco = PainelDentro.new(e.tipo, Jogo.fabrica.peca(e))
		braco.mexeu.connect(_no_braco)
		dentro.assign(braco.slots)
		_miolo.add_child(braco)
	else:
		_montar_lado("Entra", Maquina.lista(e.tipo, "entra"))
		var sai := Maquina.lista(e.tipo, "sai")
		if not sai.is_empty():
			if not Toque.usando:
				var seta := Estilo.rotulo("→")
				seta.add_theme_font_size_override("font_size", 34)
				_miolo.add_child(seta)
			if e.tipo == "triturador":
				_miolo.add_child(Roleta.new(Jogo.fabrica.peca(e), e))
			_montar_lado("Sai", sai)
	virar.visible = e.tipo == "fornalha" and (Jogo.receitas.has("kit_eletrico") or jogador.inventario.contar(Estrutura.KIT) > 0)
	visible = true
	get_tree().set_group("so_jogando", "visible", false)
	Jogo.pausar(true)
	_atualizar()

func _eletrificar() -> void:
	var problema := jogador.interacao.melhorar(_estrutura)
	if problema == "":
		abrir(_estrutura)
	else:
		_avisar(problema)

func _montar_lado(titulo: String, ids: Array[StringName]) -> void:
	var coluna := VBoxContainer.new()
	coluna.add_child(Estilo.rotulo(titulo))
	var linha: Container = GridContainer.new() if Toque.usando else HBoxContainer.new()
	linha.set("columns", 3)
	for id in ids:
		var s := Slot.new(Tamanhos.slot(72), true)
		s.clicado.connect(_na_maquina.bind(id, titulo == "Entra"))
		dentro.append(s)
		_ids.append(id)
		linha.add_child(s)
	coluna.add_child(linha)
	_miolo.add_child(coluna)

func _montar_bau() -> void:
	var grade := GridContainer.new()
	grade.columns = Inventario.BARRA * (1 if Toque.usando else 2)
	for i in Inventario.TAMANHO:
		var s := Slot.new(Tamanhos.slot(56), true)
		s.clicado.connect(_no_bau.bind(i))
		dentro.append(s)
		grade.add_child(s)
	_miolo.add_child(grade)

# O mundo fica parado, mas a fábrica anda: dá pra esperar o lingote olhando.
func _process(dt: float) -> void:
	if not visible or Jogo.fabrica.peca(_estrutura) is Bau:
		return
	if get_tree().paused:
		Jogo.fabrica.passo(minf(dt, 0.1))
	if painel != null:
		painel.andar(Jogo.fabrica.energia.energizado(_estrutura))
	if _visto != _o_que_ha():
		_atualizar()

func _o_que_ha() -> Array:
	if braco != null:
		return [braco.tem(), _recado()]
	var m: Maquina = Jogo.fabrica.peca(_estrutura)
	return [m.entrada.duplicate(), m.combustivel.duplicate(), m.saida.duplicate(), _recado()]

func fechar() -> void:
	var sobra := jogador.inventario.devolver_preso()
	if not sobra.is_empty():
		Jogo.drops.soltar(sobra["id"], sobra["n"], jogador.corpo.position + Vector3.UP, Interacao.ATRASO_LARGADO)
	visible = false
	get_tree().set_group("so_jogando", "visible", true)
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

func _fora_do_painel(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		jogador.interacao.largar_do_mouse(clique.button_index == MOUSE_BUTTON_LEFT)

# Shift + clique na mochila.
func _mandar(i: int) -> void:
	var s: Variant = jogador.inventario.slots[i]
	if s == null:
		return
	if _estrutura.tipo == "filtro":
		_avisar(jogador.interacao.escolher(_estrutura, s["id"]))
	elif Jogo.fabrica.peca(_estrutura) is Bau:
		_avisar(jogador.interacao.mexer_no_bau(_estrutura, i, &"pro_bau"))
	else:
		_avisar(jogador.interacao.guardar(_estrutura, s["id"], s["n"], false, &"entra" if _estrutura.tipo == "fornalha_eletrica" else &""))

func _no_bau(direito: bool, com_shift: bool, i: int) -> void:
	_avisar(jogador.interacao.mexer_no_bau(_estrutura, i, &"pra_mochila" if com_shift else (&"direito" if direito else &"clique")))

func _na_fornalha(onde: StringName, id: StringName, direito: bool, com_shift: bool) -> void:
	var preso: Variant = jogador.inventario.preso
	var tem: int = (Jogo.fabrica.peca(_estrutura) as Maquina).lugar(onde).get(id, 0)
	if preso != null:
		_avisar("Aqui sai o que ficou pronto" if onde == &"sai" else jogador.interacao.guardar(_estrutura, preso["id"], 1 if direito else preso["n"], true, onde))
	elif tem > 0 and com_shift:
		_avisar(jogador.interacao.retirar(_estrutura, id, Inventario.PILHA, false, onde))
	elif tem > 0:
		_avisar(jogador.interacao.retirar(_estrutura, id, ceili(tem / 2.0) if direito else tem, true, onde))

func _no_braco(id: StringName, direito: bool, com_shift: bool) -> void:
	var preso: Variant = jogador.inventario.preso
	if _estrutura.tipo == "filtro":
		_avisar(jogador.interacao.escolher(_estrutura, preso["id"] if preso != null else &""))
	elif preso != null:
		_avisar(jogador.interacao.guardar(_estrutura, preso["id"], 1 if direito else preso["n"], true))
	elif id != &"":
		_avisar(jogador.interacao.retirar(_estrutura, id, Inventario.PILHA, not com_shift))

# Com item no mouse, põe (direito, um só). De mão vazia, pega (direito, metade).
func _na_maquina(direito: bool, com_shift: bool, id: StringName, entra: bool) -> void:
	var preso: Variant = jogador.inventario.preso
	var tem: int = Jogo.fabrica.peca(_estrutura).conteudo().get(id, 0)
	if preso != null:
		if entra:
			_avisar(jogador.interacao.guardar(_estrutura, preso["id"], 1 if direito else preso["n"], true))
	elif tem > 0 and com_shift:
		_avisar(jogador.interacao.retirar(_estrutura, id, Inventario.PILHA))
	elif tem > 0:
		_avisar(jogador.interacao.retirar(_estrutura, id, ceili(tem / 2.0) if direito else tem, true))

func _avisar(problema: String) -> void:
	_atualizar()
	if problema != "":
		_dizer(problema, Estilo.OURO)

func _dizer(texto: String, cor: Color) -> void:
	_estado.text = texto
	_estado.add_theme_color_override("font_color", cor)

func _atualizar() -> void:
	if not visible:
		return
	_grade.atualizar()
	_mostrar_tira()
	if Jogo.fabrica.peca(_estrutura) is Bau:
		var bau: Bau = Jogo.fabrica.peca(_estrutura)
		for i in dentro.size():
			dentro[i].mostrar(bau.slots.slots[i], false)
		_dizer("Toque pega e larga" if Toque.usando else "Shift+clique manda direto pro outro lado", Color(1, 1, 1, 0.65))
		return
	_visto = _o_que_ha()
	if braco != null:
		braco.atualizar()
		_dizer(_recado(), Estilo.OURO if Jogo.fabrica.motivo(_estrutura) != "" or _devagar() else VERDE)
		return
	var m: Maquina = Jogo.fabrica.peca(_estrutura)
	if painel != null:
		painel.atualizar()
	var entram := Maquina.lista(m.tipo, "entra").size()
	for i in dentro.size():
		var n: int = (m.entrada if i < entram else m.saida).get(_ids[i], 0)
		dentro[i].mostrar({"id": _ids[i], "n": n} if n > 0 else null, i >= entram and n > 0, _ids[i])
	_dizer(_recado(), Estilo.OURO if Jogo.fabrica.motivo(_estrutura) != "" or _devagar() else VERDE)

# No dedo não há onde abrir a ficha sem tapar os slots: ela vira uma linha no alto.
func _mostrar_tira() -> void:
	if _tira == null:
		return
	for c in _tira.get_children():
		_tira.remove_child(c)
		c.queue_free()
	var preso: Variant = jogador.inventario.preso
	var numeros := FichaDoItem.tira(preso["id"], jogador) if preso != null else null
	_tira.visible = numeros != null
	_estado.visible = numeros == null
	if numeros == null:
		return
	var nome := Jornada.texto(Dados.nome(preso["id"]), Tamanhos.letra(16), Estilo.OURO)
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tira.add_child(nome)
	numeros.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numeros.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tira.add_child(numeros)

# O estado dela e, em quem é de rede, quanto usa ou dá e a conta de todos.
func _recado() -> String:
	var rede := Jogo.fabrica.energia.rede(_estrutura)
	if rede == null or rede.gera == 0:
		return _estado_dela()
	var dela := "dá %d" % _estrutura.forca() if _estrutura.dados().has("fonte") else "usa %d" % _estrutura.gasto()
	var estado := "Falta força: anda a %d%%" % rede.por_cento() if _devagar() else _estado_dela()
	return "%s · %s · %s" % [estado, dela, rede.conta()]

# Trabalhando, mas sem força pra andar cheia.
func _devagar() -> bool:
	var rede := Jogo.fabrica.energia.rede(_estrutura)
	return rede != null and rede.falta() and _estrutura.gasto() > 0 and Jogo.fabrica.motivo(_estrutura) == ""

func _estado_dela() -> String:
	var parada := Jogo.fabrica.motivo(_estrutura)
	if parada != "":
		return parada
	if painel != null:
		return "Fazendo " + Dados.nome((Jogo.fabrica.peca(_estrutura) as Maquina).fazendo()).to_lower()
	return "Dando energia" if _estrutura.dados().has("fonte") else "Trabalhando"
