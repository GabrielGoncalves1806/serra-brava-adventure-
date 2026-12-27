extends MultiMeshInstance3D
class_name SoproDeFogo
# O fogo do dragão, em gomos: sai da boca, bate no chão e corre rente a ele até onde o golpe chegou. Só desenho, num desenho só: nada transparente, nada de luz com sombra.

const GOMOS := 72
const CORRE_S := 0.62     # um gomo, da boca até o fim
const APAGA_S := 0.45
const CORES: Array[Color] = [Color("#fff2a8"), Color("#ffc23f"), Color("#ff8a24"), Color("#e2501a"), Color("#8f2c14")]

var _aceso := 0.0         # 0 a 1
var _t := 0.0
var _boca := Vector3.ZERO
var _pe := Vector3.ZERO
var _rumo := Vector3.FORWARD
var _vai := 0.0
var _direto := false
var _luz := OmniLight3D.new()

func _init() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-24, -3, -24), Vector3(48, 14, 48))
	var gomo := SphereMesh.new()
	gomo.radius = 0.5
	gomo.height = 1.0
	gomo.radial_segments = 5
	gomo.rings = 2
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.vertex_color_use_as_albedo = true
	tinta.vertex_color_is_srgb = true
	gomo.material = tinta
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = gomo
	multimesh.instance_count = GOMOS
	_luz.light_color = Color("#ff9a3c")
	_luz.omni_range = 11.0
	_luz.top_level = true
	add_child(_luz)

# aceso = está cuspindo; vai = até quantos m do pé dele o fogo já chegou; direto = de cima, sem correr pelo chão: só abre em roda onde bate
func passar(aceso: bool, boca: Vector3, pe: Vector3, rumo: Vector3, vai: float, dt: float, direto := false) -> void:
	_t += dt
	_aceso = minf(1.0, _aceso + dt * 7.0) if aceso else maxf(0.0, _aceso - dt / APAGA_S)
	visible = _aceso > 0.0
	_luz.visible = visible
	if not visible:
		return
	if aceso:
		_boca = boca
		_pe = pe
		_rumo = rumo
		_vai = vai
		_direto = direto
	global_position = _pe
	var toca := _vai * 0.96 if _direto else minf(4.6, _vai)          # onde a língua de fogo encosta no chão
	var lado := _rumo.cross(Vector3.UP)
	_luz.global_position = _pe + _rumo * (_vai * 0.6) + Vector3.UP * 2.0
	_luz.light_energy = 3.0 * _aceso
	for k in GOMOS:
		var sorte := fposmod(k * 0.618, 1.0)
		var u := fposmod(_t / CORRE_S + k / float(GOMOS), 1.0)
		var anda := lerpf(0.0, _vai, u)
		var fora := (sorte - 0.5) * 2.0
		var alto := absf(sin(k * 2.4 + _t * 9.0))
		var p := lado * fora * lerpf(0.15, 1.05, smoothstep(0.0, 0.5, u)) + _rumo * anda + Vector3.UP * (0.25 + alto * lerpf(0.2, 0.9, u))
		if _direto and u > 0.7:  # a flor de fogo no chão
			p += Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (u - 0.7) / 0.3 * 2.0
		if anda < toca:
			p = (_boca - _pe).lerp(p, smoothstep(0.0, 1.0, anda / maxf(toca, 0.1)))
		var tam := lerpf(0.35, 1.25, smoothstep(0.0, 0.55, u)) * (1.0 - smoothstep(0.78, 1.0, u) * 0.75) * (0.7 + 0.5 * sorte) * _aceso
		var giro := Basis(Vector3(fora, 1.0, sorte).normalized(), _t * 6.0 + k)
		multimesh.set_instance_transform(k, Transform3D(giro.scaled(Vector3(tam, tam * 1.25, tam)), p))
		var tom := clampf(u * 0.75 + alto * 0.35 + (1.0 - _aceso) * 0.6, 0.0, 0.999) * (CORES.size() - 1)
		multimesh.set_instance_color(k, CORES[int(tom)].lerp(CORES[mini(int(tom) + 1, CORES.size() - 1)], fmod(tom, 1.0)))
