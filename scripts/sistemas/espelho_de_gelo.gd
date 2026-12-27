extends MovelDeMasmorra
class_name EspelhoDeGelo
# Um espelho de pé na sala dos espelhos (letra `e`). Cada toque gira um quarto de volta. Só a face lisa reflete; as costas seguram a luz. Quem corre a luz é o FarolDaGeleira.

const VIRA := 5.0            # rad/s
const ALTO := 1.15           # m do chão: por onde a luz passa

var volta := 0               # quartos de volta: a face olha pra 45° + 90° x volta, contados do +X pro +Z

func _visual() -> void:
	super()
	_corpo.mesh = _pe()
	_corpo.material_override = GeloDoVao.pele()
	_movel.mesh = _lamina()
	_movel.material_override = GeloDoVao.pele()
	_movel.position.y = ALTO
	var liso := MeshInstance3D.new()
	liso.mesh = _face()
	liso.material_override = Malha.material_aceso()
	liso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_movel.add_child(liso)
	_movel.rotation.y = _giro()

func _giro() -> float:
	var n := normal()
	return atan2(n.x, n.z)

func normal() -> Vector3:
	return Vector3(1, 0, 1).rotated(Vector3.UP, -volta * PI / 2.0).round()

# Pra onde a luz que vem andando em `d` sai; ZERO = bateu nas costas.
func reflete(d: Vector3i) -> Vector3i:
	var n := normal()
	if Vector3(d).dot(n) >= 0.0:
		return Vector3i.ZERO
	return Vector3i((Vector3(d) - n * Vector3(d).dot(n)).round())

func texto_acao() -> String:
	return "Girar o espelho" if not masmorra.estado.feitas.has(sala) else ""

func interagir(_quem: Node = null) -> void:
	if texto_acao() == "":
		return
	volta = (volta + 1) % 4
	Sons.tocar("alavanca", position)

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	_movel.rotation.y = rotate_toward(_movel.rotation.y, _giro(), dt * VIRA)

static func _pe() -> ArrayMesh:
	var m := Molde.new()
	Torno.tubo(m, PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.12, 0), Vector3(0, 0.3, 0), Vector3(0, 0.52, 0)]), PackedFloat32Array([0.4, 0.36, 0.16, 0.13]), 6, [Color("#469fd2"), Color("#5fb9e6"), Color("#8fd8fb")], 0.2)
	return m.malha()

# A moldura: um arco de pontas de gelo em volta da lâmina.
static func _lamina() -> ArrayMesh:
	var m := Molde.new()
	var cores := [Color("#5fb9e6"), Color("#8fd8fb"), Color("#469fd2")]
	for k in 10:
		var a := k * TAU / 10.0 + 0.15
		var p := Vector3(cos(a) * 0.4, sin(a) * 0.6, -0.03)
		Torno.tubo(m, PackedVector3Array([p * 0.92, p * 1.12, p * (1.34 + 0.1 * (k % 2))]), PackedFloat32Array([0.09, 0.075, 0.0]), 4, [cores[k % 3], cores[(k + 1) % 3]], 0.3)
	for k in 10:   # as costas, foscas
		var a := k * TAU / 10.0
		var b := (k + 1) * TAU / 10.0
		m.triangulo(Vector3(cos(a) * 0.4, sin(a) * 0.6, -0.06), Vector3(cos(b) * 0.4, sin(b) * 0.6, -0.06), Vector3(0, 0, -0.13), cores[2].darkened(0.25 + 0.05 * (k % 2)))
	return m.malha()

# A face lisa, com dois riscos de reflexo.
static func _face() -> ArrayMesh:
	var m := Molde.new()
	for k in 10:
		var a := k * TAU / 10.0
		var b := (k + 1) * TAU / 10.0
		m.triangulo(Vector3(cos(b) * 0.39, sin(b) * 0.58, 0.02), Vector3(cos(a) * 0.39, sin(a) * 0.58, 0.02), Vector3(0, 0, 0.03), Color("#2f6d8c") if k % 5 else Color("#3f84a6"))
	for x: float in [-0.1, 0.06]:
		m.quadro(Vector3(x - 0.02, 0.3, 0.04), Vector3(x + 0.05, 0.3, 0.04), Vector3(x - 0.12, -0.24, 0.04), Vector3(x - 0.19, -0.24, 0.04), Color("#9fd4ea"))
	return m.malha()
