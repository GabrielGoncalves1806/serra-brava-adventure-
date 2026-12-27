extends Node3D
class_name QuedaDaRainha
# Só o desenho da Aranha-rainha vencida: de costas, as oito pernas se fecham devagar em cima da barriga, e ela afunda.

const FICA_S := 4.6
const ACABA_S := 6.4

var _modelo: Node3D
var _corpo: CorpoDeRainha
var _quieto := Ataque.new(null)
var _ha := 0.0
var _y := 0.0

static func cair(quem: Rainha, modelo: Node3D, corpo: CorpoDeRainha) -> void:
	var pai := quem.get_parent()
	if pai == null or not quem.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDaRainha.new()
	pai.add_child(q)
	q.position = Vector3(quem.corpo.position.x, quem._piso, quem.corpo.position.z)
	q._y = q.position.y
	q._modelo = modelo
	q._corpo = corpo
	corpo.pendurada = false
	corpo.segura = func(p: Vector3) -> Vector3: return Vector3(p.x, q._y, p.z)
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	Sons.tocar("rainha_morre", q.position)

func _process(dt: float) -> void:
	_ha += dt
	_corpo.passar(_quieto, "morta", Vector3.ZERO, Vector3.ZERO, dt * lerpf(1.0, 0.35, minf(1.0, _ha)))   # cada vez mais devagar
	_corpo.vestir(0.0, maxf(0.0, 0.2 - _ha * 0.2))
	if _ha > FICA_S:
		var some := (_ha - FICA_S) / (ACABA_S - FICA_S)
		position.y = _y - some * some * 2.4
		if some >= 1.0:
			queue_free()
