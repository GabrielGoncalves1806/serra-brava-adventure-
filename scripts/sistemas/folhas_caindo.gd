extends MultiMeshInstance3D
class_name FolhasCaindo
# As folhas que caem no bosque de outono, em volta de quem joga. Só desenho: quem mexe cada uma é o folha_caindo.gdshader.

const QUANTAS := 220
const CORES := [Outono.OURO, Outono.OURO, Color("#f0bd48"), Color("#d98c2b"), Outono.FERRUGEM, Outono.VINHO]
const DEMORA_S := 1.6

var _forca := 0.0
var _mat := ShaderMaterial.new()

func _init() -> void:
	var folha := Molde.new()
	folha.triangulo(Vector3(0, 0, -0.17), Vector3(0.10, 0.035, 0), Vector3(0, 0, 0.15), Color.WHITE)
	folha.triangulo(Vector3(0, 0, -0.17), Vector3(0, 0, 0.15), Vector3(-0.10, 0.035, 0), Color.WHITE)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = folha.malha()
	multimesh.instance_count = QUANTAS
	for k in QUANTAS:
		multimesh.set_instance_transform(k, Transform3D())
		multimesh.set_instance_color(k, CORES[k % CORES.size()])
		multimesh.set_instance_custom_data(k, Color(Gerador._hash(3, k, 1), Gerador._hash(3, k, 2), Gerador._hash(3, k, 3), Gerador._hash(3, k, 4)))
	_mat.shader = load("res://scripts/mundo/folha_caindo.gdshader")
	material_override = _mat
	custom_aabb = AABB(Vector3(-22, -6, -22), Vector3(44, 20, 44))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	add_to_group(Particulas.GRUPO)
	enfeitar()

func enfeitar() -> void:
	multimesh.visible_instance_count = Particulas.quantos(QUANTAS) if Particulas.reduzidos() else -1

func passar(dt: float, cai: bool) -> void:
	_forca = move_toward(_forca, 1.0 if cai else 0.0, dt / DEMORA_S)
	visible = _forca > 0.0
	_mat.set_shader_parameter("forca", _forca)
