extends MovelDeMasmorra
class_name GeloDoVao
# A parede fina de gelo que fecha um vão da geleira. Só o fogo do dragão, pego num braseiro, derrete: basta chegar perto com ele na mão. Derretida, não volta.

const PERTO := 2.3           # m, do meio do vão a quem traz o fogo, contados na direção dele
const DERRETE_S := 1.5
const PASSOS := 10

static var _feitos := {}     # [larga, alta, passo] -> [a parede, os fios de brilho]

static var _pele: StandardMaterial3D

var porta := -1
var _p := 0.0                # quanto já derreteu; começou, vai até o fim
var _passo := -1
var _tam := Vector2i.ZERO
var _no_x := false           # a parede vai ao longo do x

static func chave(qual: int) -> String:
	return "gelo %d" % qual

func por(da: Masmorra, qual: int) -> void:
	masmorra = da
	porta = qual
	var v := da.planta.portas[qual]
	_tam = Alvenaria.VAO.get(v.liga, Alvenaria.VAO_COMUM)
	_no_x = Lote.girar(Vector3i(v.lado.x, 0, v.lado.y), da.giro).z != 0
	sala = v.ate
	configurar("gelo_do_vao", da.no_mundo(v.onde))

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.rotation.y = 0.0 if _no_x else PI / 2.0
	_corpo.material_override = pele()
	add_child(_corpo)
	_movel.material_override = Malha.material_aceso()
	_movel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.add_child(_movel)
	_desenhar()

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for k in range(-_tam.x, _tam.x + 1):
		for y in _tam.y:
			lista.append(celula + (Vector3i(k, y, 0) if _no_x else Vector3i(0, y, k)))
	return lista

func caixa() -> AABB:
	var t := Vector3(_tam.x * 2 + 1, _tam.y, 0.6) if _no_x else Vector3(0.6, _tam.y, _tam.x * 2 + 1)
	return AABB(position - Vector3(t.x / 2.0, 0, t.z / 2.0), t)

func tapa(_c: Vector3i) -> bool:
	return _p < 1.0

func usado() -> bool:
	return _p >= 1.0

func texto_acao() -> String:
	return ""

func _tem_vida() -> bool:
	return true

# A tocha comum chia e não resolve; o resto resvala. A fala diz do que ele precisa.
func golpear(item: StringName, quem: Jogador = null) -> String:
	if _p > 0.0:
		return ""
	Sons.tocar("apaga_lanterna" if item == &"tocha" else "gelo_racha", position + Vector3.UP)
	if quem != null and quem.segunda() == &"tocha" or item == &"tocha":
		return "O fogo da tocha é pouco pra esse gelo. O dos braseiros daqui é de dragão"
	return "Gelo duro feito pedra. Só fogo de dragão derrete, e os braseiros daqui têm"

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	if _p <= 0.0 and not Jogo.pessoas.any(func(q: Pessoa) -> bool: return is_instance_valid(q) and q is Jogador and (q as Jogador).chama.acesa() and encosta(q.corpo.position)):
		return
	if _p <= 0.0:
		Sons.tocar("gelo_racha", position + Vector3.UP * 1.5)
	_p = minf(1.0, _p + dt / DERRETE_S)
	if _p >= 1.0:
		_acabar()
	else:
		_desenhar()

func encosta(p: Vector3) -> bool:
	var falta := p - position
	var de_frente := absf(falta.z if _no_x else falta.x)
	var de_lado := absf(falta.x if _no_x else falta.z)
	return de_frente < PERTO and de_lado < _tam.x + 1.0 and falta.y > -1.5 and falta.y < _tam.y

func _acabar() -> void:
	masmorra.estado.ligadas[chave(porta)] = true
	Sons.tocar("gelo_cai", position)
	if is_inside_tree():
		for k in 5:
			Lascas.do_bloco(get_parent(), Mundo.Bloco.GELO, position + Vector3(k - 2.0 if _no_x else 0.0, 0.4, 0.0 if _no_x else k - 2.0) * 0.6, Vector3.UP, true)
	var grade: PortaDeMasmorra = masmorra.vivas.portas.get(porta)
	if grade != null:  # o vão agora é só dela: sem isto a sala não trancava mais
		grade.fincar(_mundo)
	else:
		for c in celulas():
			_mundo.desocupou.emit(c)
	masmorra.vivas.moveis.erase(self)
	arrancar()

func _desenhar() -> void:
	var passo := int(_p * PASSOS)
	if passo == _passo or _corpo == null:
		return
	_passo = passo
	var feito := desenho(_tam.x * 2 + 1, _tam.y, passo)
	_corpo.mesh = feito[0]
	_movel.mesh = feito[1]

# Guarda um azul próprio, como o bloco de gelo: na luz laranja do fogo ele ficava verde.
static func pele() -> StandardMaterial3D:
	if _pele == null:
		_pele = StandardMaterial3D.new()
		_pele.vertex_color_use_as_albedo = true
		_pele.vertex_color_is_srgb = true
		_pele.roughness = 0.35
		_pele.emission_enabled = true
		_pele.emission = Color(0.10, 0.30, 0.42)
	return _pele

static func desenho(larga: int, alta: int, passo: int) -> Array:
	var qual := [larga, alta, passo]
	if not _feitos.has(qual):
		_feitos[qual] = _parede(larga, alta, float(passo) / PASSOS)
	return _feitos[qual]

# Lâminas de gelo em pé, encostadas, que sobem do chão e descem do teto. Derretendo, afinam, encurtam pelo meio e deixam a poça.
# Os fios brilham sozinhos: na luz laranja do fogo, sem eles, o gelo parece madeira.
static func _parede(larga: int, alta: int, p: float) -> Array:
	var m := Molde.new()
	var fios := Molde.new()
	var cores := [Color("#5fb9e6"), Color("#8fd8fb"), Color("#469fd2"), Color("#77caf2")]
	var n := larga * 2 + 1
	var fino := 1.0 - 0.75 * p
	for k in n:
		var x := (k + 0.5) * (larga + 0.3) / n - (larga + 0.3) / 2.0
		var z := 0.13 * sin(k * 2.3)
		var alto := alta * lerpf(0.86 + 0.13 * absf(sin(k * 1.9 + 0.6)), 0.12 + 0.1 * (k % 3), p)
		Torno.tubo(m, PackedVector3Array([Vector3(x, -0.05, z), Vector3(x + 0.03 * sin(k), alto * 0.45, z * 0.6), Vector3(x + 0.05 * cos(k * 1.7), alto * 0.8, z * 0.3), Vector3(x + 0.09 * sin(k * 3.1), alto, 0)]),
			PackedFloat32Array([0.34 + 0.1 * p, 0.29 * fino, 0.21 * fino, 0.0]), 5, [cores[k % 4], cores[(k + 1) % 4], cores[(k + 3) % 4]], 0.25)
		for lado: float in [-1.0, 1.0]:
			var de := Vector3(x + 0.1 * sin(k * 2.0), alto * (0.18 + 0.06 * (k % 3)), z + lado * 0.29 * fino)
			var ate := Vector3(x + 0.05 * cos(k * 1.7), alto * (0.62 + 0.08 * (k % 2)), z * 0.5 + lado * 0.24 * fino)
			fios.viga(de, ate, 0.035, 0.035, Color("#c9f4ff"))
	for k in n + 1:
		var x := k * (larga + 0.2) / n - (larga + 0.2) / 2.0
		var desce := alta * lerpf(0.62 + 0.25 * absf(cos(k * 2.7)), 0.16 + 0.08 * (k % 2), p)
		Torno.tubo(m, PackedVector3Array([Vector3(x, alta + 0.06, -0.1), Vector3(x, alta - desce * 0.5, -0.07), Vector3(x + 0.05 * sin(k * 2.0), alta - desce, 0)]),
			PackedFloat32Array([0.32, 0.22 * fino, 0.0]), 5, [cores[(k + 2) % 4], cores[k % 4]], 0.3)
	return [m.malha(), fios.malha()]
