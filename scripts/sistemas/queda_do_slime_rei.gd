extends Node3D
class_name QuedaDoSlimeRei
# Só o desenho do slime rei vencido: incha, estoura numa poça que se espalha e some no chão, e a coroa cai, quica e para torta.

const INCHA_S := 0.45
const FICA_S := 3.6
const ACABA_S := 4.8

var _corpo: CorpoDoSlimeRei
var _modelo: Node3D
var _coroa := MeshInstance3D.new()
var _v := Vector3(0.9, 4.2, 1.3)
var _tam := 1.0
var _ha := 0.0
var _parou := false

static func cair(quem: SlimeRei, modelo: Node3D, vivo: CorpoDeSlime) -> void:
	var pai := quem.get_parent()
	if pai == null or not quem.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoSlimeRei.new()
	pai.add_child(q)
	q.position = quem.corpo.position
	q._corpo = vivo
	q._modelo = modelo
	q._tam = modelo.scale.x
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	modelo.rotation = Vector3(0, modelo.rotation.y, 0)
	q._coroa.mesh = Esqueleto.peca("slime_rei", ["coroa"])
	q._coroa.scale = Vector3.ONE * q._tam
	q._coroa.visible = false
	q.add_child(q._coroa)
	Sons.tocar("slime_rei_urra", q.position, 1.25)

func _process(dt: float) -> void:
	var antes := _ha
	_ha += dt
	if _ha > Animal.PISCA_S:
		_corpo.corpo.pintar(&"pisca", 0.0)
	if antes < INCHA_S and _ha >= INCHA_S:
		_corpo.derrubar(1.0)
		_corpo.enfeite = ""
		_coroa.visible = true
		_coroa.position = Vector3.UP * 0.66 * _tam
		Sons.tocar("slime_rei_cai", position)
		Ogro.tremer(position, 5.0)
		for i in 10:
			var pra := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0)
			Lascas.do_objeto(get_parent(), "slime_rei", position + pra * _tam * 0.4 + Vector3.UP * 0.5, pra + Vector3.UP, true)
	_corpo.posar("urro" if _ha < INCHA_S else "", null, 1.0, dt)
	_corpo.passar(dt, Transform3D(_modelo.basis, position), Vector3.ZERO, Callable())
	if _coroa.visible and not _parou:
		_v.y -= 13.0 * dt
		_coroa.position += _v * dt
		_coroa.rotation += Vector3(3.2, 1.4, 2.0) * dt * _v.length() * 0.25
		if _coroa.position.y < 0.06 * _tam and _v.y < 0.0:
			_coroa.position.y = 0.06 * _tam
			_v = Vector3(_v.x * 0.55, -_v.y * 0.42, _v.z * 0.55)
			Sons.tocar("batida_de_ferro", position, 1.6)
			if _v.y < 0.8:
				_parou = true
				_coroa.rotation = Vector3(0.12, _coroa.rotation.y, 0.16)
	if _ha > FICA_S:
		var some := (_ha - FICA_S) / (ACABA_S - FICA_S)
		_modelo.scale = Vector3.ONE * _tam * maxf(0.01, 1.0 - some)
		_coroa.scale = _modelo.scale
		if some >= 1.0:
			queue_free()
