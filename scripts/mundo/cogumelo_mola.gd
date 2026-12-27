extends Node3D
class_name CogumeloMola
# Um cogumelo de chapéu fofo, que afunda e joga pra cima quem pisa nele. O pé e o chapéu são blocos Formas.COGUMELO, que ninguém quebra; o desenho é este nó.
# Usa a mesma conta do trampolim de gosma (Mola), um pouco mais forte: um chapéu fica três blocos acima do outro.

const SOBE := 15.4           # m/s: quase cinco blocos
const DESCANSA_S := 0.18
const LONGE := 40.0          # m: daqui pra lá ele não se mexe
const CHAPEU := [Color("#b84a3c"), Color("#aa403a"), Color("#96363a"), Color("#8a3036"), Color("#e9d3b0")]  # do alto pra baixo
const PE := Color("#f4deb6")
const PINTA := Color("#f4e6cb")

var _raio := 2.0
var _alto := 1
var _chapeu: MeshInstance3D
var _em := 0.0
var _afunda := 0.0           # 1 = acabou de ser pisado
var _caindo := {}            # quem -> com que velocidade vinha

# ---- a parte dos blocos: só conta

# célula, contada do pé -> bloco. O chapéu é uma camada só, e em cima dele se pisa em `alto`.
static func blocos(alto: int, raio: float) -> Dictionary:
	var lista := {}
	for y in alto:
		lista[Vector3i(0, y, 0)] = Formas.COGUMELO
	var n := ceili(raio)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			if Vector2(x, z).length() < raio:
				lista[Vector3i(x, alto - 1, z)] = Formas.COGUMELO
	return lista

static func molde(_v: PackedByteArray) -> Molde:
	return Molde.new()

static func caixas(_v: PackedByteArray) -> Array[AABB]:
	return [AABB(Vector3.ZERO, Vector3.ONE)]

# Quem está em cima deste chapéu, em `meio` (onde se pisa, no centro dele)?
static func em_cima(p: Vector3, meio: Vector3, raio: float) -> bool:
	return Vector2(p.x - meio.x, p.z - meio.z).length() < raio + 0.6 and p.y - meio.y > -0.1 and p.y - meio.y < 0.5

# vinha = m/s em que caía, negativo.
static func impulso(vinha: float) -> float:
	return clampf(-vinha * Mola.DEVOLVE, SOBE, Mola.TETO)

# ---- a parte que se vê

func _init(pe := Vector3i.ZERO, alto := 1, raio := 2.0) -> void:
	position = Vector3(pe) + Vector3(0.5, 0, 0.5)
	_alto = alto
	_raio = raio

func _ready() -> void:
	var torto := Vector3(sin(position.x * 3.1), 0, cos(position.z * 2.3)) * minf(0.05 * _alto, 0.38)
	var haste := Molde.new()
	var grosso := 0.30 + 0.022 * _alto
	Torno.tubo(haste, Torno.curva(PackedVector3Array([Vector3.DOWN * 0.3, Vector3(0, _alto * 0.3, 0) + torto, Vector3(0, _alto * 0.7, 0) + torto * 0.6, Vector3(0, _alto - 0.3, 0)]), 1),
		PackedFloat32Array([grosso * 1.7, grosso, grosso * 0.9, grosso * 1.2]), 6, [PE.darkened(0.12), PE.darkened(0.05), PE])
	if _alto > 2:  # a saia dele
		Torno.roda(haste, [[grosso * 0.9, _alto - 1.0], [grosso * 2.2, _alto - 1.35], [grosso * 0.9, _alto - 1.25]], 7, [PE, PE.darkened(0.2)], Transform3D(Basis(), torto * 0.4), 0.18)
	_por(haste, Vector3.ZERO)
	_chapeu = _por(_do_chapeu(), Vector3.UP * (_alto - 0.62))
	set_physics_process(Jogo.mundo != null)

# Contado de onde ele encosta na haste: o de cima fica em 0,62.
func _do_chapeu() -> Molde:
	var m := Molde.new()
	var r := _raio + 0.12
	Torno.roda(m, [[0.0, 0.70], [r * 0.52, 0.63], [r * 0.93, 0.42], [r * 1.05, 0.10], [r * 0.92, -0.06], [0.0, 0.10]], 12, CHAPEU, Transform3D(), 0.035)
	for k in 24:  # as lâminas de baixo, uma clara e uma escura
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		m.triangulo(Vector3(cos(b) * r * 0.97, -0.05, sin(b) * r * 0.97), Vector3(cos(a) * r * 0.97, -0.05, sin(a) * r * 0.97), Vector3(0, -0.02, 0), CHAPEU[4].darkened(0.14 * (k % 2)))
	var de := position.x + position.z
	for k in 7:
		var a := k * 2.4 + de
		var longe := r * (0.0 if k == 0 else 0.42 + 0.13 * (k % 3))
		var cai := 0.70 - 0.30 * pow(longe / r, 2.2)
		var olha := Vector3(cos(a) * longe / r * 0.45, 1.0, sin(a) * longe / r * 0.45).normalized()
		Torno.roda(m, [[0.0, 0.07], [0.19 + 0.07 * (k % 3), -0.01]], 6, [PINTA], Transform3D(Basis(Quaternion(Vector3.UP, olha)), Vector3(cos(a) * longe, cai - 0.02, sin(a) * longe)))
	return m

func _por(m: Molde, onde: Vector3) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = m.malha()
	no.position = onde
	add_child(no)
	return no

func _physics_process(dt: float) -> void:
	if Jogo.jogador == null or Jogo.jogador.corpo == null or Jogo.jogador.corpo.position.distance_to(position) > LONGE:
		return
	_em -= dt
	if _afunda > 0.0:
		_afunda = move_toward(_afunda, 0.0, dt * 2.6)
		var u := _afunda * cos(_afunda * 9.0)
		_chapeu.scale = Vector3(1.0 + 0.10 * u, 1.0 - 0.5 * u, 1.0 + 0.10 * u)
	var meio := position + Vector3.UP * _alto
	for quem: Pessoa in Jogo.pessoas:
		if not is_instance_valid(quem) or quem.corpo == null:
			continue
		var corpo := quem.corpo
		if _em <= 0.0 and corpo.no_chao and em_cima(corpo.position, meio, _raio):
			corpo.velocidade_y = impulso(float(_caindo.get(quem, 0.0)))
			corpo.no_chao = false
			_em = DESCANSA_S
			_afunda = 1.0
			Sons.tocar("trampolim", meio, 1.0 + 0.12 * (corpo.velocidade_y - SOBE) / (Mola.TETO - SOBE))
			if quem == Jogo.jogador:
				Eventos.fez.emit("quicou", 1)
		_caindo[quem] = corpo.velocidade_y
