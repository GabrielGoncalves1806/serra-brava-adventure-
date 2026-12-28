extends PanelContainer
class_name TelaOpcoes
# Usada na pausa e no menu, em quatro abas. Cada mudança vale na hora; guarda ao sair.

signal fechou
signal arrumar  # os botões do celular

enum {SOM, VIDEO, JOGO, CONTROLES}
const ABAS := ["Som", "Vídeo", "Jogo", "Controles"]
# chave, nome, mínimo, máximo, passo, como mostrar o número
const BARRAS := {
	"geral": ["Volume geral", 0.0, 1.0, 0.05, "%d%%"],
	"efeitos": ["Efeitos", 0.0, 1.0, 0.05, "%d%%"],
	"musica": ["Música", 0.0, 1.0, 0.05, "%d%%"],
	"sensibilidade": ["Sensibilidade", 0.2, 3.0, 0.1, "%d%%"],
	"campo_visao": ["Campo de visão", 50.0, 100.0, 1.0, "%d°"],
}
const FOLGA := 24.0            # da tela até o painel, em cima e embaixo
const TITULO_DO_MENU := 109.0  # o nome do jogo em cima
const TOQUES := ["Botões e cruz (split)", "Direto na tela (touch)"]
const MODOS_DAS_PARTICULAS := ["Completos", "Reduzidos"]

static var ultima := SOM  # a aba em que a pessoa estava, até fechar o jogo

var atual := SOM
var abas := AbasDasOpcoes.new(ABAS)
var grades: Array[GridContainer] = []
var controles: TelaControles  # no lugar das opções enquanto está aberta; no celular não tem
var avancado: TelaVideo  # idem
var _qualidade := Button.new()
var _coluna := VBoxContainer.new()
var _pagina := PanelContainer.new()
var _rolagem := ScrollContainer.new()  # numa janela baixa nem tudo cabe
var _grade: GridContainer  # a que está sendo montada
var _medir := Button.new()
var _arrumar: Button  # só no celular
var _onde_arruma: Label  # fora da partida, no lugar dele

func _init() -> void:
	custom_minimum_size.x = 780 if Toque.usando else 620
	add_theme_stylebox_override("panel", Estilo.painel(14 if Toque.usando else 20))
	_coluna.add_theme_constant_override("separation", 14)
	add_child(_coluna)
	if not Toque.usando:  # no celular as abas já dizem o que é, e a altura é pouca
		var titulo := Estilo.titulo("Opções")
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_coluna.add_child(titulo)
	var pasta := VBoxContainer.new()
	pasta.add_theme_constant_override("separation", 0)
	_coluna.add_child(pasta)
	abas.escolheu.connect(mostrar)
	pasta.add_child(abas)
	pasta.add_child(_pagina)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pagina.add_child(_rolagem)
	var paginas := VBoxContainer.new()
	paginas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(paginas)
	for i in ABAS.size():
		_grade = GridContainer.new()
		_grade.columns = 3
		_grade.add_theme_constant_override("h_separation", 14)
		_grade.add_theme_constant_override("v_separation", 7)
		paginas.add_child(_grade)
		grades.append(_grade)
		[_montar_som, _montar_video, _montar_jogo, _montar_controles][i].call()
		for no in _grade.get_children():
			if no is BaseButton:
				no.mouse_filter = Control.MOUSE_FILTER_PASS  # o arrasto do dedo passa pra lista
				Tamanhos.botao(no, 120.0)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 10)
	_coluna.add_child(pe)
	_medir.text = "Medir desempenho (uns 35 s)"
	_medir.pressed.connect(func() -> void: get_tree().call_group("desempenho", "medir"))
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.pressed.connect(fechar)
	for b: Button in [_medir, voltar]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pe.add_child(Tamanhos.botao(b))
	visibility_changed.connect(func() -> void:
		if visible:
			_voltar_do_aparte()
			mostrar(ultima))
	mostrar(ultima)

func _montar_som() -> void:
	for chave: String in ["geral", "efeitos", "musica"]:
		_barra(chave)

func _montar_video() -> void:
	_nome("Qualidade")
	_qualidade.pressed.connect(func() -> void:  # mexida, a primeira apertada volta ao nível
		Qualidade.escolher(Qualidade.nivel() if Qualidade.personalizada() else (Qualidade.nivel() + 1) % Qualidade.NOMES.size())
		_mostrar_qualidade()
		Eventos.qualidade_mudou.emit())
	_grade.add_child(_qualidade)
	_mostrar_qualidade()
	var mais := Button.new()
	mais.text = "Avançado"
	mais.pressed.connect(_abrir_avancado)
	_grade.add_child(mais)
	_nome("Fogo e partículas")
	var fogo := Button.new()
	fogo.text = MODOS_DAS_PARTICULAS[int(Particulas.reduzidos())]
	fogo.pressed.connect(func() -> void:
		Opcoes.mudar(Particulas.CHAVE, not Particulas.reduzidos())
		fogo.text = MODOS_DAS_PARTICULAS[int(Particulas.reduzidos())])
	_grade.add_child(fogo)
	_texto("")
	_barra("campo_visao")
	_chave("Quadros por segundo", "mostrar_fps")

func _montar_jogo() -> void:
	_chave("Dicas na tela", "dicas")
	_chave("Minimapa", "minimapa")
	_chave("Número do golpe", "numero_do_golpe")
	_chave("Câmera inclina ao rolar", "inclina_camera")

func _montar_controles() -> void:
	_barra("sensibilidade")
	_chave("Inverter Y", "inverter_y")
	if not Toque.usando:
		_nome("Controles")
		var mapear := Button.new()
		mapear.text = "Ver e trocar"
		mapear.pressed.connect(_abrir_controles)
		_grade.add_child(mapear)
		_texto("")
		return
	_nome("Toque")
	var toque := Button.new()
	toque.text = TOQUES[int(Toque.direto())]
	toque.pressed.connect(func() -> void:
		Opcoes.mudar("modo_toque", int(not Toque.direto()))
		toque.text = TOQUES[int(Toque.direto())])
	_grade.add_child(toque)
	_arrumar = Button.new()
	_grade.add_child(_arrumar)
	_arrumar.text = "Arrumar"
	_arrumar.pressed.connect(func() -> void: arrumar.emit())
	_texto("")
	_onde_arruma = _texto("Os botões se arrumam\ndentro da partida, na Pausa.")  # quebra na mão: texto que quebra sozinho, numa aba escondida, pede a altura de uma letra por linha
	_onde_arruma.add_theme_font_size_override("font_size", Tamanhos.letra(15))
	_onde_arruma.add_theme_color_override("font_color", Estilo.FRACO)
	_texto("")

func _mostrar_qualidade() -> void:
	_qualidade.text = "Personalizada" if Qualidade.personalizada() else Qualidade.NOMES[Qualidade.nivel()]

func mostrar(aba: int) -> void:
	atual = aba
	ultima = aba
	for i in grades.size():
		grades[i].visible = i == aba
	_rolagem.scroll_vertical = 0
	abas.mostrar(aba)
	_pagina.add_theme_stylebox_override("panel", AbasDasOpcoes.folha(aba))
	_medir.visible = aba == VIDEO and Jogo.jogador != null  # no menu não tem ilha pra medir

# No controle, os botões de trocar de item trocam de aba; no teclado, os números da barra, como na Jornada.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _coluna.visible:
		return
	var pra := int(event.is_action_pressed("item_depois")) - int(event.is_action_pressed("item_antes"))
	var qual := range(ABAS.size()).find_custom(func(i: int) -> bool: return event is InputEventKey and Teclas.apertou(self, event, "barra_%d" % (i + 1)))
	if pra != 0:
		qual = posmod(atual + pra, ABAS.size())
	if qual >= 0:
		mostrar(qual)
		get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	var na_partida := Jogo.jogador != null
	_medir.visible = atual == VIDEO and na_partida
	if _arrumar != null:  # sem partida não há botão pra arrumar; o lugar na grade fica, e a linha de baixo diz onde se arruma
		_arrumar.modulate.a = float(na_partida)
		_arrumar.disabled = not na_partida
		var grade := _onde_arruma.get_parent()
		for i in range(_onde_arruma.get_index() - 1, _onde_arruma.get_index() + 2):
			(grade.get_child(i) as Control).visible = not na_partida
	# a altura é a da aba mais cheia, pro painel não pular de tamanho na troca
	var maior := 0.0
	for g in grades:
		maior = maxf(maior, g.get_combined_minimum_size().y)
	var resto := get_combined_minimum_size().y - _rolagem.get_combined_minimum_size().y
	var sobra := get_viewport_rect().size.y - resto - FOLGA - (0.0 if na_partida else TITULO_DO_MENU)
	_rolagem.custom_minimum_size.y = minf(maior, sobra)

func _abrir_controles() -> void:
	if controles == null:
		controles = TelaControles.new()
		controles.fechou.connect(func() -> void: _coluna.visible = true)
		add_child(controles)
	else:
		controles.mostrar(Controle.usando)
	_coluna.visible = false
	controles.visible = true

func _abrir_avancado() -> void:
	if avancado == null:
		avancado = TelaVideo.new()
		avancado.fechou.connect(func() -> void:
			_coluna.visible = true
			_mostrar_qualidade())
		add_child(avancado)
	avancado.mostrar()
	_coluna.visible = false

func _voltar_do_aparte() -> void:
	for aparte: Control in [controles, avancado]:
		if aparte != null:
			aparte.visible = false
	_coluna.visible = true
	_mostrar_qualidade()

# De uma tela à parte volta pras opções; das opções, pra quem as abriu.
func fechar() -> void:
	if controles != null and controles.visible:
		controles.fechar()
		return
	if avancado != null and avancado.visible:
		avancado.fechar()
		return
	Opcoes.guardar()
	visible = false
	fechou.emit()

func _chave(nome: String, chave: String) -> void:
	_nome(nome)
	var c := CheckButton.new()
	c.button_pressed = Opcoes.pegar(chave)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.toggled.connect(func(ligado: bool) -> void: Opcoes.mudar(chave, ligado))
	_grade.add_child(c)
	_texto("")

func _barra(chave: String) -> void:
	var b: Array = BARRAS[chave]
	_nome(b[0])
	var barra := BarraQueRola.new()
	barra.min_value = b[1]
	barra.max_value = b[2]
	barra.step = b[3]
	barra.value = Opcoes.pegar(chave)
	barra.custom_minimum_size = Vector2(220, 64 if Toque.usando else 0)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_grade.add_child(barra)
	var numero := _texto("")
	numero.custom_minimum_size.x = 52
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var mostrar_numero := func(v: float) -> void: numero.text = b[4] % roundi(v * 100.0 if b[2] <= 3.0 else v)
	mostrar_numero.call(barra.value)
	barra.value_changed.connect(func(v: float) -> void:
		Opcoes.mudar(chave, v)
		mostrar_numero.call(v)
		if chave == "campo_visao" and Jogo.jogador != null:
			Jogo.jogador.camera_rig.ajustar_lente())

# O nome de uma opção: todos da mesma largura, pra as colunas não andarem de uma aba pra outra.
func _nome(oque: String) -> void:
	_texto(oque).custom_minimum_size.x = 250 if Toque.usando else 190

func _texto(oque: String) -> Label:
	var l := Label.new()
	l.text = oque
	l.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	_grade.add_child(l)
	return l
