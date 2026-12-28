extends Button
class_name LinhaDoPortal
# Um dos outros portais na lista: o nome, em que ilha está, a quantos metros, e se dá pra ir. Apertar atravessa.

const PODE := Color("#7be0b4")

var portal: Estrutura
var _daqui: Estrutura
var _virado := false   # é o destino que está na plaquinha
var _estado := TelaQuadro.letra(16, PODE)

func _init(e: Estrutura, de_onde: Estrutura, virado: bool) -> void:
	portal = e
	_daqui = de_onde
	_virado = virado
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS  # senão o arrasto do dedo morre aqui
	custom_minimum_size.y = Tamanhos.ALVO if Toque.usando else 56.0
	var linha := HBoxContainer.new()
	linha.set_anchors_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 18
	linha.offset_right = -18
	linha.add_theme_constant_override("separation", 14)
	add_child(linha)
	var escrito := TelaQuadro.letra(20, Estilo.OURO if virado else Estilo.CREME)
	escrito.text = Portais.de(e).nome
	linha.add_child(escrito)
	var onde := TelaQuadro.letra(15, Estilo.FRACO)
	onde.text = "%s, %d m" % [Ilhas.em(e.position).get("nome", "No mar"), roundi(e.position.distance_to(de_onde.position))]
	onde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(onde)
	linha.add_child(_estado)
	for no: Label in [escrito, onde, _estado]:
		no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ignorar(linha)
	marcar(false)

static func _ignorar(no: Control) -> void:
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in no.get_children():
		_ignorar(c)

# problema: "" = dá pra ir.
func mostrar(problema: String) -> void:
	_estado.text = "Atravessar" if problema == "" else "Ligue este primeiro" if _daqui.desligada else "Desligado" if portal.desligada else "Sem energia"
	_estado.add_theme_color_override("font_color", PODE if problema == "" else Estilo.FRACO)
	modulate.a = 1.0 if problema == "" else 0.65

func marcar(sim: bool) -> void:
	var fundo := Estilo.caixa(Color("#3a2a1c") if sim else Estilo.BURACO, Estilo.OURO if _virado else Estilo.BORDA_FRACA, 2, 8)
	add_theme_stylebox_override("normal", fundo)
