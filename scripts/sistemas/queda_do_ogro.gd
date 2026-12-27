extends Node3D
class_name QuedaDoOgro
# Só o desenho do ogro derrotado: cambaleia, cai de joelhos, cai de cara, fica um pouco e afunda. Não ocupa lugar.

# quando cai de joelhos e quando bate de cara: ver CorpoDeOgro
const FICA_S := 4.6
const ACABA_S := 6.0

var _corpo: CorpoDeOgro
var _modelo: Node3D
var _mundo: Mundo
var _ha := 0.0
var _y := 0.0

static func cair(ogro: Ogro, modelo: Node3D, vivo: CorpoDeOgro) -> void:
	var pai := ogro.get_parent()
	if pai == null or not ogro.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoOgro.new()
	pai.add_child(q)
	q.position = ogro.corpo.position
	q._y = q.position.y
	q._corpo = vivo
	q._mundo = ogro.corpo.mundo
	q._modelo = modelo
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	modelo.rotation = Vector3(0, modelo.rotation.y, 0)
	vivo.derrubar(1.0)

func _process(dt: float) -> void:
	var antes := _ha
	_ha += dt
	if _ha > Animal.PISCA_S:
		_corpo.corpo.pintar(&"pisca", 0.0)
	var y := position.y
	_corpo.posar("", null, 0.0, dt)
	_corpo.passar(dt, Transform3D(_modelo.basis, position), Vector3.ZERO, func(_x: float, _z: float, _y: float) -> float: return y)
	if antes < CorpoDeOgro.JOELHO_S and _ha >= CorpoDeOgro.JOELHO_S:
		_bater(1.8, 0.0)
	if antes < CorpoDeOgro.CHAO_S and _ha >= CorpoDeOgro.CHAO_S:
		_bater(5.0, 1.6)
		Sons.tocar("porretada", position)
	if _ha > FICA_S:
		var some := (_ha - FICA_S) / (ACABA_S - FICA_S)
		position.y = _y - some * some * 1.7
		if some >= 1.0:
			queue_free()

func _bater(forca: float, na_frente: float) -> void:
	Ogro.tremer(position, forca)
	Sons.tocar("passo_ogro", position)
	var frente := Vector3(sin(_modelo.rotation.y), 0, cos(_modelo.rotation.y))
	var onde := position + frente * na_frente + Vector3.UP * 0.1
	var chao := _mundo.bloco(Vector3i(position.floor()) + Vector3i.DOWN)
	for i in 5 if forca > 3.0 else 2:
		var pra := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0)
		Lascas.poeira(_mundo, chao, onde + pra * 0.8, pra)
