extends PanelContainer
class_name PainelObjetivo
# Canto de cima, à direita: o que fazer agora. Recolhido, é uma linha com o passo e o material que falta. Quando um passo se cumpre ele abre, mostra todos e recolhe sozinho.
# Quando um nó acaba, comemora: o que ganhou, o caminho que abriu e o que vem agora.

const FESTA_S := 6.0
const ABERTO_S := 8.0
const LARGURA := 290.0
const COMO := "Aba %s · {jornada} mostra como se faz"
const PEGUE := "Pegue na Jornada: {jornada}"
const PEGUE_NO_DEDO := "Pegue na Jornada, na mochila"
const COMO_NO_DEDO := "Aba %s, na Jornada da mochila"

var na_luta := false     # no celular, o alto da tela é da BarraDeLuta
var _coluna := VBoxContainer.new()
var _festa := 0.0
var _festejados: Array = []  # os que acabaram e ainda estão na festa
var _aberto := true
var _recolhe_em := 0.0  # 0 = fica como está
var _visto := ""        # nó e passos feitos que já foram mostrados
var _mostra := ""       # o que está escrito agora: só se refaz quando muda
var _mudou := true
var _no_controle := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16
	offset_top = 14
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coluna)
	Eventos.jornada_mudou.connect(func() -> void: _mudou = true)
	Eventos.inventario_mudou.connect(func() -> void: _mudou = true)
	Eventos.teclas_mudaram.connect(_reescrever)
	Eventos.objetivo_concluido.connect(_comemorar)
	_refazer()

func _process(dt: float) -> void:
	visible = not Jogo.pausado and not na_luta
	if not visible:
		return
	if _festa > 0:
		_festa -= dt
		if _festa <= 0:
			_festejados.clear()
			_reescrever()
	elif _recolhe_em > 0:
		_recolhe_em -= dt
		if _recolhe_em <= 0:
			_aberto = false
			_mudou = true
	if _no_controle != Controle.usando:  # o quadro diz a tecla, ou o botão
		_no_controle = Controle.usando
		_reescrever()
	if _mudou:
		_refazer()
	var cabe := get_combined_minimum_size()
	if size != cabe:  # do tamanho do conteúdo, preso no canto direito: sozinho o Godot só cresce, não encolhe
		offset_left = offset_right - cabe.x
		offset_bottom = offset_top + cabe.y
	pivot_offset.x = cabe.x

func _reescrever() -> void:
	_mostra = ""
	_mudou = true

# No dedo: abre e fica aberto até tocar de novo.
func alternar() -> void:
	if _festa > 0:
		return
	_recolhe_em = 0.0
	_aberto = not _aberto
	_refazer()

func _limpar(destaque: bool) -> void:
	for c in _coluna.get_children():
		_coluna.remove_child(c)
		c.queue_free()
	var caixa := Jornada.caixa(destaque)
	if not destaque:  # a beirada é da cor da aba da quest
		caixa.border_color = Color(Caminhos.RAMOS[Jogo.progressao.atual()["ramo"]]["cor"], 0.75)
	add_theme_stylebox_override("panel", caixa)
	custom_minimum_size.x = LARGURA if _aberto or destaque else 0.0

func _refazer() -> void:
	_mudou = false
	if _festa > 0 or Jogo.progressao == null:
		return
	var n := Jogo.progressao.atual()
	var passo := Jogo.progressao.passo_de_agora(n)
	var feitos := range(n["passos"].size()).filter(func(i: int) -> bool: return Jogo.progressao.passo_feito(n["id"], i)).size()
	var marca := "%s %d" % [n["id"], feitos]
	if marca != _visto:
		_visto = marca
		_aberto = true
		_recolhe_em = ABERTO_S
	var receita := Jogo.progressao.receita_de_agora(n)
	var custo := Progressao.leva(receita)
	var tem := custo.keys().map(func(id: String) -> int: return mini(Jogo.inventario.contar(StringName(id)), int(custo[id])))
	var agora := "%s %s %s %s %s" % [marca, _aberto, tem, Jogo.progressao.quanto(n["id"], passo), Jogo.progressao.esperam().is_empty()]
	if agora == _mostra:
		return
	_mostra = agora
	_limpar(false)
	if _aberto:
		_inteiro(n)
	else:
		_numa_linha(n, passo, receita)
	_medir()

# Texto que quebra linha só sabe a altura depois de ter largura: sem isto o quadro pisca enorme cada vez que se refaz.
func _medir() -> void:
	for l: Label in _coluna.find_children("*", "Label", true, false):
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			l.size.x = LARGURA - 60.0
			l.custom_minimum_size.x = LARGURA - 60.0  # e isto faz ele medir de novo

func _inteiro(n: Dictionary) -> void:
	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(FichaDoNo._figura(n["icone"], 24))
	topo.add_child(Jornada.texto(n["nome"], 16, Caminhos.RAMOS[n["ramo"]]["cor"]))
	_embrulho(topo)
	_coluna.add_child(topo)
	for i in n["passos"].size():
		_coluna.add_child(Jornada.passo(Jornada.com_conta(n, i), Jogo.progressao.passo_feito(n["id"], i)))
	var falta := Jornada.materiais(n, 22, 15)
	if falta != null:
		_coluna.add_child(falta)
	var ramo: Dictionary = Caminhos.RAMOS[n["ramo"]]
	_coluna.add_child(Jornada.texto((COMO_NO_DEDO if Toque.usando else Teclas.dizer(COMO)) % ramo["nome"], 12, Color(ramo["cor"], 0.8)))

# O passo de agora e o primeiro material que falta, com quanto já tem.
func _numa_linha(n: Dictionary, passo: int, receita: Dictionary) -> void:
	var custo := Progressao.leva(receita)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 10)
	linha.add_child(FichaDoNo._figura(n["icone"], 22))
	linha.add_child(_solto(Jornada.com_conta(n, passo) if receita.is_empty() else Jogo.progressao.ordem_de_agora(n), Caminhos.RAMOS[n["ramo"]]["cor"]))
	for id: String in custo:
		var tem := Jogo.inventario.contar(StringName(id))
		if tem < int(custo[id]):
			linha.add_child(Jornada._item(id, "%d/%d" % [tem, custo[id]], 20, 15, Color.WHITE))
			break
	if not custo.is_empty() and linha.get_child_count() == 2:
		linha.add_child(_solto("já dá pra fazer" + Jornada.NA_MESA[receita["estacao"]], Jornada.VERDE))
	_embrulho(linha)
	_coluna.add_child(linha)

# Tem prêmio esperando na Jornada.
func _embrulho(linha: Control) -> void:
	if not Jogo.progressao.esperam().is_empty():
		linha.add_child(Embrulho.new())

func _solto(oque: String, cor: Color) -> Label:
	var l := Jornada.texto(oque, 15, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _comemorar(id: String) -> void:
	_festa = FESTA_S
	_festejados.append(id)
	_limpar(true)
	_coluna.add_child(Jornada.texto("Feito!", 19, Jornada.VERDE))
	var ganhou := {}
	for feito: String in _festejados:
		for item: String in Caminhos.no(feito)["recompensa"]:
			ganhou[item] = ganhou.get(item, 0) + int(Caminhos.no(feito)["recompensa"][item])
	var nomes := _festejados.map(func(feito: String) -> String: return Caminhos.no(feito)["nome"])
	for nome: String in nomes.slice(-2):  # vários de uma vez: a festa não pode cobrir os botões
		_coluna.add_child(Jornada.texto(nome, 16, Color.WHITE))
	if nomes.size() > 2:
		_coluna.add_child(Jornada.texto("e mais %d" % (nomes.size() - 2), 14, Estilo.FRACO))
	_coluna.add_child(Jornada.premio(ganhou, 24, 15) if ganhou.size() < 4 else Jornada.texto("Os prêmios te esperam", 15, Color.WHITE))
	_coluna.add_child(Jornada.texto(PEGUE_NO_DEDO if Toque.usando else Teclas.dizer(PEGUE), 14, Estilo.OURO))
	var ramos := _abriram()
	if not ramos.is_empty():
		var nome_dos := ramos.map(func(r: String) -> String: return Caminhos.RAMOS[r]["nome"])
		_coluna.add_child(Jornada.texto(("Caminho novo: " if ramos.size() == 1 else "Caminhos novos: ") + ", ".join(nome_dos), 15, Caminhos.RAMOS[ramos[0]]["cor"]))
	if Jogo.progressao != null:
		_coluna.add_child(Jornada.texto("Agora: " + Jogo.progressao.atual()["nome"], 14, Estilo.FRACO))
	_medir()
	if is_inside_tree():
		modulate = Color(2.2, 2.2, 1.6)
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.6)

# Os ramos que não se viam antes destes.
func _abriram() -> Array:
	var antes := Jogo.concluidos.filter(func(id: String) -> bool: return not _festejados.has(id))
	return Caminhos.RAMOS.keys().filter(func(r: String) -> bool: return Caminhos.ramo_a_vista(r, Jogo.concluidos) and not Caminhos.ramo_a_vista(r, antes))
