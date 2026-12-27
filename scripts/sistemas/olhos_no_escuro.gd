extends Node3D
class_name OlhosNoEscuro
# O brilho dos olhos do lobo, ou do goblin, que está te olhando. De longe cresce, senão some na tela do celular; de noite, mais ainda.

const COR := Color("#ffd257")
const LUGAR := Vector3(0.108, 0.036, 0.155)  # de um olho, na cabeça do lobo
const DE_PERTO := 4.0

static var _malha: SphereMesh

# onde = de um olho, na cabeça
func _init(onde := LUGAR) -> void:
	visible = false
	if _malha == null:
		var tinta := StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tinta.albedo_color = COR
		_malha = SphereMesh.new()
		_malha.radius = 0.02
		_malha.height = 0.04
		_malha.radial_segments = 6
		_malha.rings = 3
		_malha.material = tinta
	for lado: float in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		m.mesh = _malha
		m.position = onde * Vector3(lado, 1, 1)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

func passar(atencao: Atencao) -> void:
	visible = atencao.fase != Atencao.Fase.CALMO
	var camera := get_viewport().get_camera_3d() if visible else null
	if camera != null:
		for m: Node3D in get_children():
			m.scale = Vector3.ONE * clampf(camera.global_position.distance_to(global_position) / DE_PERTO, 1.0, 2.6 if Relogio.e_noite() else 1.8)
