extends Node3D
class_name Dourado
# O bicho dourado: um em cada UM_EM nasce assim, e solta o raro dele na certa. Só cor, luz e um tilintar: a vida, o golpe e o jeito são os de sempre.
# A cor é da malha, e não do material: serve pro corpo de peças e pro de pele inteira.

const UM_EM := 40
const TILINTA := [3.5, 6.0]  # s entre um toque e outro
const PERTO := 22.0          # m em que a tela avisa, uma vez
const FAISCAS := 4
const TONS := [Color("#6b3d0c"), Color("#d8901a"), Color("#ffcb3f"), Color("#fff0a8")]  # do escuro ao claro

static var _douradas: Dictionary = {}  # malha -> ela, dourada
var _bicho: Animal
var _pecas := []             # [a peça, a malha de antes, a dourada]
var _aceso := false
var _luz := OmniLight3D.new()
var _faiscas: Array[MeshInstance3D] = []
var _raio := 0.5
var _alto := 1.0
var _ha := 0.0
var _toca_em := 1.0
var _avisou := false

func _init(bicho: Animal) -> void:
	_bicho = bicho
	var caixa: Vector3 = bicho.dados()["caixa"]
	_raio = maxf(caixa.x, caixa.z) * 0.6
	_alto = caixa.y
	for m: MeshInstance3D in bicho._modelo.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh:
			_pecas.append([m, m.mesh, dourada(m.mesh)])
	_luz.light_color = Color("#ffc94a")
	_luz.light_energy = 1.1
	_luz.omni_range = 2.2 + _raio * 1.5
	_luz.shadow_enabled = false
	_luz.position.y = _alto + 0.5
	add_child(_luz)
	for i in FAISCAS:
		_faiscas.append(BrilhoRaro.faisca(TONS[2]))
		add_child(_faiscas[i])
	_acender(not bicho.disfarcado())

# A mesma malha, com cada cor trocada pelo tom de ouro da mesma claridade. O preto do olho e o branco do dente ficam.
static func dourada(malha: ArrayMesh) -> ArrayMesh:
	if not _douradas.has(malha):
		var nova := ArrayMesh.new()
		for s in malha.get_surface_count():
			var arr := malha.surface_get_arrays(s)
			var cores: Variant = arr[Mesh.ARRAY_COLOR]
			var de := malha.surface_get_material(s)
			if cores != null and de != Malha.material_aceso():  # o que já acende sozinho fica
				for i in cores.size():
					cores[i] = tom(cores[i])
				arr[Mesh.ARRAY_COLOR] = cores
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, malha.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
			nova.surface_set_material(s, Malha.material_polido() if de == Malha.material() else de)
		_douradas[malha] = nova
	return _douradas[malha]

static func tom(c: Color) -> Color:
	var v := c.get_luminance()
	if v < 0.07 or v > 0.9:
		return c
	var onde := clampf(pow(v, 0.65), 0.0, 0.999) * (TONS.size() - 1)
	var ouro: Color = TONS[int(onde)].lerp(TONS[int(onde) + 1], fposmod(onde, 1.0))
	ouro.a = c.a
	return ouro

# Pedra fingindo de pedra não brilha: só quando levanta.
func _acender(sim: bool) -> void:
	_aceso = sim
	visible = sim
	for p: Array in _pecas:
		if is_instance_valid(p[0]):
			(p[0] as MeshInstance3D).mesh = p[2] if sim else p[1]

func _process(dt: float) -> void:
	_ha += dt
	for i in FAISCAS:
		var sobe := fposmod(_ha * 0.5 + float(i) / FAISCAS, 1.0)
		var giro := _ha * 0.8 + TAU * i / FAISCAS
		_faiscas[i].position = Vector3(cos(giro) * _raio, _alto * (0.2 + sobe), sin(giro) * _raio)
		_faiscas[i].scale = Vector3.ONE * maxf(0.01, sin(sobe * PI) * 1.2)
	if _aceso == _bicho.disfarcado():
		_acender(not _aceso)
	if not _aceso:
		return
	_toca_em -= dt
	if _toca_em <= 0:
		_toca_em = randf_range(TILINTA[0], TILINTA[1])
		Sons.tocar("dourado", _bicho.corpo.position)
	if not _avisou and Jogo.jogador != null and Jogo.jogador.corpo.position.distance_to(_bicho.corpo.position) < PERTO and Jogo.fauna.a_vista(_bicho.corpo.position):
		_avisou = true
		Eventos.aviso.emit("Dourado à vista: " + CadernoDeBichos.nome(_bicho.especie))
