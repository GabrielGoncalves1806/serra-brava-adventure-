extends Node3D
class_name CuspeDeTeia
# O desenho do que a Aranha-rainha cospe: um novelo que voa e se abre em teia no chão. Quem machuca e prende é o golpe dela.

const FICA_S := 2.6

var _novelo := MeshInstance3D.new()
var _manchas: Array[MeshInstance3D] = []
var _ha: Array[float] = []
var _de := Vector3.ZERO
var _ate := Vector3.ZERO
var _raio := 1.0
var _p := 1.0
var _dura := 1.0

func _init() -> void:
	top_level = true
	_novelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_novelo.visible = false
	add_child(_novelo)

func jogar(de: Vector3, ate: Vector3, dura: float, raio: float) -> void:
	_novelo.mesh = Mata.novelo()
	_de = de
	_ate = ate
	_dura = dura
	_raio = raio
	_p = 0.0

func _process(dt: float) -> void:
	if _p < 1.0:
		_p = minf(1.0, _p + dt / _dura)
		_novelo.position = _de.lerp(_ate, _p) + Vector3.UP * sin(_p * PI) * 0.8
		_novelo.rotation.z += dt * 14.0
		if _de.distance_to(_ate) > 0.2:
			_novelo.look_at(_ate + Vector3(0.001, 0, 0))
		if _p >= 1.0:
			_abrir()
	_novelo.visible = _p < 1.0
	for k in range(_manchas.size() - 1, -1, -1):
		_ha[k] += dt
		var abre := 1.0 - exp(-_ha[k] * 16.0)
		var some := smoothstep(FICA_S - 0.8, FICA_S, _ha[k])
		_manchas[k].scale = Vector3(_raio * abre, 1.0 - some * 0.9, _raio * abre) * (1.0 - some * 0.35)
		if some >= 1.0:
			_manchas[k].queue_free()
			_manchas.remove_at(k)
			_ha.remove_at(k)

func _abrir() -> void:
	Sons.tocar("teia_gruda", _ate)
	var m := MeshInstance3D.new()
	m.mesh = Mata.teia_no_chao()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = _ate + Vector3.UP * 0.04
	m.rotation.y = _ate.x * 3.7
	add_child(m)
	_manchas.append(m)
	_ha.append(0.0)
