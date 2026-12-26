extends Node3D
class_name Tontura
# As estrelinhas em volta da cabeça de quem teve o golpe aparado: enquanto rodam, a guarda está aberta.

const QUANTAS := 4
const COR := Color("#ffd257")
const DE_PERTO := 3.2    # m da câmera em que têm o tamanho certo; mais longe, crescem
const BALANCO := 0.13    # rad

static var _malha: PrismMesh
var _t := 0.0

func _init(altura: float) -> void:
	position.y = altura + 0.15
	visible = false
	if _malha == null:
		var tinta := StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tinta.albedo_color = COR
		_malha = PrismMesh.new()
		_malha.size = Vector3(0.13, 0.13, 0.05)
		_malha.material = tinta
	for i in QUANTAS:
		var m := MeshInstance3D.new()
		m.mesh = _malha
		m.position = Vector3.BACK.rotated(Vector3.UP, TAU * i / QUANTAS) * (0.22 + altura * 0.09)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

func passar(ataque: Ataque, modelo: Node3D, dt: float) -> void:
	visible = ataque.tonto > 0 and ataque.fase == Ataque.Fase.DESCANSA
	if not visible:
		return
	_t += dt
	rotation.y = _t * 5.0
	for i in QUANTAS:
		var m: Node3D = get_child(i)
		m.position.y = sin(_t * 6.0 + i * 1.7) * 0.05
		m.rotation.z = _t * 4.0 + i
	modelo.rotation.z += sin(_t * 7.0) * BALANCO
	var camera := get_viewport().get_camera_3d()
	scale = Vector3.ONE * (clampf(camera.global_position.distance_to(global_position) / DE_PERTO, 1.0, 1.8) if camera != null else 1.0)
