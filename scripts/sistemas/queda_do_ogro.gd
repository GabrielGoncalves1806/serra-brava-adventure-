extends Node3D
class_name QuedaDoOgro
# Só o desenho do ogro derrotado: cambaleia, cai de joelhos, cai de cara, fica um pouco e afunda. Não ocupa lugar.

const JOELHO_S := 0.95
const DEITA_S := 1.5      # começa a tombar; bate no chão em BATE_S
const BATE_S := 2.05
const FICA_S := 4.6
const ACABA_S := 6.0

var _pose: PoseDeOgro
var _modelo: Node3D
var _mundo: Mundo
var _ha := 0.0
var _y := 0.0

static func cair(ogro: Ogro, modelo: Node3D, pose: PoseDeOgro) -> void:
	var pai := ogro.get_parent()
	if pai == null or not ogro.is_inside_tree():  # teste sem cena
		return
	var q := QuedaDoOgro.new()
	pai.add_child(q)
	q.position = ogro.corpo.position
	q._y = q.position.y
	q._pose = pose
	q._mundo = ogro.corpo.mundo
	q._modelo = modelo
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = null

func _process(dt: float) -> void:
	var antes := _ha
	_ha += dt
	_pose.morrer(minf(1.0, _ha / DEITA_S), dt)
	_pose.vestir(_modelo, 0.0, 0.0)
	# tomba pra frente, girando em volta dos joelhos
	var tomba := clampf((_ha - DEITA_S) / (BATE_S - DEITA_S), 0.0, 1.0)
	_modelo.rotation.x = tomba * tomba * 1.2
	_modelo.position = Basis(Vector3.UP, _modelo.rotation.y) * Vector3(0, -0.1 * tomba, -0.35 * tomba)
	if antes < JOELHO_S and _ha >= JOELHO_S:
		_bater(1.8, 0.0)
	if antes < BATE_S and _ha >= BATE_S:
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
