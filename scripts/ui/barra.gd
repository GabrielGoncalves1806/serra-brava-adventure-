extends CanvasLayer
class_name Barra
# O que fica sempre na tela: mira, barra rápida, aviso do E e mensagens.

const ACAO := "{interagir} · "  # antes do que o balão oferece

var jogador: Jogador
var slots: Array[Slot] = []
var segunda := Slot.new(56)  # do lado da barra, só quando tem alguma coisa
var acao := Button.new()
var painel := PainelObjetivo.new()
var luta: BarraDeLuta
var minimapa: Minimapa  # no celular ele é um botão do Toque
var mensagem := Label.new()
var _na_mao := Label.new()  # o nome do item que acabou de ir pra mão
var _mao: StringName = &""
var _nome_some_em := 0.0
var _mira := Label.new()
var _vida := ProgressBar.new()
var _dia := Label.new()
var _barra_vida := Medidor.new(Dados.icone(&"ui_vida"), Color("#ee4b5e"))
var _barra_fome := Medidor.new(Dados.icone(&"assada"), Color("#f5a03a"))
var _barra_folego := Medidor.new(Dados.icone(&"ui_folego"), Color("#5fcf74"))
var _barra_calor := Medidor.new(Dados.icone(&"ui_calor"), Color("#ff8a3c"))  # só aparece no frio
var _prato: PratoNaTela
var _males: MalesNaTela
var _gelo := ColorRect.new()
var _some_em := 0.0
var _dor := ColorRect.new()

func montar(dono: Jogador) -> void:
	jogador = dono
	var briga := LutaNaTela.new(dono)  # antes de tudo: a barra e os botões ficam por cima dela
	briga.add_to_group("so_jogando")
	add_child(briga)
	_dor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dor.color = Color(0.85, 0.05, 0.08, 0.0)
	_dor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dor)
	Eventos.ferido.connect(func(dano: float) -> void: _dor.color.a = clampf(dano * 0.05, 0.15, 0.45))
	_gelo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gelo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gelo.material = ShaderMaterial.new()
	_gelo.material.shader = load("res://scripts/ui/gelo.gdshader")
	add_child(_gelo)
	_mira.text = "+"
	_mira.add_theme_font_size_override("font_size", 26)
	_vida.custom_minimum_size = Vector2(120, 8)
	_vida.show_percentage = false
	_vida.max_value = 1.0
	_vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Medidor.pintar(_vida, Color("#ffd166"))
	acao.focus_mode = Control.FOCUS_NONE
	acao.pressed.connect(func() -> void: jogador.interacao.interagir())
	var lado := Tamanhos.da_barra(dono.get_viewport().get_visible_rect().size) if Toque.usando else 64  # o dedo é mais gordo que o mouse
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	for i in Inventario.BARRA:
		var s := Slot.new(lado)
		if not Toque.usando:
			s.numerar(i + 1)
		s.pressed.connect(jogador.selecionar.bind(i))
		slots.append(s)
		linha.add_child(s)
	var moldura := PanelContainer.new()
	var placa := Estilo.placa()
	placa.set_content_margin_all(7)
	moldura.add_theme_stylebox_override("panel", placa)
	moldura.add_child(linha)
	segunda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var canto := MarginContainer.new()
	canto.add_child(segunda)
	Estilo.contorno(mensagem)
	var fundo := Estilo.caixa(Color("#2a1c12d0"), Color.TRANSPARENT, 0, 8)  # em cima de areia ou neve, letra solta não se lê
	fundo.content_margin_left = 12
	fundo.content_margin_right = 12
	fundo.content_margin_top = 4
	fundo.content_margin_bottom = 4
	mensagem.add_theme_stylebox_override("normal", fundo)
	Estilo.contorno(_na_mao)
	_na_mao.add_theme_font_size_override("font_size", 18)
	for no: Control in [moldura, canto, _na_mao]:  # com uma tela aberta, a barra já está nela
		no.add_to_group("so_jogando")
	var anel := MiraDoArco.new(dono)
	anel.add_to_group("so_jogando")
	add_child(anel)
	_por(_mira, Control.PRESET_CENTER, 0)
	_por(_vida, Control.PRESET_CENTER, 34)
	_por(acao, Control.PRESET_CENTER, 70)
	_por(LinhaDaRede.new(dono), Control.PRESET_CENTER, 104)
	_por(mensagem, Control.PRESET_CENTER_BOTTOM, -72 - lado)
	_por(_na_mao, Control.PRESET_CENTER_BOTTOM, -42 - lado)
	_por(moldura, Control.PRESET_CENTER_BOTTOM, -16)
	_por(canto, Control.PRESET_CENTER_BOTTOM, -23)
	canto.offset_left = -(lado + 6) * Inventario.BARRA / 2.0 - 44.0
	canto.offset_right = canto.offset_left
	var recuo := Toque.recuo() - 16.0 if Toque.usando else 0.0
	_dia.position = Vector2(16 + recuo, 10)
	Estilo.contorno(_dia)
	add_child(_dia)
	_barra_folego.max_value = jogador.estamina_max
	var y := 46
	for m: Medidor in [_barra_vida, _barra_fome, _barra_folego, _barra_calor]:
		m.position = Vector2(48 + recuo, y)
		y += 30
		add_child(m)
	_barra_fome.marcar(Status.FOME_CHEIA / _barra_fome.max_value)
	_prato = PratoNaTela.new(jogador.status)
	add_child(_prato)
	_males = MalesNaTela.new(jogador.status.males)
	_males.position = _barra_vida.position + Vector2(200, (18.0 - MalesNaTela.LADO) / 2.0)
	add_child(_males)
	add_child(painel)
	if Toque.usando:
		painel.scale = Vector2.ONE * 1.25
		for m: Medidor in [_barra_vida, _barra_fome, _barra_calor]:
			m.scale = Vector2.ONE * 1.15
		_barra_folego.visible = false  # está em volta do direcional
		_prato.scale = Vector2.ONE * 1.15
		_males.scale = Vector2.ONE * 1.3  # menor que isto não se lê no celular
		_males.position = _barra_vida.position + Vector2(232, (18.0 * 1.15 - MalesNaTela.LADO * 1.3) / 2.0)
		_barra_calor.position.y = _barra_folego.position.y
		painel.offset_right = -recuo - 200.0  # os botões de câmera e pausa ficam no canto
	else:
		minimapa = Minimapa.new(jogador)
		add_child(minimapa)
	var dicas := Dicas.new(jogador)
	dicas.quadro = painel
	add_child(dicas)
	luta = BarraDeLuta.new(jogador)
	luta.visibility_changed.connect(func() -> void:  # na luta, o alto da tela é dela
		dicas.offset_top = (140.0 if Toque.usando else 80.0) if luta.visible else Dicas.NO_ALTO
		dicas.lutando = luta.visible
		painel.na_luta = luta.visible and Toque.usando)
	add_child(luta)
	Eventos.inventario_mudou.connect(atualizar)
	Eventos.aviso.connect(avisar)
	atualizar()

func _por(no: Control, ancora: Control.LayoutPreset, y: float) -> void:
	add_child(no)
	no.set_anchors_preset(ancora)
	no.grow_horizontal = Control.GROW_DIRECTION_BOTH
	no.grow_vertical = Control.GROW_DIRECTION_BEGIN if ancora == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BOTH
	no.offset_top = y
	no.offset_bottom = y

func atualizar() -> void:
	for i in slots.size():
		slots[i].mostrar(jogador.inventario.slots[i], i == jogador.selecionado)
		if Arco.e_arco(slots[i].item):
			slots[i].contar(jogador.arco.quantas())
	segunda.mostrar({"id": ChamaViva.ITEM, "n": 1} if jogador.chama.acesa() else jogador.inventario.slots[Inventario.SEGUNDA], false)
	segunda.visible = jogador.segunda() != &""
	if jogador.mao() != _mao:
		_mao = jogador.mao()
		_na_mao.text = "" if _mao == &"" else Dados.nome(_mao)
		_na_mao.modulate = Saque.cor(_mao, Color.WHITE)
		_nome_some_em = 1.8

func avisar(texto: String) -> void:
	mensagem.text = texto
	_some_em = maxf(2.5, texto.length() * 0.055)  # frase comprida fica o tempo de ler

func _process(dt: float) -> void:
	_some_em -= dt
	_dor.color.a = move_toward(_dor.color.a, 0.0, dt * 0.9)
	_dor.visible = _dor.color.a > 0.0  # cobre a tela toda: invisível também custa
	mensagem.visible = _some_em > 0
	_nome_some_em -= dt
	_na_mao.modulate.a = clampf(_nome_some_em * 2.0, 0.0, 1.0)
	var no := jogador.interacao.alvo()
	acao.visible = no != null
	if no != null:
		acao.text = ("" if Toque.usando else Teclas.dizer(ACAO)) + no.texto_acao()
	var vida := jogador.acoes.vida_restante(jogador.alvo)
	_vida.visible = vida < 1.0 and not jogador.alvo.has("bicho")  # a dele fica em cima dele (LutaNaTela), e a do grandão no alto da tela
	_vida.value = vida
	if Toque.apontando:  # sem a cruz, a barrinha vai pra cima do dedo
		_vida.global_position = Toque.mira + Vector2(-_vida.size.x / 2.0, -90)
	elif Toque.usando:
		_vida.position = (get_viewport().get_visible_rect().size - _vida.size) / 2.0 + Vector2(0, 34)
	_mira.visible = not Toque.direto()
	if minimapa != null:  # canto de cima, à direita, com o objetivo embaixo
		minimapa.position = Vector2(get_viewport().get_visible_rect().size.x - minimapa.size.x - 16.0, 14.0)
		painel.offset_top = 14.0 + (minimapa.size.y + 10.0 if Opcoes.pegar("minimapa") else 0.0)
	_dia.text = "Dia %d · %s" % [Relogio.dia(), Relogio.periodo()]
	for s in slots:
		s.esperar(jogador.status.falta_da(s.item))
	_barra_vida.value = jogador.status.vida
	_barra_fome.value = jogador.status.fome
	_barra_folego.max_value = jogador.estamina_max
	_barra_folego.value = jogador.estamina
	var calor := jogador.status.calor
	_barra_calor.value = calor
	_barra_calor.visible = calor < 99.5 or Frio.aqui(jogador.corpo.position)
	_prato.position = _barra_calor.position
	if _barra_calor.visible:  # no dedo, embaixo já é o minimapa: vai pro lado
		_prato.position += Vector2(_barra_calor.size.x * 1.15 + (110.0 if _males.visible else 50.0), 0) if Toque.usando else Vector2(0, 30)
	_gelo.visible = calor < 55.0
	_gelo.material.set_shader_parameter("quanto", clampf((55.0 - calor) / 55.0, 0.0, 1.0))
