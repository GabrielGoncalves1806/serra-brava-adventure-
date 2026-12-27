extends MeshInstance3D
class_name Rastro
# A fita que a lâmina deixa no ar. Guarda por onde ela passou, no espaço do pai, e apaga depressa.

const VIDA := 0.13
const ENTRE := 4        # pedaços entre dois quadros: em jogo lento a fita continua redonda

var cor := Color.WHITE
var _pontos: Array = [] # [perto do cabo, ponta, idade], do mais novo pro mais velho
var _fita := ImmediateMesh.new()

func _init(camada := 1) -> void:
	mesh = _fita
	layers = camada
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 8.0
	material_override = tinta()

static func tinta() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func passar(dt: float, arma: MeshInstance3D, riscando: bool) -> void:
	for q: Array in _pontos:
		q[2] += dt
	while not _pontos.is_empty() and _pontos[-1][2] > VIDA:
		_pontos.pop_back()
	if riscando and arma.mesh != null:
		var caixa := arma.mesh.get_aabb()
		var fio := maxf(0.0, caixa.end.x - 0.17) * 0.9  # o machado corta de lado; a espada, na ponta
		var pra_ca: Transform3D = (get_parent() as Node3D).global_transform.affine_inverse() * arma.global_transform
		_pontos.push_front([pra_ca * Vector3(fio, caixa.end.y * 0.52, 0), pra_ca * Vector3(fio, caixa.end.y * 0.98, 0), 0.0])
	_desenhar()

func _desenhar() -> void:
	_fita.clear_surfaces()
	if _pontos.size() < 2:
		return
	_fita.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _pontos.size() - 1:
		var antes: Array = _pontos[maxi(i - 1, 0)]
		var a: Array = _pontos[i]
		var b: Array = _pontos[i + 1]
		var depois: Array = _pontos[mini(i + 2, _pontos.size() - 1)]
		for k in ENTRE + int(i == _pontos.size() - 2):
			var u := float(k) / ENTRE
			var resta := 1.0 - lerpf(a[2], b[2], u) / VIDA
			for lado in 2:
				_fita.surface_set_color(Color(cor, clampf(resta, 0.0, 1.0) * (0.0 if lado == 0 else 0.45)))
				_fita.surface_add_vertex((a[lado] as Vector3).cubic_interpolate(b[lado], antes[lado], depois[lado], u))
	_fita.surface_end()
