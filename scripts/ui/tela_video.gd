extends VBoxContainer
class_name TelaVideo
# Dentro das opções, à parte: resolução, sombras e distância, cada uma separada. Vale na hora.

signal fechou

const TOCHAS := ["Nenhuma", "Só a mais perto", "Todas"]
const DISTANCIAS := ["Perto", "Média", "Longe"]

var _grade := GridContainer.new()
var _resolucao := BarraQueRola.new()
var _numero: Label
var _sol := CheckButton.new()
var _tochas := Button.new()
var _distancia := Button.new()

func _init() -> void:
	add_theme_constant_override("separation", 14)
	var titulo := Estilo.titulo("Vídeo avançado")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)
	_grade.columns = 3
	_grade.add_theme_constant_override("h_separation", 14)
	_grade.add_theme_constant_override("v_separation", 7)
	add_child(_grade)
	_resolucao.min_value = 0.5
	_resolucao.max_value = 1.0
	_resolucao.step = 0.1
	_resolucao.custom_minimum_size = Vector2(220, 64 if Toque.usando else 0)
	_resolucao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resolucao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_resolucao.value_changed.connect(func(v: float) -> void: _mexer("resolucao", v))
	_linha("Resolução", _resolucao)
	_numero = _grade.get_child(_grade.get_child_count() - 1)
	_sol.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sol.toggled.connect(func(ligada: bool) -> void: _mexer("sombra_do_sol", int(ligada)))
	_linha("Sombra do sol", _sol)
	_tochas.pressed.connect(func() -> void: _mexer("sombra_das_tochas", (Qualidade.tochas() + 1) % TOCHAS.size()))
	_linha("Sombra das tochas", _tochas)
	_distancia.pressed.connect(func() -> void: _mexer("distancia", (Qualidade.distancia() + 1) % DISTANCIAS.size()))
	_linha("Distância", _distancia)
	for b: Button in [_sol, _tochas, _distancia]:
		Tamanhos.botao(b, 240.0 if b != _sol else 120.0)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.pressed.connect(fechar)
	add_child(Tamanhos.botao(voltar))

func mostrar() -> void:
	visible = true
	_atualizar()

func fechar() -> void:
	visible = false
	fechou.emit()

func _mexer(chave: String, valor: Variant) -> void:
	Qualidade.mexer(chave, valor)
	_atualizar()
	Eventos.qualidade_mudou.emit()

func _atualizar() -> void:
	_resolucao.set_value_no_signal(Qualidade.resolucao())
	_numero.text = "%d%%" % roundi(Qualidade.resolucao() * 100.0)
	_sol.set_pressed_no_signal(Qualidade.sombra_do_sol())
	_tochas.text = TOCHAS[Qualidade.tochas()]
	_distancia.text = DISTANCIAS[Qualidade.distancia()]

func _linha(nome: String, controle: Control) -> void:
	var l := Label.new()
	l.text = nome
	l.custom_minimum_size.x = 250 if Toque.usando else 190
	l.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	_grade.add_child(l)
	_grade.add_child(controle)
	var fim := Label.new()
	fim.custom_minimum_size.x = 52
	fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fim.add_theme_font_size_override("font_size", Tamanhos.letra(16))
	_grade.add_child(fim)
