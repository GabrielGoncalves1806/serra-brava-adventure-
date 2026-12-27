extends MeshInstance3D
class_name SoproDeFogo
# O jato de fogo do dragão: sai da boca, desce e corre a faixa até onde o golpe chegou. Um desenho só, de línguas facetadas que o shader move; nada transparente, e luz sem sombra.

const QUANTAS := [120, 46, 40, 44, 40]   # jato, miolo, brasa, labareda no chão, chão em brasa
const CORRE := 19.0        # m/s
const FICA_S := 1.25       # depois que ele fecha a boca, o chão ainda queima um pouco
const NA_COLUNA := 1.15    # m do chão em que o jato pega nela

static var _malha: ArrayMesh

var _ha := 0.0
var _parou := 99.0
var _saiu := 0.0           # quantas vezes o jato inteiro já se renovou: só cresce, senão a língua anda pra trás quando ele estica
var _vai := 0.0
var _na_coluna := 0.0
var _pe := Vector3.ZERO
var _rumo := Vector3.FORWARD
var _total := 1.0
var _tinta := ShaderMaterial.new()
var _luz := OmniLight3D.new()

func _init() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-24, -3, -24), Vector3(48, 14, 48))
	if _malha == null:
		_malha = _linguas()
	mesh = _malha
	_tinta.shader = load("res://scripts/sistemas/sopro_de_fogo.gdshader")
	material_override = _tinta
	_luz.light_color = Color("#ff9a3c")
	_luz.omni_range = 12.0
	_luz.top_level = true
	add_child(_luz)

# Cada língua é um fuso de três lados: raiz em bico, barriga perto dela, ponta comprida. A brasa é o mesmo fuso, miúdo, e o chão aceso é ele achatado.
static func _linguas() -> ArrayMesh:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 31
	var pontos := PackedVector3Array()
	var faces := PackedVector2Array()
	var dela := PackedFloat32Array()
	for tipo in QUANTAS.size():
		for n: int in QUANTAS[tipo]:
			var meu := [(n + sorte.randf() * 0.7) / QUANTAS[tipo], sorte.randf(), float(tipo), sorte.randf()]
			for k in 3:
				var a := Vector3(cos(k * TAU / 3.0), sin(k * TAU / 3.0), 0.3)
				var b := Vector3(cos((k + 1) * TAU / 3.0), sin((k + 1) * TAU / 3.0), 0.3)
				for v: Vector3 in [a, b, Vector3(0, 0, 1), b, a, Vector3.ZERO]:
					pontos.append(v)
					faces.append(Vector2(k / 2.0, 0))
					dela.append_array(meu)
	var tudo := []
	tudo.resize(Mesh.ARRAY_MAX)
	tudo[Mesh.ARRAY_VERTEX] = pontos
	tudo[Mesh.ARRAY_TEX_UV] = faces
	tudo[Mesh.ARRAY_CUSTOM0] = dela
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tudo, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m

# aceso = está cuspindo; vai = até quantos m do pé dele o fogo já chegou; coluna = parou numa; direto = de cima, abrindo em roda de `raio` m onde bate
func passar(aceso: bool, boca: Vector3, pe: Vector3, rumo: Vector3, vai: float, dt: float, coluna := false, direto := false, raio := 2.0) -> void:
	if aceso:
		if _parou > 0.0:   # começou agora
			_ha = 0.0
			_saiu = 0.0
			_na_coluna = 0.0
		_parou = 0.0
		_pe = pe
		_rumo = rumo
		_vai = vai
	elif _parou < 90.0:
		_parou += dt
	visible = aceso or _parou < FICA_S
	_luz.visible = visible
	if not visible:
		return
	_ha += dt
	global_position = _pe
	if aceso:
		_mirar(boca - _pe, dt, coluna, direto, raio)
	_saiu += dt * CORRE / _total
	_tinta.set_shader_parameter(&"saiu", _saiu)
	if aceso:
		_tinta.set_shader_parameter(&"fechou", _saiu)
	_tinta.set_shader_parameter(&"ha", _ha)
	_tinta.set_shader_parameter(&"parou", _parou)
	_luz.global_position = _pe + _rumo * (_vai * 0.6) + Vector3.UP * 1.8
	_luz.light_energy = (3.2 + 0.6 * sin(_ha * 31.0) + 0.4 * sin(_ha * 47.0)) * (1.0 if aceso else maxf(0.0, 1.0 - _parou / FICA_S))

# Onde o jato encosta. No chão, é cada vez mais longe da boca, que sobe com ele; depois corre a faixa até onde o golpe chegou.
func _mirar(boca: Vector3, dt: float, coluna: bool, direto: bool, raio: float) -> void:
	_na_coluna = move_toward(_na_coluna, 1.0 if coluna else 0.0, dt / 0.12)
	var frente := maxf(boca.dot(_rumo), 0.0)
	var toca := maxf(_vai, 0.8) if direto else frente + 1.0 + 1.9 * smoothstep(4.0, 15.0, _vai)
	var encosta := (_rumo * toca + Vector3.UP * 0.1).lerp(_rumo * maxf(_vai, frente + 0.4) + Vector3.UP * NA_COLUNA, _na_coluna)
	var desce := (encosta - boca).length()
	var chegou := clampf(_vai / toca, 0.15, 1.0)
	var corre := raio if direto else lerpf(maxf(_vai - toca, 0.0), 1.6, _na_coluna)
	_total = desce * chegou + (corre if chegou >= 1.0 or _na_coluna > 0.0 else 0.0)
	for par: Array in [[&"boca", boca], [&"encosta", encosta], [&"rumo", _rumo], [&"total", _total], [&"vai", _vai], [&"direto", 1.0 if direto else 0.0], [&"raio", raio], [&"coluna", _na_coluna]]:
		_tinta.set_shader_parameter(par[0], par[1])
