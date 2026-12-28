extends HBoxContainer
class_name PainelFornalha
# Fundir em cima, Fogo embaixo e Pronto do lado, com a seta e a chama no meio. Só mostra e avisa o toque; quem mexe é a tela.

signal mexeu(onde: StringName, id: StringName, direito: bool, com_shift: bool)  # id = o que está no lugar, ou &""

const MINIMO := {&"entra": 2, &"fogo": 1, &"sai": 1}  # dois pra fundir, por causa do bronze
const NOME := {&"entra": "Fundir", &"fogo": "Fogo", &"sai": "Pronto"}
const APAGADO := {&"entra": &"cobre", &"fogo": &"madeira", &"sai": &"lingote_cobre"}  # o desenho do lugar vazio
const RAIO := [[17, 3, 7, 17, 14, 17, 12, 27, 23, 12, 16, 12, 17, 3]]

var lugares: Dictionary = {}  # &"entra", &"fogo", &"sai" -> [Slot]
var _grades: Dictionary = {}
var _maquina: Maquina
var _ligada := false
var _sinal := Control.new()  # a chama, ou o raio da elétrica
var _seta := Control.new()

func _init(maquina: Maquina) -> void:
	_maquina = maquina
	add_theme_constant_override("separation", 14)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var esquerda := VBoxContainer.new()
	esquerda.add_theme_constant_override("separation", 6)
	esquerda.add_child(_lugar(&"entra"))
	_sinal.custom_minimum_size = Vector2.ONE * Tamanhos.lado(34)
	_sinal.draw.connect(_desenhar_sinal)
	esquerda.add_child(_sinal)
	var fogo := _lugar(&"fogo")
	fogo.visible = maquina.a_lenha()
	esquerda.add_child(fogo)
	add_child(esquerda)
	_seta.custom_minimum_size = Vector2(Tamanhos.lado(56), Tamanhos.lado(36))
	_seta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_seta.draw.connect(_desenhar_seta)
	add_child(_seta)
	var pronto := _lugar(&"sai")
	pronto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(pronto)
	for no: Control in [_sinal, _seta]:
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _lugar(onde: StringName) -> Control:
	var coluna := VBoxContainer.new()
	coluna.add_child(Estilo.rotulo(NOME[onde]))
	_grades[onde] = GridContainer.new()
	_grades[onde].columns = 2
	coluna.add_child(_grades[onde])
	lugares[onde] = []
	return coluna

# Tantos slots quanto coisas diferentes: o que a esteira trouxe a mais também aparece.
func _acertar_quantos(onde: StringName) -> void:
	var quantos := 0 if onde == &"fogo" and not _maquina.a_lenha() else maxi(MINIMO[onde], _maquina.lugar(onde).size())
	while lugares[onde].size() < quantos:
		var s := Slot.new(Tamanhos.slot(72), true)
		s.lugar = {"maquina": onde}
		s.clicado.connect(_clicou.bind(onde, lugares[onde].size()))
		lugares[onde].append(s)
		_grades[onde].add_child(s)
	while lugares[onde].size() > quantos:
		lugares[onde].pop_back().queue_free()

func _clicou(direito: bool, com_shift: bool, onde: StringName, i: int) -> void:
	var ids := _maquina.lugar(onde).keys()
	mexeu.emit(onde, ids[i] if i < ids.size() else &"", direito, com_shift)

func atualizar() -> void:
	for onde: StringName in lugares:
		_acertar_quantos(onde)
		var dentro := _maquina.lugar(onde)
		var ids := dentro.keys()
		for i: int in lugares[onde].size():
			var cheio := i < ids.size()
			lugares[onde][i].mostrar({"id": ids[i], "n": dentro[ids[i]]} if cheio else null, cheio and onde == &"sai", APAGADO[onde] if i == 0 else &"")

# A seta e a chama andam todo quadro.
func andar(ligada: bool) -> void:
	_ligada = ligada
	_sinal.queue_redraw()
	_seta.queue_redraw()

func _desenhar_seta() -> void:
	var t := _seta.size
	var forma := PackedVector2Array([Vector2(0, 0.34), Vector2(0.55, 0.34), Vector2(0.55, 0.05), Vector2(1, 0.5), Vector2(0.55, 0.95), Vector2(0.55, 0.66), Vector2(0, 0.66)])
	for i in forma.size():
		forma[i] *= t
	_seta.draw_colored_polygon(forma, Estilo.BORDA_FRACA)
	var ate := t.x * _maquina.feito()
	for parte in Geometry2D.intersect_polygons(forma, PackedVector2Array([Vector2.ZERO, Vector2(ate, 0), Vector2(ate, t.y), Vector2(0, t.y)])) if ate > 0.5 else []:
		_seta.draw_colored_polygon(parte, Estilo.OURO)

func _desenhar_sinal() -> void:
	var t := _sinal.custom_minimum_size
	var folha := Rect2(Vector2((Tamanhos.slot(72) - t.x) / 2.0, 0), t)  # no meio do primeiro slot
	if not _maquina.a_lenha():
		for linha: Array in RAIO:
			var pontos := PackedVector2Array()
			for k in range(0, linha.size() - 2, 2):
				pontos.append(folha.position + Vector2(linha[k], linha[k + 1]) / 30.0 * t)
			_sinal.draw_colored_polygon(pontos, Estilo.OURO if _ligada else Estilo.BORDA_FRACA)
		return
	var figura := Dados.icone(&"ui_calor")
	_sinal.draw_texture_rect(figura, folha, false, Color(0.35, 0.3, 0.27, 0.55))
	var parte := clampf(_maquina.resta / _maquina.cheio, 0.0, 1.0) if _maquina.cheio > 0 else 0.0
	if parte > 0.0:  # baixa de cima pra baixo
		var tudo := figura.get_size()
		_sinal.draw_texture_rect_region(figura, Rect2(folha.position + Vector2(0, t.y * (1 - parte)), Vector2(t.x, t.y * parte)), Rect2(0, tudo.y * (1 - parte), tudo.x, tudo.y * parte))
