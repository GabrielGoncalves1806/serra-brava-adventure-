extends VBoxContainer
class_name PainelDentro
# O que uma máquina de braço tem dentro, num punhado de lugares iguais. Só mostra e avisa o toque; quem mexe é a tela.

signal mexeu(id: StringName, direito: bool, com_shift: bool)  # id = o que está no lugar, ou &""

const TITULO := {"quebrador": "Ferramenta", "funil": "Juntou", "filtro": "Segue em frente", "colocador": "Pra pôr", "composteira": "Plantas, e o composto"}
const APAGADO := {"quebrador": &"machado3", "funil": &"", "filtro": &"muda_arvore", "colocador": &"muda_arvore", "composteira": &"cipo"}  # o desenho do lugar vazio
const QUANTOS := {"quebrador": 1, "funil": 4, "filtro": 1, "colocador": Colocador.TIPOS, "composteira": Composteira.TIPOS + 1}

var slots: Array[Slot] = []
var _peca: RefCounted
var _tipo: String

func _init(tipo: String, peca: RefCounted) -> void:
	_tipo = tipo
	_peca = peca
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(Estilo.rotulo(TITULO[tipo]))
	var linha := GridContainer.new()
	linha.columns = 2 if Toque.usando else 4
	add_child(linha)
	for i: int in QUANTOS[tipo]:
		var s := Slot.new(Tamanhos.slot(72), true)
		s.lugar = {"maquina": &"", "so_mostra": tipo == "filtro"}
		s.clicado.connect(_clicou.bind(i))
		slots.append(s)
		linha.add_child(s)

# id -> n. No filtro, o que se escolheu, e não o que está passando.
func tem() -> Dictionary:
	if _peca is Filtro:
		return {} if _peca.escolhido == &"" else {_peca.escolhido: 1}
	return _peca.conteudo()

func _clicou(direito: bool, com_shift: bool, i: int) -> void:
	var ids: Array = tem().keys()
	mexeu.emit(ids[i] if i < ids.size() else &"", direito, com_shift)

func atualizar() -> void:
	var dentro := tem()
	var ids := dentro.keys()
	for i in slots.size():
		slots[i].mostrar({"id": ids[i], "n": dentro[ids[i]]} if i < ids.size() else null, false, APAGADO[_tipo] if i == 0 else &"")
