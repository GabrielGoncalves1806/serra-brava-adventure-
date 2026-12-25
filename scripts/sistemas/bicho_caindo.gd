extends Node3D
class_name BichoCaindo
# Só o desenho do bicho que morreu: voa um pouco pro lado da pancada, deita e encolhe. Não ocupa lugar nem apanha.

const DURA := 0.55

var _pra := Vector3.ZERO
var _ha := 0.0
var _chao := 0.0

static func tombar(bicho: Animal, modelo: Node3D, pra: Vector3) -> void:
	var pai := bicho.get_parent()
	if pai == null or not bicho.is_inside_tree():  # teste sem cena
		return
	var c := BichoCaindo.new()
	pai.add_child(c)
	c.position = bicho.position
	c._pra = pra
	modelo.reparent(c)

func _process(dt: float) -> void:
	_ha += dt
	if _ha > Animal.PISCA_S:
		for m: MeshInstance3D in get_child(0).get_children():
			m.material_overlay = null
	var u := minf(1.0, _ha / DURA)
	var deita := minf(1.0, u / 0.55)
	position += _pra * dt * 3.2 * (1.0 - u)
	var eixo := Vector3.UP.cross(_pra).normalized()
	basis = Basis(eixo, deita * deita * PI / 2.0)
	get_child(0).position.y = sin(minf(1.0, u / 0.5) * PI) * 0.35
	scale = Vector3.ONE * (1.0 - smoothstep(0.7, 1.0, u))
	if u >= 1.0:
		queue_free()
