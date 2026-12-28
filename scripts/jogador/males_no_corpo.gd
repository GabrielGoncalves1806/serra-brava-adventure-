extends Node3D
class_name MalesNoCorpo
# O mal (Males) que se vê em quem o tem: labareda, cristal de gelo, bolha de veneno, barro. No boneco; na 1ª pessoa, no antebraço e na beira de baixo da tela. Um desenho por mal em cada lugar, sem luz e sem sombra.

enum Onde { CORPO, BRACO, BEIRA }

const NASCE_S := 0.18
const ENCOLHE := 0.22      # do tempo dele: no fim encolhe até sumir
# junta, lugar nela, tamanho e quanto tomba pro lado (rad)
const FOGO := [["tronco", Vector3(.24, .5, 0), .6, -.3], ["tronco", Vector3(-.24, .5, 0), .55, .3], ["tronco", Vector3(.1, .2, -.3), .75, 0.0], ["tronco", Vector3(-.12, .4, -.3), .6, 0.0],
	["ante_d", Vector3(-.05, -.2, .02), .42, .4], ["braco_e", Vector3(.07, -.22, 0), .45, -.4], ["coxa_e", Vector3(.07, -.3, .1), .5, -.15], ["canela_d", Vector3(-.05, -.3, .1), .45, .15]]
const PE := [["canela_e", Vector3.ZERO, 1.0, 0.0], ["canela_d", Vector3.ZERO, 1.0, 0.0]]
const FOGO_NO_BRACO := [["ante", Vector3(-.03, .03, -.06), .17, .25], ["ante", Vector3(.04, .04, .03), .24, -.15], ["ante", Vector3(-.03, .05, .13), .28, .1], ["ante", Vector3(.03, .05, .24), .3, -.1]]
const GELO_NO_BRACO := [["ante", Vector3(0, .22, .02), .5, 0.0]]
const NA_BEIRA := 10        # peças, metade de cada lado
const SAI_DA_MOCHILA := 0.2 # m
const BOLHAS := 7
const BOLHAS_NO_BRACO := 4

static var _malhas := {}

var de: Males              # os de quem é o corpo; null = nenhum
var onde := Onde.CORPO
var com_mochila := false   # a grande, nas costas
var meia_tela := Vector2(1.3, 0.75)  # na BEIRA: meia largura e meia altura do que se vê a 1 m
var _t := 0.0
var _nos := {}             # &"fogo", &"gelo", &"lama", &"veneno" -> MultiMeshInstance3D
var _forca := {}           # -> 0 a 1
var postos := {}           # -> [onde está cada peça, contado daqui]

# juntas = nome -> nó, com este nó sendo filho de quem as contém.
func passar(dt: float, juntas: Dictionary) -> void:
	if de == null or not de.algum() and _nos.is_empty():
		return
	_t += dt
	for qual: StringName in [&"fogo", &"gelo", &"lama", &"veneno"] + ([&"teia"] if onde == Onde.BEIRA else []):  # no corpo, a teia é da TeiaNoPe
		var mal: StringName = &"lento" if qual in Males.LENTIDAO else qual
		var tem := de.tem(mal) and (mal == qual or de.veio == qual)
		_forca[qual] = move_toward(_forca.get(qual, 0.0), float(tem), dt / NASCE_S)
		if _forca[qual] <= 0.0:
			if _nos.has(qual):
				_nos[qual].visible = false
			continue
		if not _nos.has(qual):
			_nos[qual] = _fazer(qual)
		_nos[qual].visible = true
		postos[qual] = _por(qual, _nos[qual].multimesh.instance_count, smoothstep(0.0, 1.0, _forca[qual]) * (smoothstep(0.0, ENCOLHE, de.falta(mal)) * 0.8 + 0.2 if tem else 1.0), juntas)
		for k in postos[qual].size():
			_nos[qual].multimesh.set_instance_transform(k, postos[qual][k])

func _fazer(qual: StringName) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = malha(&"caco" if qual == &"gelo" and onde == Onde.BEIRA else &"torrao" if qual == &"lama" and onde == Onde.BEIRA else qual)
	m.multimesh.instance_count = NA_BEIRA if onde == Onde.BEIRA else _pontos(qual).size() if qual != &"veneno" else BOLHAS_NO_BRACO if onde == Onde.BRACO else BOLHAS
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-1.5, -1.0, -1.5), Vector3(3, 4.5, 3)) if onde != Onde.BEIRA else AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))  # as peças andam com o corpo
	if qual == &"fogo":
		m.material_override = Fogo.tinta_da_chama()
	if onde != Onde.CORPO:
		m.layers = MaoDePerto.CAMADA
	add_child(m)
	return m

func _pontos(qual: StringName) -> Array:
	if onde == Onde.BRACO:
		return FOGO_NO_BRACO if qual == &"fogo" else GELO_NO_BRACO
	return FOGO if qual == &"fogo" else PE

func _por(qual: StringName, quantas: int, forca: float, juntas: Dictionary) -> Array[Transform3D]:
	var lista: Array[Transform3D] = []
	for k in quantas:
		if onde == Onde.BEIRA:
			lista.append(_na_beira(qual, k, forca))
			continue
		if qual == &"veneno":
			lista.append(_bolha(k, quantas, forca))
			continue
		var p: Array = _pontos(qual)[k]
		var lugar: Vector3 = p[1]
		if com_mochila and p[0] == "tronco" and lugar.z < -.2:
			lugar.z -= SAI_DA_MOCHILA
		var no_corpo: Transform3D = global_transform.affine_inverse() * (juntas[p[0]] as Node3D).global_transform
		var tam := maxf(0.01, p[2] * forca)
		if qual == &"fogo":  # a labareda sobe sempre, por mais que o corpo tombe
			lista.append(Transform3D(Basis(Vector3.BACK, p[3]).scaled_local(Vector3(tam, tam * 1.15, tam)), no_corpo * lugar))
		else:
			lista.append(no_corpo * Transform3D(Basis.from_scale(Vector3.ONE * tam), lugar))
	return lista

# Cada uma nasce no corpo, cresce, sobe balançando e estoura.
func _bolha(k: int, de_quantas: int, forca: float) -> Transform3D:
	var u := fmod(_t * (0.42 + 0.05 * (k % 3)) + float(k) / de_quantas, 1.0)
	var giro := k * 2.399 + sin(_t * 1.7 + k) * 0.25
	var tam := (0.07 + 0.035 * (k % 3)) * smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.93, 1.0, u)) * forca
	var ali := Vector3(cos(giro) * .4, .45 + u * 1.85, sin(giro) * .32)
	if onde == Onde.BRACO:
		ali = Vector3(cos(giro) * .09, .02 + u * .3, -.06 + .08 * k)
		tam *= 0.42
	return Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, tam)), ali)

# A 1 m da lente: do canto (0) até perto do meio (1), de um lado e do outro. Maior no canto; o meio da tela fica livre.
func _na_beira(qual: StringName, k: int, forca: float) -> Transform3D:
	var lado := 1.0 if k % 2 == 0 else -1.0
	var u := float(k / 2) / (NA_BEIRA / 2.0)
	var ponto := Vector3(lado * meia_tela.x * (0.98 - 0.66 * u), -meia_tela.y, -1.0)
	if qual == &"veneno":
		var sobe := fmod(_t * (0.3 + 0.04 * (k % 3)) + k * 0.37, 1.0)
		var gordo := (0.07 - 0.03 * u) * smoothstep(0.0, 0.3, sobe) * (1.0 - smoothstep(0.92, 1.0, sobe)) * forca
		ponto = Vector3(lado * meia_tela.x * (0.95 - 0.28 * u + 0.03 * sin(_t * 2.0 + k)), meia_tela.y * (-1.0 + 1.35 * sobe), -1.0)
		return Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, gordo)), ponto)
	var tam := lerpf(0.62, 0.3, u) * (0.85 + 0.15 * (k % 3)) * maxf(0.01, forca)
	match qual:
		&"fogo":
			return Transform3D(Basis(Vector3.BACK, lado * 0.18 * (1.0 - u)).scaled_local(Vector3(tam, tam, tam * 0.4)), ponto + Vector3.DOWN * 0.06)
		&"gelo":
			return Transform3D(Basis(Vector3.BACK, lado * (0.75 - 0.7 * u)).scaled_local(Vector3.ONE * tam), ponto + Vector3.DOWN * 0.05)
		&"teia":  # em pé, de frente pra lente
			return Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, k * 0.9)).scaled_local(Vector3.ONE * tam * 0.75), ponto)
	return Transform3D(Basis(Vector3(0.3, 0.5, 1.0).normalized(), k * 1.3).scaled_local(Vector3.ONE * tam * 0.6), ponto)

# ---------- as malhas
static func malha(qual: StringName) -> Mesh:
	if qual == &"fogo":
		return Modelos.malha("chama")
	if qual == &"teia":
		return Mata.teia_no_chao()
	if not _malhas.has(qual):
		_malhas[qual] = {&"gelo": _gelo, &"lama": _lama, &"veneno": _redonda, &"caco": _caco, &"torrao": _torrao}[qual].call()
	return _malhas[qual]

# Contado do joelho: uma sola de gelo e os cristais cravados nela.
static func _gelo() -> ArrayMesh:
	var m := Molde.new()
	var cor := Color("#7fd4ff")
	m.caixa(Vector3(0, -.40, .05), Vector3(.24, .12, .36), cor.lightened(.3))
	for c: Array in [[Vector3(.05, -.36, .1), Vector3(.16, 0, .24), .07], [Vector3(.06, -.4, -.04), Vector3(.28, -.12, -.1), .065], [Vector3(-.05, -.38, .1), Vector3(-.17, -.05, .25), .065],
			[Vector3(-.06, -.4, -.04), Vector3(-.27, -.14, -.08), .06], [Vector3(0, -.38, .16), Vector3(0, -.12, .36), .06], [Vector3(0, -.38, -.1), Vector3(.02, .08, -.24), .075]]:
		_cristal(m, c[0], c[1], c[2], cor)
	return m.malha()

static func _cristal(m: Molde, pe: Vector3, ponta: Vector3, grosso: float, cor: Color) -> void:
	const LADOS := 5
	var eixo := (ponta - pe).normalized()
	var a := eixo.cross(Vector3.RIGHT if absf(eixo.y) > 0.9 else Vector3.UP).normalized()
	var b := eixo.cross(a)
	var meio := pe.lerp(ponta, 0.62)
	for k in LADOS:
		var u := (a * cos(k * TAU / LADOS) + b * sin(k * TAU / LADOS)) * grosso
		var v := (a * cos((k + 1) * TAU / LADOS) + b * sin((k + 1) * TAU / LADOS)) * grosso
		var tom := cor.lightened(0.16 * (k % 3)).darkened(0.1 * (k % 2))
		m.quadro(pe + u, pe + v, meio + v * 0.86, meio + u * 0.86, tom)
		m.triangulo(meio + u * 0.86, meio + v * 0.86, ponta, tom.lightened(0.25))

# Um cristal só, em pé, com um menor do lado.
static func _caco() -> ArrayMesh:
	var m := Molde.new()
	_cristal(m, Vector3.ZERO, Vector3(0, .8, 0), .13, Color("#7fd4ff"))
	_cristal(m, Vector3(.12, 0, .02), Vector3(.3, .45, .02), .09, Color("#7fd4ff"))
	return m.malha()

static func _torrao() -> ArrayMesh:
	var m := Molde.new()
	for c: Array in [[Vector3.ZERO, .5], [Vector3(.3, .1, 0), .3], [Vector3(-.2, .25, 0), .32]]:
		m.caixa(c[0], Vector3.ONE * c[1], Color("#5d5133").lightened(.3 - c[1] * .4), Basis.from_euler(Vector3(c[1], c[1] * 7.0, .4)))
	return m.malha()

# Barro grudado na bota.
static func _lama() -> ArrayMesh:
	var m := Molde.new()
	var cor := Color("#5d5133")
	m.caixa(Vector3(0, -.41, .05), Vector3(.25, .10, .38), cor)
	for c: Array in [[Vector3(.10, -.33, .12), .10], [Vector3(-.09, -.32, .02), .11], [Vector3(.02, -.33, .22), .09], [Vector3(.07, -.27, -.06), .08], [Vector3(-.05, -.34, -.12), .10]]:
		m.caixa(c[0], Vector3(c[1], c[1] * .8, c[1]), cor.lightened(.1 * (int(c[1] * 100.0) % 3)), Basis.from_euler(Vector3(.5, c[1] * 40.0, .3)))
	return m.malha()

# Vinte faces: clara de cima, escura embaixo.
static func _redonda() -> ArrayMesh:
	const F := 1.618
	var v := [Vector3(-1, F, 0), Vector3(1, F, 0), Vector3(-1, -F, 0), Vector3(1, -F, 0), Vector3(0, -1, F), Vector3(0, 1, F), Vector3(0, -1, -F), Vector3(0, 1, -F), Vector3(F, 0, -1), Vector3(F, 0, 1), Vector3(-F, 0, -1), Vector3(-F, 0, 1)]
	var m := Molde.new()
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var pra: Vector3 = (v[f[0]] + v[f[1]] + v[f[2]]).normalized()
		var cor := Color("#6cc42c").lerp(Color("#f2ffc4"), clampf(pra.dot(Vector3(-.4, .8, .45)), 0.0, 1.0) * .75).lerp(Color("#2f7a1f"), clampf(-pra.y, 0.0, 1.0) * .55)
		m.triangulo(v[f[0]].normalized(), v[f[2]].normalized(), v[f[1]].normalized(), cor)
	return m.malha()
