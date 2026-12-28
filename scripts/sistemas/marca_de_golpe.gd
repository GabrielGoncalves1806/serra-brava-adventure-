extends Node3D
class_name MarcaDeGolpe
# O "!" em cima do bicho que vai bater. Aparece através de tudo: na 3ª pessoa o boneco tampa o bicho.

const COR := Color("#ff7a1f")
const DE_PERTO := 3.2    # m da câmera em que tem o tamanho certo; mais longe, cresce pra não sumir no celular
const SEGURA := Color("#ffe02e")  # segurando: ainda não
const PRESA := Color("#fff6df")  # a mira travou: é agora

static var _tintas: Array[TintaLisa] = []
var maximo := INF        # até quantas vezes cresce de longe
var _pecas: Array[MeshInstance3D] = []

func _init(altura: float) -> void:
	position.y = altura + 0.5
	visible = false
	for medida: Array in [[0.095, 0.05, 0.3, 0.2], [0.062, 0.062, 0.1, -0.06]]:  # raio de cima, de baixo, altura, onde
		var forma := CylinderMesh.new()
		forma.top_radius = medida[0]
		forma.bottom_radius = medida[1]
		forma.height = medida[2]
		forma.radial_segments = 6
		forma.rings = 0
		var m := MeshInstance3D.new()
		m.mesh = forma
		m.position.y = medida[3]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pecas.append(m)
		add_child(m)

# [enquanto mira, com a mira travada, segurando]
static func tintas() -> Array[TintaLisa]:
	if _tintas.is_empty():
		for cor: Color in [COR, PRESA, SEGURA]:
			var t := TintaLisa.new(cor, {"por_cima": true})
			t.render_priority = 10
			_tintas.append(t)
	return _tintas

func passar(ataque: Ataque) -> void:
	visible = ataque.fase == Ataque.Fase.AVISA
	if not visible:
		return
	var presa := ataque.preso()
	for m in _pecas:
		m.material_override = tintas()[2 if ataque.segurando() else 1 if presa else 0]
	var camera := get_viewport().get_camera_3d()
	var longe := clampf(camera.global_position.distance_to(global_position) / DE_PERTO, 1.0, maximo) if camera != null else 1.0
	var pulsa := 1.0 + 0.3 * sin(Time.get_ticks_msec() * 0.03) if ataque.segurando() else 1.0  # ainda não
	scale = Vector3.ONE * longe * pulsa * (1.45 if presa else smoothstep(0.0, 0.12, ataque.p) * (1.0 + 0.3 * sin(minf(1.0, ataque.p / 0.25) * PI)))
