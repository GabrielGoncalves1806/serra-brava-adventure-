extends Node3D
class_name Dinamite
# A que o Rei da mina joga: voa em arco, queima o pavio com a área desenhada no chão, e estoura. Machuca gente, nunca a pedra.

const VOO_S := 0.7
const PAVIO_S := 0.95
const ALTO := 2.4        # do arco
const CLARAO_S := 0.22

var golpe: Dictionary
var estourou := false
var _de: Vector3
var _ate: Vector3
var _ha := 0.0
var _mundo: Mundo
var _pau := MeshInstance3D.new()
var _area := MarcaNoChao.new()
var _clarao: MeshInstance3D

static func jogar(pai: Node, mundo: Mundo, de: Vector3, ate: Vector3, com: Dictionary) -> Dinamite:
	var d := Dinamite.new()
	d._mundo = mundo
	d._de = de
	d._ate = ate
	d.golpe = com
	d.position = de
	d._pau.mesh = Esqueleto.peca("rei_da_mina", ["banana"])
	d.add_child(d._pau)
	d.add_child(d._area)
	pai.add_child(d)
	mundo.sombrear(d, ate + Vector3.UP * 0.5)
	return d

func _physics_process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	var antes := _ha
	_ha += dt
	if _ha < VOO_S:
		var p := _ha / VOO_S
		position = _de.lerp(_ate + Vector3.UP * 0.2, p) + Vector3.UP * ALTO * 4.0 * p * (1.0 - p) * 0.5
		_pau.rotation.x = p * 11.0
		return
	if antes < VOO_S:
		position = _ate + Vector3.UP * 0.16
		_pau.rotation = Vector3(PI / 2.0, 0.6, 0)
		_area.circulo(_mundo, _ate, golpe["raio"])
		Sons.tocar("pavio", position)
	var queima := (_ha - VOO_S) / PAVIO_S
	if queima < 1.0:
		_area.encher(queima)
		_pau.scale = Vector3.ONE * (1.0 + 0.12 * absf(sin(queima * queima * 40.0)))
	elif not estourou:
		_estourar()
	elif _ha > VOO_S + PAVIO_S + CLARAO_S:
		queue_free()
	else:
		var u := (_ha - VOO_S - PAVIO_S) / CLARAO_S
		_clarao.scale = Vector3.ONE * lerpf(0.5, golpe["raio"], sqrt(u))
		_clarao.transparency = u

func pega(quem: Pessoa) -> bool:
	var falta := quem.corpo.position - _ate
	return absf(falta.y) < 2.4 and Vector2(falta.x, falta.z).length() < float(golpe["raio"]) + Ataque.GENTE \
		and Golpe.livre(_mundo, _ate + Vector3.UP * 0.6, quem.corpo.position + Vector3.UP * 0.9)

func _estourar() -> void:
	estourou = true
	_pau.visible = false
	_area.visible = false
	Sons.tocar("estouro", position)
	Ogro.tremer(_ate, 5.0)
	_clarao = MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 10
	bola.rings = 5
	_clarao.mesh = bola
	_clarao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.albedo_color = Color("#ffb347") * 1.5
	_clarao.material_override = tinta
	add_child(_clarao)
	for k in 6:
		Lascas.poeira(_mundo, Mundo.Bloco.PEDRA, _ate + Vector3.UP * 0.3, Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 6.0) + Vector3.UP * 0.4)
	for quem: Pessoa in Jogo.pessoas:
		if is_instance_valid(quem) and quem.corpo != null and pega(quem) and not quem.intocavel():
			quem.receber(golpe, _ate)
	if golpe.has("chamas"):
		ChaoEmChamas.acender(get_parent(), _mundo, _ate, golpe["chamas"])
