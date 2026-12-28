extends VBoxContainer
class_name GradeItens
# A mochila do jogador: a grade em cima e a barra rápida separada embaixo. Cuida dos cliques; quem usa diz o que o Shift faz.

const VAZIOS := {Inventario.CASACO: &"casaco", Inventario.SEGUNDA: &"tocha", Inventario.ARMADURA: &"colete_couro", Inventario.CINTO[0]: &"lampiao", Inventario.CINTO[1]: &"pe_de_coelho", Inventario.CINTO[2]: &"coracao_de_pedra",
	Inventario.BOTA: &"bota_de_mola", Inventario.COSTAS: &"capa_de_morcego", Inventario.PESCOCO: &"colar_de_presas", Inventario.LUVA: &"luva_de_arqueiro",
	Inventario.CABECA: &"capacete_couro", Inventario.ANEL: &"ui_anel", Inventario.CALCA: &"calca_couro"}  # o desenho apagado de cada um

const COLUNAS := 6  # da mochila; a barra é mais larga, e com a das costas ela fica do mesmo tanto
const DO_BOLSO := Color("#ffd9a0")

signal rapido(i: int)  # Shift + clique
signal disse(texto: String)  # por que o clique não deu

var slots: Array[Slot] = []  # na ordem do inventário: 0..7 são a barra
var bolso: Array[Slot] = []  # os seis da mochila das costas: duas colunas na ponta, só com ela
var _resto: GridContainer
var _jogador: Jogador

func _init(dono: Jogador, lado := 64) -> void:
	_jogador = dono
	add_theme_constant_override("separation", 8)
	var barra := _grade(Inventario.BARRA)
	var resto := _grade(COLUNAS)
	for i in Inventario.TAMANHO:
		var s := novo_slot(lado)
		if i < Inventario.BARRA:
			s.numerar(i + 1)
			barra.add_child(s)
		else:
			resto.add_child(s)
	_resto = resto
	for k in Inventario.BOLSO.size():
		var s := _novo(lado, Inventario.BOLSO[k])
		s.self_modulate = DO_BOLSO
		s.visible = false
		bolso.append(s)
		resto.add_child(s)
		resto.move_child(s, k / 2 * (COLUNAS + 2) + COLUNAS + k % 2)
	add_child(Estilo.rotulo("Mochila"))
	add_child(resto)
	add_child(Estilo.rotulo("Barra rápida"))
	add_child(barra)

# O próximo slot do inventário. Depois da mochila vêm os do corpo, que quem chama põe onde quiser.
func novo_slot(lado: int) -> Slot:
	slots.append(_novo(lado, slots.size()))
	return slots[-1]

func _novo(lado: int, i: int) -> Slot:
	var s := Slot.new(lado, true)
	s.lugar = {"slot": i}
	s.clicado.connect(_clicar.bind(i))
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
		var problema := _jogador.interacao.arrumar(&"direito" if direito else &"clique", i)
		if problema != "":
			disse.emit(problema)

func atualizar() -> void:
	for i in slots.size():
		slots[i].mostrar(_jogador.inventario.slots[i], i == _jogador.selecionado, VAZIOS.get(i, &""))
		slots[i].esperar(_jogador.status.falta_da(slots[i].item))

	var aberto := _jogador.inventario.bolso_aberto()
	_resto.columns = COLUNAS + (2 if aberto else 0)
	for k in bolso.size():
		bolso[k].visible = aberto
		bolso[k].mostrar(_jogador.inventario.slots[Inventario.BOLSO[k]], false)
		bolso[k].esperar(_jogador.status.falta_da(bolso[k].item))

# A tecla de um lugar da barra com o mouse em cima de um slot: troca os dois.
func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := range(Inventario.BARRA).find_custom(func(n: int) -> bool: return Teclas.apertou(self, event, "barra_%d" % (n + 1)))
	if k < 0:
		return
	for s: Slot in slots + bolso:
		var i: int = s.lugar["slot"]
		if s.cobre(get_global_mouse_position()) and i != k:
			var vazio: bool = _jogador.inventario.slots[i] == null
			_jogador.interacao.arrumar(&"mover", k if vazio else i, i if vazio else k)
			get_viewport().set_input_as_handled()
			return
