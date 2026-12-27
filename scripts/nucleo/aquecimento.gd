extends Node3D
class_name Aquecimento
# No OpenGL (o celular), o motor só prepara o desenho de um material na primeira vez que ele aparece, e o jogo para enquanto isso: no meio da luta eram de meio a um segundo e meio.
# Aqui cada efeito aparece uma vez assim que a partida abre, atrás da tela de carregar, miúdo demais pra se ver: com e sem luz do lado, no sol e no escuro da caverna, que pro motor são quatro desenhos diferentes.
# O preparo fica guardado no aparelho: cada tinta nova pesa só na primeira abertura depois de instalar.
# Efeito novo com material dele = uma linha em `_efeitos`.

const MIUDO := 0.0005      # m
const NA_LUZ := 1.5        # m da lente
const LONGE_DA_LUZ := 30.0
const FICA := 3            # quadros

static var _tintas: Array[Material] = []  # ficam guardadas: material padrão que ninguém usa mais, o motor joga fora o preparo dele
static var _em_monte: Array[Material] = [] # os que também se desenham em partículas

var aos_poucos := false  # nasce tudo escondido, e quem monta a partida mostra uma por quadro
var _grupos: Array[Array] = []  # os quatro casos de cada tinta
var _quadros := 0

static func precisa() -> bool:
	return DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "gl_compatibility"

# Um de cada efeito que só aparece jogando.
static func _efeitos() -> Array[Node]:
	var runa: Array[Dictionary] = [{"onde": Vector3.ZERO, "face": Vector3i.UP, "em": 0.0, "dura": -1.0, "sobe": 0.0}]
	return [MarcaNoChao.new(), Tontura.new(1.0), SoproDeFogo.new(), Selo.new(runa), Fogo.da_fogueira()]

static func colher() -> void:
	if not _tintas.is_empty():
		return
	for no in _efeitos():
		_colher_de(no)
		no.free()
	for tinta: Material in [MarcaDeGolpe.tintas()[0], PontoFraco.tinta_do_clarao(), Sapo.tinta_da_lingua(), Rastro.tinta(), Malha.material_vivo(), LagoDaRavina.pele(),
			Animal.branco(),  # o clarão de quem apanha, e do mesmo jeito a brasa da garganta do dragão
			MalhaChunk.material_chao()]:  # a da serra e da neve: em volta da casa pode não ter nenhuma
		_guardar(_tintas, tinta)
	for tinta: Material in [Malha.material(), Lascas.fofo(), Bolota.material(1.4, 1.0), ParedeQueSopra.tinta_do_po()]:
		_guardar(_em_monte, tinta)

static func _colher_de(no: Node) -> void:
	for filho in no.get_children():
		_colher_de(filho)
	if no is MultiMeshInstance3D or no is CPUParticles3D:
		_guardar(_em_monte, no.material_override if no.material_override != null else (no.multimesh.mesh if no is MultiMeshInstance3D else no.mesh).surface_get_material(0))
	elif no is MeshInstance3D:
		_guardar(_tintas, no.material_override)
		for k in no.mesh.get_surface_count() if no.mesh != null else 0:
			_guardar(_tintas, no.mesh.surface_get_material(k))

static func _guardar(onde: Array[Material], tinta: Material) -> void:
	if tinta != null and not onde.has(tinta):
		onde.append(tinta)

# Preso na câmera: onde quer que ela olhe, estão na frente.
func _ready() -> void:
	colher()
	var forma := BoxMesh.new()
	forma.size = Vector3.ONE * MIUDO
	var casos := [[NA_LUZ, 1], [NA_LUZ, Mundo.SEM_SOL], [LONGE_DA_LUZ, 1], [LONGE_DA_LUZ, Mundo.SEM_SOL]]
	for tinta in _tintas:
		_grupos.append([])
		for par: Array in casos:
			var m := MeshInstance3D.new()
			m.mesh = forma
			_por(m, tinta, par[0], par[1])
	for tinta in _em_monte:
		_grupos.append([])
		for par: Array in casos:
			var m := MultiMeshInstance3D.new()
			m.multimesh = MultiMesh.new()
			m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			m.multimesh.use_colors = true
			m.multimesh.use_custom_data = true
			m.multimesh.mesh = forma
			m.multimesh.instance_count = 1
			m.multimesh.set_instance_transform(0, Transform3D())
			_por(m, tinta, par[0], par[1])
	_grupos.append([])
	for par: Array in casos:
		var letra := Label3D.new()  # o número do altar, e o "z" do ogro dormindo: a tinta é do motor
		letra.text = "z"
		letra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		letra.pixel_size = MIUDO / 32.0
		_por(letra, null, par[0], par[1])
	var luz := OmniLight3D.new()
	luz.omni_range = 1.0
	luz.light_energy = 0.01
	luz.position.z = -NA_LUZ
	add_child(luz)

func _por(m: GeometryInstance3D, tinta: Material, longe: float, camada: int) -> void:
	m.layers = camada
	m.material_override = tinta
	m.position.z = -longe
	m.visible = not aos_poucos
	_grupos.back().append(m)
	add_child(m)

func quantas() -> int:
	return _grupos.size()

func mostrar(qual: int) -> void:
	for m: GeometryInstance3D in _grupos[qual]:
		m.visible = true

func _process(_dt: float) -> void:
	if aos_poucos:
		return
	_quadros += 1
	if _quadros > FICA:
		queue_free()
