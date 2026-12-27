extends Node3D
class_name BrilhoRaro
# O que chama o olho pra um item raro no chão: um facho da cor da raridade e três faíscas que sobem rodando. Sem luz de verdade, que no celular pesa.

const ALTO := 1.5
const LARGO := 0.2
const FAISCAS := 3

static var _facho: ArrayMesh
static var _lasca: ArrayMesh
var _cor: Color
var _em_volta := Node3D.new()
var _ha := randf() * 3.0

func _init(cor: Color) -> void:
	_cor = cor
	if _facho == null:
		_fazer()
	add_child(_peca(_facho, _cor, 0.42))
	add_child(_em_volta)
	for i in FAISCAS:
		_em_volta.add_child(faisca(cor))
	_process(0.0)

# Uma lasquinha que brilha, da cor dada.
static func faisca(cor: Color) -> MeshInstance3D:
	if _lasca == null:
		_fazer()
	return _peca(_lasca, cor, 1.0)

static func _peca(malha: ArrayMesh, cor: Color, forca: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	if forca < 1.0:
		m.material_override = TintaLisa.new(Color(cor, forca), {"do_vertice": true, "so_a_frente": false})
	else:
		var tinta := StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tinta.vertex_color_use_as_albedo = true
		tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
		tinta.albedo_color = Color(cor, forca)
		m.material_override = tinta
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func _fazer() -> void:
	var facho := Malha.new()
	for lado: Vector3 in [Vector3.RIGHT, Vector3.BACK]:  # em cruz: de qualquer lado se vê
		var frente := lado.cross(Vector3.UP)
		for meio: float in [-1.0, 1.0]:  # cheio no miolo, e some na beirada e no alto
			var fora := lado * LARGO * meio
			facho.quadro([fora * 0.9, Vector3.ZERO, Vector3.UP * ALTO, fora * 0.4 + Vector3.UP * ALTO], frente, [Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0), Color(1, 1, 1, 0)])
	_facho = facho.fechar()
	var lasca := Malha.new()
	var l := 0.035
	for a: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
		var b := a.rotated(Vector3.UP, PI / 2.0)
		lasca.triangulo(a * l, Vector3.UP * l * 1.7, b * l, Color.WHITE)
		lasca.triangulo(b * l, Vector3.DOWN * l * 1.7, a * l, Color(0.85, 0.85, 0.85))
	_lasca = lasca.fechar()

func _process(dt: float) -> void:
	_ha += dt
	_em_volta.rotation.y = _ha * 1.6
	for i in FAISCAS:
		var sobe := fposmod(_ha * 0.45 + float(i) / FAISCAS, 1.0)
		var f: Node3D = _em_volta.get_child(i)
		f.position = Vector3(0.3, 0.1 + sobe * 1.0, 0).rotated(Vector3.UP, TAU * i / FAISCAS)
		f.scale = Vector3.ONE * maxf(0.01, sin(sobe * PI))
