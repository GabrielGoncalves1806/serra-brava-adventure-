extends MeshInstance3D
class_name Rachadura
# O bloco que está apanhando racha: riscos que saem do meio de cada face e crescem a cada golpe, até ele quebrar.

const ETAPAS := 8
const FORA := 0.006      # m pra fora da face
const LARGO := 0.055     # m, no começo do risco
const RISCOS := 6        # por face
const PEDACOS := 4       # dobras de cada risco
const FUNDO := Color("#15110e")
const QUINA := Color("#d9d4ca")  # a beirada lascada, que pega luz

static var _malhas: Array[ArrayMesh] = []  # uma por etapa

var etapa := 0           # 0 = inteiro
var _qual := Vector3i.MIN

func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

# quanto: 0 = inteiro, 1 = quebrou.
func mostrar(mundo: Mundo, bloco: Vector3i, quanto: float) -> void:
	etapa = 0 if quanto <= 0.0 or not mundo.solido(bloco) else clampi(ceili(quanto * ETAPAS), 1, ETAPAS)
	visible = etapa > 0
	if not visible:
		return
	if _malhas.is_empty():
		_desenhar()
	mesh = _malhas[etapa - 1]
	if bloco == _qual:
		return
	_qual = bloco
	position = Vector3(bloco) + Vector3.ONE * 0.5
	rotation.y = posmod(hash(bloco), 4) * PI / 2.0  # dois vizinhos não racham igual
	layers = mundo.camada(position)

static func _desenhar() -> void:
	var tinta := StandardMaterial3D.new()
	tinta.vertex_color_use_as_albedo = true
	tinta.vertex_color_is_srgb = true
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	tinta.roughness = 1.0
	tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	for e in range(1, ETAPAS + 1):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 7  # a mesma rachadura em toda etapa, cada vez maior
		for face: Basis in [Basis(), Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2), Basis(Vector3.RIGHT, -PI / 2), Basis(Vector3.RIGHT, PI / 2)]:
			_rachar(st, face, float(e) / ETAPAS, sorte)
		st.set_material(tinta)
		_malhas.append(st.commit())

# Uma face, no plano z = 0,5 antes de girar.
static func _rachar(st: SurfaceTool, face: Basis, quanto: float, sorte: RandomNumberGenerator) -> void:
	var meio := Vector2(sorte.randf_range(-0.12, 0.12), sorte.randf_range(-0.12, 0.12))
	var giro := sorte.randf() * TAU
	for r in RISCOS:
		var rumo := giro + TAU * r / RISCOS + sorte.randf_range(-0.35, 0.35)
		var tamanho := sorte.randf_range(0.5, 0.74)
		var comeca := r * 0.07  # um risco de cada vez, e o primeiro golpe já se vê
		var cresceu := pow(clampf((quanto - comeca) / (1.0 - comeca) * 1.15, 0.0, 1.0), 0.75)
		var de := meio
		for i in PEDACOS:
			var pra := rumo + sorte.randf_range(-0.6, 0.6)
			var ate := de + Vector2(cos(pra), sin(pra)) * tamanho / PEDACOS
			var parte := clampf(cresceu * PEDACOS - i, 0.0, 1.0)
			if parte > 0.0:
				var largo := LARGO * (0.55 + 0.45 * quanto)
				_risco(st, face, de, de.lerp(ate, parte), largo * (1.0 - 0.85 * i / PEDACOS), largo * (1.0 - 0.85 * (i + parte) / PEDACOS))
			de = ate

static func _risco(st: SurfaceTool, face: Basis, de: Vector2, ate: Vector2, largo_de: float, largo_ate: float) -> void:
	var lado := (ate - de).normalized().orthogonal() / 2.0
	_tira(st, face, de - lado * largo_de, ate - lado * largo_ate, de + lado * largo_de, ate + lado * largo_ate, FUNDO, FORA)
	_tira(st, face, de + lado * largo_de, ate + lado * largo_ate, de + lado * largo_de * 1.7, ate + lado * largo_ate * 1.7, QUINA, FORA)

static func _tira(st: SurfaceTool, face: Basis, a: Vector2, b: Vector2, c: Vector2, d: Vector2, cor: Color, fora: float) -> void:
	for p: Vector2 in [a, c, b, b, c, d]:
		st.set_color(cor)
		st.set_normal(face.z)
		var q := p.clampf(-0.5, 0.5)
		st.add_vertex(face * Vector3(q.x, q.y, 0.5 + fora))
