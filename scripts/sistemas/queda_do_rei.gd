extends Node3D
class_name QuedaDoRei
# Só o desenho do Rei da mina vencido: o carrinho tomba de lado, ele é jogado pra fora, a coroa sai rolando com ele, e tudo afunda.

const TOMBA_S := 0.55
const FICA_S := 4.4
const ACABA_S := 5.8

var _modelo: Node3D
var _rei: Node3D
var _de: Vector3
var _ha := 0.0
var _y := 0.0

static func cair(quem: ReiDaMina, modelo: Node3D, partes: Dictionary) -> void:
	var pai := quem.get_parent()
	if pai == null or not quem.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoRei.new()
	pai.add_child(q)
	q.position = quem.corpo.position
	q._y = q.position.y
	q._modelo = modelo
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	q._rei = partes["rei"]
	q._rei.reparent(q)
	q._de = q._rei.position
	partes["banana"].visible = false
	for m: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = null
	Sons.tocar("batida_de_ferro", q.position)
	Ogro.tremer(q.position, 5.0)

func _process(dt: float) -> void:
	var antes := _ha
	_ha += dt
	var p := clampf(_ha / TOMBA_S, 0.0, 1.0)
	_modelo.rotation.z = p * p * 1.75
	_modelo.position.y = 0.75 * p
	var v := clampf(_ha / (TOMBA_S * 1.6), 0.0, 1.0)
	var pra := _modelo.global_basis.x.slide(Vector3.UP).normalized() * -1.9
	_rei.position = _de.lerp(Vector3(_de.x, 0.42, _de.z) + pra, v) + Vector3.UP * 1.3 * 4.0 * v * (1.0 - v)
	_rei.rotation.x = lerpf(0.0, -1.5, v)
	if antes < TOMBA_S and _ha >= TOMBA_S:
		Ogro.tremer(position, 4.0)
		Sons.tocar("porretada", position)
	if _ha > FICA_S:
		var some := (_ha - FICA_S) / (ACABA_S - FICA_S)
		position.y = _y - some * some * 1.9
		if some >= 1.0:
			queue_free()
