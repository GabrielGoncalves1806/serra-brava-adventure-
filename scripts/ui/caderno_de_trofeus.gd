extends VBoxContainer
class_name CadernoDeTrofeus
# No Diário: tudo que se pendura na parede, em sombra até ganhar o primeiro de cada.

const FIGURA := 72

var _grade := GridContainer.new()
var _conta := Estilo.rotulo("")

func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.columns = 5
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 10)
	add_child(_conta)
	add_child(Jornada.texto("O chefe deixa o dele na primeira vitória. O bicho dourado, sempre. O peixe raro já é o troféu.", Tamanhos.letra(14), Estilo.CREME))
	add_child(_grade)

func atualizar() -> void:
	for c in _grade.get_children():
		_grade.remove_child(c)
		c.queue_free()
	for id: String in Trofeus.todos():
		_grade.add_child(_um(id))
	_conta.text = "Troféus: %d de %d" % [Trofeus.todos().filter(Trofeus.ganhou).size(), Trofeus.todos().size()]

func _um(id: String) -> Control:
	var ja := Trofeus.ganhou(id)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var f := FichaDoNo._figura(id, Tamanhos.lado(FIGURA))
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not ja:
		f.modulate = Color(0.05, 0.03, 0.02, 0.9)
	coluna.add_child(f)
	var nome := Jornada.texto(Dados.nome(StringName(id)) if ja else "???", Tamanhos.letra(13), Saque.cor(StringName(id), Estilo.CREME) if ja else Estilo.FRACO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(nome)
	return coluna
