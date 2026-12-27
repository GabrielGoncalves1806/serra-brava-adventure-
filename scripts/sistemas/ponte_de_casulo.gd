extends MovelDeMasmorra
class_name PonteDeCasulo
# O casulo grande pendurado em cima do buraco. O fio dele passa pelo teto e desce até um nó do lado de cá: cortado ou queimado o nó, ou acertado o casulo de flecha, ele cai atravessado e vira ponte.
# `celula` é o meio do buraco, no fundo. O nó é um móvel à parte (NoDoFio), que só chama `soltar`.

const COMPRIDO := 7.4        # m: o buraco tem 5, e as pontas dormem nas beiradas
const GORDO := 1.55
const CAI_S := 0.62
const FOGO_S := 1.1          # o fogo sobe pelo fio
const LARGO := 1             # células pra cada lado do meio dele em que se anda

var beira := 3               # do fundo até o chão dos dois lados
var ao_longo := Vector3i.RIGHT
var _cai := -1.0             # s desde que soltou; -1 = pendurado
var _t := 0.0
var _balanca := 0.0
var _fio := MeshInstance3D.new()

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Mata.casulo(COMPRIDO, GORDO)
	add_child(_corpo)
	if usado():
		_cai = 99.0

# Já fincado, com o nó no lugar: o fio, do casulo ao teto e do teto ao nó.
func amarrar(no: Vector3, teto: float) -> void:
	var m := Molde.new()
	var meio := Vector3(0, teto - 0.1, 0)
	var ate := no - position
	Torno.fio(m, PackedVector3Array([Vector3(0, teto - 1.5, 0), meio]), 0.06, Mata.SEDA)
	Torno.fio(m, Torno.barriga(meio, Vector3(ate.x, teto - 0.3, ate.z), 0.25, 6), 0.05, Mata.SEDA)
	Torno.fio(m, PackedVector3Array([Vector3(ate.x, teto - 0.3, ate.z), ate]), 0.05, Mata.SEDA)
	_fio.mesh = m.malha()
	_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fio)
	_alto = teto - 2.6
	_mostrar()

var _alto := 4.0

func usado() -> bool:
	return masmorra.estado.feitas.has(sala)

func caido() -> bool:
	return _cai >= CAI_S

func texto_acao() -> String:
	return ""

# Pendurado, só se mira nele de longe; caído, é chão.
func caixa() -> AABB:
	var t := (Vector3(ao_longo) * COMPRIDO).abs() + Vector3(1.0 - absf(ao_longo.x), 0, 1.0 - absf(ao_longo.z)) * GORDO * 2.0 + Vector3.UP * GORDO * 1.6
	return AABB(position + Vector3.UP * (_alto if _cai < 0 else beira - GORDO * 1.5) - Vector3(t.x / 2.0, 0, t.z / 2.0), t)

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	var pro_lado := Vector3i(absi(ao_longo.z), 0, absi(ao_longo.x))
	if caido():
		for k in range(-2, 3):
			for n in range(-LARGO, LARGO + 1):
				lista.append(celula + ao_longo * k + pro_lado * n + Vector3i(0, beira - 1, 0))
	return lista

func tapa(_c: Vector3i) -> bool:
	return caido()

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	return ""

func flechado(_id: StringName) -> bool:
	if _cai < 0:
		soltar(false)
	return false

func soltar(com_fogo: bool) -> void:
	if _cai >= 0 or _cai < -1.0:
		return
	_cai = -1.0 - FOGO_S if com_fogo else 0.0
	_balanca = 1.0
	if com_fogo:
		_fio.material_override = Mata.brasa()
	else:
		_fio.visible = false

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	_t += dt
	_balanca = maxf(0.12, _balanca - dt * 0.4)
	if _cai < -1.0:
		_cai += dt
		if _cai >= -1.0:
			_cai = 0.0
			_fio.visible = false
	elif _cai >= 0 and _cai < 90.0:
		var antes := caido()
		_cai += dt
		if caido() and not antes:
			Sons.tocar("arvore_bate", position + Vector3.UP * beira)
			fincar(_mundo)  # agora ele ocupa o vão
			if not usado():
				masmorra.vivas.fazer(sala)
	_mostrar()

func _mostrar() -> void:
	var giro := atan2(ao_longo.x, ao_longo.z)
	var no_chao := beira - GORDO * 0.93
	if _cai < 0:
		_corpo.position.y = _alto
		_corpo.rotation = Vector3(sin(_t * 1.1) * 0.05 * _balanca * 4.0, giro + 0.6 + sin(_t * 0.6) * 0.12, sin(_t * 0.9) * 0.04)
		return
	var t := clampf(_cai / CAI_S, 0.0, 1.0)
	var quica := maxf(0.0, sin((_cai - CAI_S) * 11.0)) * 0.22 * maxf(0.0, 1.0 - (_cai - CAI_S) * 2.2) if _cai >= CAI_S else 0.0
	_corpo.position.y = lerpf(_alto, no_chao, t * t) + quica
	_corpo.rotation = Vector3(0.25 * sin(t * PI), giro + 0.6 * (1.0 - t), 0)
	_corpo.scale = Vector3(1.0 + quica * 0.3, 1.0 - quica * 0.4, 1.0)
	_fio.visible = false
