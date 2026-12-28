extends VBoxContainer
class_name CorpoNaMochila
# O boneco no meio e os lugares do corpo em volta, cada um na altura da parte dele. Cinco lugares de largura por cinco de altura, com o boneco nos nove do meio.

const LINHA := 4
const ELMO := Rect2(36, 0, 60, 58)  # onde o elmo fica no ícone das armaduras: até elas virarem três peças, é o que o Capacete mostra
const DA_ARMADURA := 0.6            # quanto se vê a parte dela no Capacete e na Calça; vazio é menos

# Lugar do inventário -> o nome, e o que ele diz quando está vazio.
const LUGARES := {
	Inventario.CASACO: ["Casaco", "Casaco: o que segura o frio da serra"],
	Inventario.SEGUNDA: ["2ª mão", "2ª mão: tocha, lampião ou escudo"],
	Inventario.CINTURA: ["", "Cinto: o lampião, e o que se pendura"],
	Inventario.ARMADURA: ["Colete", "Colete: a armadura inteira vai aqui"],
	Inventario.BOTA: ["Bota", "Bota especial: a que muda o jeito de andar"],
	Inventario.COSTAS: ["Costas", "Costas: o que se leva nelas"],
	Inventario.PESCOCO: ["Pescoço", "Pescoço: um colar"],
	Inventario.CABECA: ["Capacete", "Capacete: já vem com a armadura. Chapéu também vai aqui"],
	Inventario.LUVA: ["Luva", "Luva: a que muda o jeito de usar as mãos"],
	Inventario.ANEL: ["Anel", "Anel: nenhum, por enquanto"],
	Inventario.CINTO[1]: ["", "Cinto: o lampião, e o que se pendura"],
	Inventario.CINTO[2]: ["", "Cinto: o lampião, e o que se pendura"],
	Inventario.CALCA: ["Calça", "Calça: já vem com a armadura, e com a bota comum"],
}

var _slots := {}
var _vao := Tamanhos.folga(10, 6)
var _elmo := AtlasTexture.new()

func _init(grade: GradeItens, retrato: Retrato, lado: int) -> void:
	add_theme_constant_override("separation", LINHA)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_elmo.region = ELMO
	for i in range(Inventario.CASACO, Inventario.CALCA + 1):  # na ordem do inventário
		_slots[i] = grade.novo_slot(lado)
		_slots[i].diz = LUGARES[i][1]
	var meio := _coluna()
	meio.add_child(_fila([Inventario.PESCOCO, Inventario.CASACO, Inventario.COSTAS]))
	retrato.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(retrato)
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", _vao)
	alto.add_child(_lado([Inventario.SEGUNDA, Inventario.LUVA, Inventario.ANEL], lado))
	alto.add_child(meio)
	alto.add_child(_lado([Inventario.CABECA, Inventario.ARMADURA, Inventario.CALCA], lado))
	add_child(alto)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", _vao)
	baixo.add_child(_cinto())
	baixo.add_child(_vazio(Vector2(lado, 0)))
	baixo.add_child(_do(Inventario.BOTA))
	add_child(baixo)

# Vestida, a armadura é também o capacete e a calça.
func mostrar_armadura(id: StringName) -> void:
	if id == &"":
		return
	_elmo.atlas = Dados.icone(id)
	for i: int in [Inventario.CABECA, Inventario.CALCA]:
		var s: Slot = _slots[i]
		if s.item == &"":
			if i == Inventario.CABECA:
				s.trocar_desenho(_elmo)
			s.apagar(DA_ARMADURA)

func _do(i: int) -> Control:
	return casa(LUGARES[i][0], _slots[i])

func _coluna() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", LINHA)
	return c

func _fila(quais: Array) -> HBoxContainer:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", _vao)
	for i: int in quais:
		f.add_child(_do(i))
	return f

# Três de um lado do boneco; em cima deles fica vago, na altura da fila do alto.
func _lado(quais: Array, lado: int) -> VBoxContainer:
	var c := _coluna()
	c.add_child(casa(" ", _vazio(Vector2(lado, lado))))
	for i: int in quais:
		c.add_child(_do(i))
	return c

# Um nome só pros três, com um risco de cada lado.
func _cinto() -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 1)
	var faixa := HBoxContainer.new()
	for k in 3:
		if k == 1:
			faixa.add_child(Estilo.rotulo("Cinto"))
			continue
		var risco := HSeparator.new()
		risco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		faixa.add_child(risco)
	c.add_child(faixa)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", _vao)
	for i in Inventario.CINTO:
		fila.add_child(_slots[i])
	c.add_child(fila)
	return c

static func _vazio(tamanho: Vector2) -> Control:
	var v := Control.new()
	v.custom_minimum_size = tamanho
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

# O nome em cima do lugar. Nome mais largo que ele passa dos lados, e não empurra os vizinhos.
static func casa(nome: String, slot: Control, cor := Estilo.FRACO) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 1)
	var vaga := _vazio(Vector2.ZERO)
	var rotulo := Estilo.rotulo(nome)
	rotulo.add_theme_color_override("font_color", cor)
	if slot.custom_minimum_size.x < 72:
		rotulo.add_theme_font_size_override("font_size", Tamanhos.letra(12))
	rotulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rotulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rotulo.minimum_size_changed.connect(func() -> void: vaga.custom_minimum_size.y = rotulo.get_combined_minimum_size().y)
	vaga.add_child(rotulo)
	c.add_child(vaga)
	c.add_child(slot)
	return c
