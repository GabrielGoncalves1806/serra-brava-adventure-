extends Node3D
class_name QuedaDoDragao
# Só o desenho do dragão vencido: desaba onde está, o pescoço escorrega pro chão, a brasa apaga, e ele afunda.

const DESABA_S := 0.9
const FICA_S := 5.6
const ACABA_S := 7.4

var _modelo: Node3D
var _corpo: CorpoDeDragao
var _ha := 0.0
var _y := 0.0

static func cair(quem: Dragao, modelo: Node3D, corpo: CorpoDeDragao) -> void:
	var pai := quem.get_parent()
	if pai == null or not quem.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoDragao.new()
	pai.add_child(q)
	q.position = quem.corpo.position
	q._y = q.position.y
	q._modelo = modelo
	q._corpo = corpo
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	for m: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = null
	Sons.tocar("dragao_ruge", q.position)
	Ogro.tremer(q.position, 6.0)

func _process(dt: float) -> void:
	var antes := _ha
	_ha += dt
	_corpo.cair(clampf(_ha / DESABA_S, 0.0, 1.0), dt)
	if antes < DESABA_S * 0.8 and _ha >= DESABA_S * 0.8:
		Ogro.tremer(position, 5.0)
		Sons.tocar("porretada", position)
	if _ha > FICA_S:
		var some := (_ha - FICA_S) / (ACABA_S - FICA_S)
		position.y = _y - some * some * 2.6
		if some >= 1.0:
			queue_free()
