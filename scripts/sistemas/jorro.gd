extends Node3D
class_name Jorro
# O filete que sai da ponta da calha: faz a curva, cai e respinga. Só desenho; quem enche o buraco é o Lago.

const SAI := Vector2(0.46, 0.2)   # a boca da calha: pra fora, e a altura da água dela
const FORCA := 0.85               # m/s pra fora
const PESO := 14.0
const LARGO := 0.32
const GROSSO := 0.1
const PEDACOS := 10
const DESCE := 3.2                # metros por segundo, a ponta e o rabo do filete

var filete := MeshInstance3D.new()
var _respingo := CPUParticles3D.new()
var _pra := Vector3.FORWARD
var _bate := 0.0     # altura em que ele bate, contando do pé da calha (negativa)
var _alvo := 0.0
var _ponta := 0.0    # quanto já desceu
var _rabo := 0.0     # quanto já soltou da calha
var _acabando := false

func _init(calha: Vector3i, lado: Vector3i, material: Material) -> void:
	position = Vector3(calha) + Vector3(0.5, 0, 0.5)
	_pra = Vector3(lado)
	filete.material_override = material
	filete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(filete)
	_montar_respingo()
	add_child(_respingo)

# y do mundo em que a água bate agora.
func bater_em(y: float) -> void:
	_alvo = y - position.y
	if _ponta == 0.0:
		_bate = _alvo

func acabar() -> void:
	_acabando = true

func _process(dt: float) -> void:
	_bate = move_toward(_bate, _alvo, dt)
	var queda := SAI.y - _bate
	_ponta = minf(_ponta + dt * DESCE, queda)
	if _acabando:
		_rabo += dt * DESCE
		if _rabo >= queda:
			queue_free()
			return
	filete.mesh = _malha()
	_respingo.position = _lugar(_ponta) + Vector3(0, 0.05, 0)
	_respingo.emitting = _ponta >= queda

# Onde está a água que já caiu tanto.
func _lugar(caiu: float) -> Vector3:
	return _pra * (SAI.x + FORCA * sqrt(2.0 * minf(caiu, 1.6) / PESO)) + Vector3(0, SAI.y - caiu, 0)

func _malha() -> ArrayMesh:
	var malha := Malha.new()
	var lado := Vector3(-_pra.z, 0, _pra.x) * LARGO / 2.0
	var cor := Color(0.5, 0.5, 0.0, 0.0)  # pro shader da água: corrente, sem margem nem onda
	for k in PEDACOS:
		# mais pedaços em cima, onde está a curva
		var de := lerpf(_rabo, _ponta, pow(k / float(PEDACOS), 1.7))
		var ate := lerpf(_rabo, _ponta, pow((k + 1) / float(PEDACOS), 1.7))
		var a := _lugar(de)
		var b := _lugar(ate)
		var fora := _pra * GROSSO / 2.0
		for f: Array in [[fora, lado, _pra], [-fora, -lado, -_pra], [lado, -fora, lado.normalized()], [-lado, fora, -lado.normalized()]]:
			var n: Vector3 = f[0]
			var t: Vector3 = f[1]
			malha.quadro([a + n + t, a + n - t, b + n - t, b + n + t], f[2], [cor, cor, cor, cor])
	return malha.fechar()

func _montar_respingo() -> void:
	_respingo.emitting = false
	_respingo.amount = 18
	_respingo.lifetime = 0.5
	_respingo.direction = Vector3.UP
	_respingo.spread = 55.0
	_respingo.initial_velocity_min = 0.9
	_respingo.initial_velocity_max = 2.0
	_respingo.gravity = Vector3(0, -9, 0)
	_respingo.scale_amount_min = 0.5
	_respingo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gota := BoxMesh.new()
	gota.size = Vector3.ONE * 0.075
	gota.material = StandardMaterial3D.new()
	gota.material.albedo_color = Color("#d8f1fb")
	_respingo.mesh = gota
	Particulas.cuidar(_respingo)
