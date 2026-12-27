extends Node3D
class_name CogumeloGigante
# O cogumelo do bosque de outono: chapéu achatado, com o dobro da altura das árvores, em que se sobe pelos que quicam (CogumeloMola). É firme: de cima dele se olha o mundo.
# O corpo são blocos Formas.COGUMELO, e na beirada, onde o chapéu desce, meio bloco invisível (Formas.CORDA); o desenho é este nó, um só envio pra placa de vídeo.

const ALTO := 16             # onde se pisa, no meio do chapéu
const RAIO := 8.3
const HASTE := 2.0
const LADOS := 22
const LAMINAS := 36
const VINHO := Color("#8a3036")
const BEIRA := Color("#a8403a")
const CREME := Color("#f6e0b8")
const LAMINA := Color("#f2cf98")

# célula, contada do pé -> bloco.
static func blocos() -> Dictionary:
	var lista := {}
	for x in range(-9, 10):
		for z in range(-9, 10):
			var r := Vector2(x, z).length()
			if r < HASTE + 0.3:
				for y in ALTO:
					lista[Vector3i(x, y, z)] = Formas.COGUMELO
			if r < RAIO:
				lista[Vector3i(x, ALTO - 2, z)] = Formas.COGUMELO
			if r < 7.4:
				lista[Vector3i(x, ALTO - 1, z)] = Formas.COGUMELO if r < 6.2 else Formas.CORDA
	return lista

static func _pronto(longe: bool) -> Molde:
	return Molde.pronto(["cogumelo gigante", longe], func() -> Molde: return _fazer(longe))

# longe = pro Horizonte: só o vulto.
static func molde(longe := false) -> Molde:
	return _pronto(longe)

static func _fazer(longe: bool) -> Molde:
	var m := Molde.new()
	var lados := 10 if longe else LADOS
	var haste := PackedVector3Array([Vector3(0, -0.8, 0), Vector3(0.0, 0.5, 0), Vector3(0.12, 2.6, 0.05), Vector3(0.2, 6.2, -0.05), Vector3(0.1, 10.0, -0.02), Vector3(0, 13.0, 0), Vector3(0, 14.2, 0)])
	Torno.tubo(m, haste, PackedFloat32Array([3.7, 2.95, 2.35, 2.1, 2.0, 2.15, 2.7]), 7 if longe else 13, [CREME.darkened(0.22), CREME.darkened(0.14), CREME.darkened(0.08), CREME.darkened(0.04), CREME.darkened(0.06), CREME.darkened(0.12)], 0.06)
	# de cima pra baixo: é assim que a roda fica com a face pra fora
	Torno.roda(m, [[0.0, 16.1], [3.6, 16.04], [6.1, 15.85], [7.35, 15.35], [8.35, 14.75], [8.75, 14.05], [8.55, 13.5]], lados, [VINHO.darkened(0.05), VINHO, VINHO.lightened(0.05), BEIRA.lerp(VINHO, 0.35), BEIRA, BEIRA.darkened(0.12)], Transform3D(), 0.012)
	_laminas(m, 12 if longe else LAMINAS)
	for p: Array in [[0.4, 6.9, 0.95], [1.35, 5.0, 0.7], [2.0, 7.3, 0.7], [2.75, 5.9, 1.05], [3.6, 7.2, 0.8], [4.35, 4.4, 0.8], [4.95, 7.0, 1.0], [5.75, 5.2, 0.6], [0.95, 2.6, 0.6], [3.2, 2.9, 0.75], [5.3, 1.9, 0.5]]:
		_pinta(m, p[0], p[1], p[2], 5 if longe else 9)
	if longe:
		return m
	# a saia que sobrou de quando o chapéu abriu, rasgada na ponta
	Torno.roda(m, [[1.95, 11.5], [2.5, 11.15], [3.35, 10.3], [3.2, 10.2], [2.05, 10.8]], 13, [CREME, CREME.darkened(0.05), CREME.darkened(0.18), CREME.darkened(0.25)], Transform3D(), 0.10)
	for k in 4:  # os filhotes, em volta do pé
		var a := k * 1.6 + 0.9
		_filhote(m, Vector3(cos(a), 0, sin(a)) * (3.5 + 0.35 * (k % 3)), 0.55 + 0.22 * (k * 2 % 3))
	return m

# Por baixo do chapéu, as lâminas: da haste até a beirada, em dentes, uma face mais clara que a outra.
static func _laminas(m: Molde, quantas: int) -> void:
	for k in quantas:
		var a := TAU * k / quantas
		var b := TAU * (k + 0.5) / quantas
		var c := TAU * (k + 1) / quantas
		var pra := func(g: float, r: float, y: float) -> Vector3: return Vector3(cos(g) * r, y, sin(g) * r)
		m.quadro(pra.call(b, 2.4, 13.35), pra.call(b, 8.62, 13.4), pra.call(a, 8.62, 13.6), pra.call(a, 2.4, 14.15), LAMINA)
		m.quadro(pra.call(c, 2.4, 14.15), pra.call(c, 8.62, 13.6), pra.call(b, 8.62, 13.4), pra.call(b, 2.4, 13.35), LAMINA.darkened(0.16))

static func _altura_em(r: float) -> float:
	return lerpf(16.1, 15.85, r / 6.1) if r < 6.1 else lerpf(15.85, 15.35, (r - 6.1) / 1.25) if r < 7.35 else lerpf(15.35, 14.75, r - 7.35)

static func _pinta(m: Molde, a: float, r: float, raio: float, lados: int) -> void:
	var cai := (_altura_em(r - 0.4) - _altura_em(r + 0.4)) / 0.8
	var olha := Vector3(cos(a) * cai, 1.0, sin(a) * cai).normalized()
	Torno.roda(m, [[0.0, 0.15], [raio, -0.03]], lados, [CREME], Transform3D(Basis(Quaternion(Vector3.UP, olha)), Vector3(cos(a) * r, _altura_em(r) - 0.02, sin(a) * r)), 0.07)

static func _filhote(m: Molde, onde: Vector3, t: float) -> void:
	Torno.tubo(m, PackedVector3Array([onde + Vector3.DOWN * 0.2, onde + Vector3(0.05, 0.6, 0.02) * t, onde + Vector3(0.0, 1.25, 0) * t]), PackedFloat32Array([0.26 * t, 0.17 * t, 0.16 * t]), 5, [CREME.darkened(0.1), CREME])
	Torno.roda(m, [[0.0, 0.55], [0.42, 0.42], [0.68, 0.12], [0.62, -0.02], [0.0, 0.05]], 7, [VINHO, BEIRA, BEIRA, LAMINA], Transform3D(Basis(Vector3.BACK, 0.12).scaled(Vector3.ONE * t), onde + Vector3(0, 1.15, 0) * t), 0.05)

var _subiu := false

func _init(pe := Vector3i.ZERO) -> void:
	position = Vector3(pe) + Vector3(0.5, 0, 0.5)

func _ready() -> void:
	var no := MeshInstance3D.new()
	no.mesh = molde().malha()
	add_child(no)

func _physics_process(_dt: float) -> void:
	var j := Jogo.jogador
	if _subiu or j == null or j.corpo == null or not j.corpo.no_chao:
		return
	var p := j.corpo.position - position
	if p.y > ALTO - 1.2 and Vector2(p.x, p.z).length() < RAIO + 0.5:
		_subiu = true
		Eventos.fez.emit("subiu:cogumelo", 1)
