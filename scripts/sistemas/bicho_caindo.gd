extends Node3D
class_name BichoCaindo
# Só o desenho do bicho que morreu: voa um pouco pro lado da pancada, deita e encolhe. Não ocupa lugar nem apanha.

const DURA := 0.55

var _pra := Vector3.ZERO
var _ha := 0.0
var _vivo: CorpoVivo   # de pele inteira: as pernas cedem de verdade

static func tombar(bicho: Animal, modelo: Node3D, pra: Vector3) -> void:
	var pai := bicho.get_parent()
	if pai == null or not bicho.is_inside_tree():  # teste sem cena
		return
	var c := BichoCaindo.new()
	pai.add_child(c)
	c.position = bicho.position
	c._pra = pra
	c._vivo = bicho._vivo
	modelo.reparent(c)
	if c._vivo != null:
		modelo.rotation = Vector3(0, modelo.rotation.y, 0)
		c._vivo.derrubar(-1.0 if modelo.basis.x.dot(pra) > 0 else 1.0, modelo.basis.z.normalized().dot(pra.normalized()))
		for olho in modelo.find_children("*", "OlhosNoEscuro", true, false):
			olho.visible = false

func _process(dt: float) -> void:
	_ha += dt
	if _vivo != null:
		_ceder(dt)
		return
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

func _ceder(dt: float) -> void:
	var u := minf(1.0, _ha / DURA)
	if _ha > Animal.PISCA_S:
		_vivo.corpo.pintar(&"pisca", 0.0)
	position += _pra * dt * 2.4 * (1.0 - u)
	var y := position.y
	_vivo.posar("", null, 0.0, dt)
	_vivo.passar(dt, Transform3D((get_child(0) as Node3D).basis, position), Vector3.ZERO, func(_x: float, _z: float, _y: float) -> float: return y)
	scale = Vector3.ONE * (1.0 - smoothstep(0.7, 1.0, u))
	if u >= 1.0:
		queue_free()
