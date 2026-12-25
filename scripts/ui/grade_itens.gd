extends VBoxContainer
class_name GradeItens
# A mochila do jogador: a grade em cima e a barra rápida separada embaixo. Cuida dos cliques; quem usa diz o que o Shift faz.

const VAZIOS := {Inventario.CASACO: &"casaco", Inventario.SEGUNDA: &"tocha"}  # o desenho apagado de cada um

signal rapido(i: int)  # Shift + clique
signal apontou(id: StringName)  # o mouse está em cima deste item; &"" = nenhum

var slots: Array[Slot] = []  # na ordem do inventário: 0..5 são a barra
var _jogador: Jogador
var sobre: StringName = &""  # item embaixo do mouse

func _init(dono: Jogador, lado := 64) -> void:
	_jogador = dono
	add_theme_constant_override("separation", 8)
	var barra := _grade()
	var resto := _grade()
	for i in Inventario.TAMANHO:
		var s := novo_slot(lado)
		if i < Inventario.BARRA:
			s.numerar(i + 1)
			barra.add_child(s)
		else:
			resto.add_child(s)
	add_child(Estilo.rotulo("Mochila"))
	add_child(resto)
	add_child(Estilo.rotulo("Barra rápida"))
	add_child(barra)

# O próximo slot do inventário. Depois da mochila vêm os do corpo, que quem chama põe onde quiser.
func novo_slot(lado: int) -> Slot:
	var i := slots.size()
	var s := Slot.new(lado, true)
	s.clicado.connect(_clicar.bind(i))
	s.mouse_entered.connect(_passou_por.bind(i))
	s.mouse_exited.connect(func() -> void: _dizer(&""))
	slots.append(s)
	return s

func _grade() -> GridContainer:
	var g := GridContainer.new()
	g.columns = Inventario.BARRA
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	return g

func _passou_por(i: int) -> void:
	var s: Variant = _jogador.inventario.slots[i]
	_dizer(&"" if s == null else s["id"])

func _dizer(id: StringName) -> void:
	sobre = id
	apontou.emit(id)

func _clicar(direito: bool, com_shift: bool, i: int) -> void:
	if com_shift:
		rapido.emit(i)
	else:
		_jogador.inventario.clicar(i, direito)

func atualizar() -> void:
	for i in slots.size():
		slots[i].mostrar(_jogador.inventario.slots[i], i == _jogador.selecionado, VAZIOS.get(i, &""))

# 1 a 6 com o mouse em cima de um slot: troca com aquele lugar da barra.
func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var k: int = event.physical_keycode - KEY_1
	if k < 0 or k >= Inventario.BARRA:
		return
	for i in slots.size():
		if slots[i].cobre(get_global_mouse_position()) and i != k:
			var inv := _jogador.inventario
			if inv.slots[i] == null:
				inv.mover(k, i)
			else:
				inv.mover(i, k)
			get_viewport().set_input_as_handled()
			return
