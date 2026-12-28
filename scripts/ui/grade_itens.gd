extends VBoxContainer
class_name GradeItens
# A mochila do jogador: a grade em cima e a barra rápida separada embaixo. Cuida dos cliques; quem usa diz o que o Shift faz.

const VAZIOS := {Inventario.CASACO: &"casaco", Inventario.SEGUNDA: &"tocha", Inventario.ARMADURA: &"armadura_couro", Inventario.CINTO[0]: &"lampiao", Inventario.CINTO[1]: &"pe_de_coelho", Inventario.CINTO[2]: &"coracao_de_pedra",
	Inventario.BOTA: &"bota_de_mola", Inventario.COSTAS: &"capa_de_morcego", Inventario.PESCOCO: &"colar_de_presas", Inventario.LUVA: &"luva_de_arqueiro",
	Inventario.CABECA: &"ui_elmo", Inventario.ANEL: &"ui_anel", Inventario.CALCA: &"ui_calca"}  # o desenho apagado de cada um

const COLUNAS := 6  # da mochila; a barra é mais larga

signal rapido(i: int)  # Shift + clique

var canto := VBoxContainer.new()  # a sobra do lado da grade, pra um botão de quem usa
var slots: Array[Slot] = []  # na ordem do inventário: 0..7 são a barra
var _jogador: Jogador

func _init(dono: Jogador, lado := 64) -> void:
	_jogador = dono
	add_theme_constant_override("separation", 8)
	var barra := _grade(Tamanhos.barra_em_linha())
	var resto := _grade(COLUNAS)
	for i in Inventario.TAMANHO:
		var s := novo_slot(lado)
		if i < Inventario.BARRA:
			s.numerar(i + 1)
			barra.add_child(s)
		else:
			resto.add_child(s)
	add_child(Estilo.rotulo("Mochila"))
	canto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var larga := barra.columns == Inventario.BARRA  # a barra passa da grade; dobrada em duas, é a grade que passa dela
	add_child(_com_canto(resto) if larga else resto)
	add_child(Estilo.rotulo("Barra rápida"))
	add_child(barra if larga else _com_canto(barra))

func _com_canto(grade: Control) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.add_child(grade)
	linha.add_child(canto)
	return linha

# O próximo slot do inventário. Depois da mochila vêm os do corpo, que quem chama põe onde quiser.
func novo_slot(lado: int) -> Slot:
	var i := slots.size()
	var s := Slot.new(lado, true)
	s.lugar = {"slot": i}
	s.clicado.connect(_clicar.bind(i))
	slots.append(s)
	return s

func _grade(colunas: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = colunas
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	return g

func _clicar(direito: bool, com_shift: bool, i: int) -> void:
	if com_shift:
		rapido.emit(i)
	else:
		_jogador.inventario.clicar(i, direito)

func atualizar() -> void:
	for i in slots.size():
		slots[i].mostrar(_jogador.inventario.slots[i], i == _jogador.selecionado, VAZIOS.get(i, &""))
		slots[i].esperar(_jogador.status.falta_da(slots[i].item))

# A tecla de um lugar da barra com o mouse em cima de um slot: troca os dois.
func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := range(Inventario.BARRA).find_custom(func(n: int) -> bool: return Teclas.apertou(self, event, "barra_%d" % (n + 1)))
	if k < 0:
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
