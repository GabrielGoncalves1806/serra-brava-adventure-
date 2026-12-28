extends RefCounted
class_name Lascas
# Pedacinhos low poly que voam quando se bate ou quebra alguma coisa.

const MADEIRA := ["#8f5a34", "#c39561", "#6f472a"]
const PEDRA := ["#9aa0a6", "#767b83", "#b1b5b9"]
const DE_OBJETO := {
	"arvore": ["#8f5a34", "#d8ae78", "#37854c", "#489a55"],
	"arvore_mata": ["#5b3a26", "#a9794c", "#3a7440", "#5a9447"],
	"pinheiro_neve": ["#5b3a26", "#ffffff", "#dbe8f5", "#2a5a58"],
	"arvore_outono": ["#eadbc0", "#c9b48e", "#e0a32e", "#c98a22"],
	"bordo": ["#d9c4a4", "#b89c78", "#c4552b", "#8f3634"],
	"meia_dourada": ["#eadbc0", "#e0a32e", "#c98a22"],
	"meia_bordo": ["#d9c4a4", "#c4552b", "#8f3634"],
	"palmeira": ["#a9764a", "#5f9a45", "#86b552"],
	"cacto": ["#5b9367", "#71a774", "#ef7fa6"],
	"arbusto_seco": ["#9a7348", "#c49a5e", "#b9a45a"],
	"veio_turquesa": ["#2fb5a6", "#7fe6d6", "#a8452f"],
	"pote": ["#c9774b", "#a65a38", "#ecd2a4"],
	"pedra_vermelha": ["#b5472f", "#dc8449", "#e9bf8d"],
	"arvore_brejo": ["#4a3528", "#6b5240", "#6f7a38"],
	"escada_corda": ["#c2a169", "#8a5d38", "#a87547"],
	"tronco": ["#6b4a30", "#c39561", "#6f8a3a"],
	"pedra_neve": ["#767f8f", "#ffffff", "#c3d6ea"],
	"arbusto": ["#3f8541", "#5aa04c"],
	"meia_arvore": ["#8f5a34", "#37854c", "#489a55"],
	"meia_mata": ["#5b3a26", "#1f5a34", "#2f6e3c"],
	"meia_pinheiro": ["#5b3a26", "#ffffff", "#2a5a58"],
	"meia_brejo": ["#4a3528", "#6b5240", "#6f7a38"],
	"meia_arbusto": ["#3f8541", "#5aa04c"],
	"pedra": PEDRA,
	"veio_cobre": ["#858a92", "#ee7a22", "#ffa238", "#ffe08c"],
	"veio_estanho": ["#7c828c", "#8fe0fa", "#dcfbff", "#3f8fb0"],
	"veio_ferro": ["#7b7981", "#7a3a30", "#97503f", "#ffe9dc"],
	"veio_carvao": ["#7b7f87", "#1f2440", "#39427a", "#a9bcff"],
	"fogueira": ["#8f949b", "#553521", "#ff8a2e"],
	"fornalha": PEDRA,
	"fornalha_eletrica": ["#9aa0a6", "#e07a34", "#5f7f94"],
	"cristal_luz": ["#8f7bff", "#c3b2ff", "#3a3550"],
	"pote_vagalume": ["#cfeef2", "#d8ff5a", "#a8713f"],
	"pote_borboleta": ["#cfeef2", "#ff9a3c", "#5aa9ff"],
	"lampiao": ["#58626a", "#8f7bff"],
	"quebrador": ["#b07a45", "#b98232", "#6a4227"],
	"colocador": ["#b07a45", "#b98232", "#cdb27a"],
	"quadro_forca": ["#b98232", "#2f5d52", "#74492b"],
	"moinho": ["#94643c", "#d9b382", "#e8bd68"],
	"funil": ["#94643c", "#e8bd68", "#80502e"],
	"triturador": ["#4b535b", "#77828b", "#f0a440"],
	"portal": ["#f0a440", "#d9713a", "#4b535b"],
	"composteira": ["#94643c", "#452d1e", "#5c9c3c"],
	"filtro": ["#66717a", "#b98232", "#b07a45"],
	"gerador": ["#5f8a78", "#e07a34", "#454d54"],
	"bomba": ["#5f8a78", "#e07a34", "#454d54"],
	"esteira": ["#66717a", "#2f3438", "#ffcb3d"],
	"mesa_pedreiro": ["#9da2a8", "#c9a06a", "#5b3c25"],
	"parede": ["#c9a06a", "#5b3c25", "#d2ab76"],
	"parede_porta": ["#c9a06a", "#5b3c25", "#a8794a"],
	"parede_janela": ["#c9a06a", "#5b3c25", "#54785a"],
	"porta": ["#a8794a", "#5b3c25", "#9c6f43"],
	"telhado": ["#7d4b36", "#8f5c42", "#5b3c25"],
	"fundacao": ["#8f949b", "#a8794a", "#7f848c"],
	"canteiro": ["#6b472c", "#83593a", "#4f3420"],
	"coelho": ["#b99b78", "#eee0ce"],
	"cervo": ["#a5764a", "#ecdcc0"],
	"javali": ["#5d483c", "#352822"],
	"lobo": ["#5b6270", "#a4abb6"],
	"escudo_madeira": ["#a8713f", "#c9a86a", "#5b3c25"],
	"escudo_do_cavaleiro": ["#8c3f3a", "#d9c79f", "#c6ccd1"],
	"cavaleiro": ["#98a0a8", "#c6ccd1", "#8c3f3a"],
	"escudo_ferro": ["#ffd166", "#fff1c4", "#aeb6bd"],
	"faisca": ["#fff1c4", "#ffd166", "#ff9a3c"],
	"aparo": ["#fff6df", "#ffd257", "#ffffff"],
	"ogro": ["#9d5b43", "#c8926b", "#6a4c34"],
	"goblin": ["#649a38", "#a8cc62", "#a8483a"],
	"aranha": ["#7a4b6b", "#f0dcc0", "#f2a65a"],
	"aranha_rainha": ["#7f4c73", "#f0dcc0", "#ffb14a"],
	"casulo": ["#f3efe4", "#cfc9bb"],
	"sapo": ["#5d8f3f", "#e6dc9c", "#9fd65a"],
	"mimico": ["#96623c", "#be8b53", "#f4ecd6", "#d9566e"],
	"raposa": ["#dd7430", "#f8ead4", "#3b2722"],
	"cabra": ["#cdbfa8", "#f4eee0"],
	"slime": ["#35a9c0", "#5fcfd6", "#96ece4"],
	"slime_rei": ["#6b46bd", "#9068dc", "#b995f2"],
	"trampolim": ["#8d63dc", "#b995f2", "#a8713f"],
	"rei_da_mina": ["#8b929b", "#7a5233", "#ffb84d", "#a8483a"],
	"adubo": ["#5a4331", "#d9d2bd", "#7fb043"],
	"dragao": ["#a93b30", "#e0a05a", "#7d2b2c"],
	"golem": ["#8d8b86", "#a5a29b", "#66645f"],
	"morcego": ["#5b6592", "#a8485c", "#e3cfb4"],
}
const DE_BLOCO := {
	Mundo.Bloco.GRAMA: ["#6f9e4c", "#7a5232", "#5a3a22"],
	Mundo.Bloco.TERRA: ["#6f9e4c", "#7a5232", "#5a3a22"],
	Mundo.Bloco.PEDRA: PEDRA,
	Mundo.Bloco.RUINA: ["#958f82", "#7b766b", "#6f8a3a"],
	Mundo.Bloco.NEVE: ["#ffffff", "#dbe8f5", "#c3d6ea"],
	Mundo.Bloco.LAMA: ["#5d5133", "#433a24", "#6f7a38"],
	Mundo.Bloco.GELO: ["#c9f2fc", "#8fd2ea", "#74bcd8"],
	Mundo.Bloco.BRASA: ["#86726b", "#ff8a2a", "#3d3130"],
	Mundo.Bloco.QUEIMADA: ["#86726b", "#54433f", "#3d3130"],
	Mundo.Bloco.AREIA: ["#f2d8ac", "#e2bd88", "#cfa873"],
	Mundo.Bloco.TERRA_VERMELHA: ["#b5472f", "#e08a4f", "#7d3530"],
	Mundo.Bloco.AZULEJO: ["#3fb0a2", "#ecd9ac", "#c4603a"],
	Mundo.Bloco.TABUA: ["#b98a55", "#8a6238", "#d2ab76"],
	Mundo.Bloco.TRONCO: ["#7a5133", "#6d472c", "#d2a56c"],
	Mundo.Bloco.LISA: ["#b98a55", "#8a6238", "#d2ab76"],
	Mundo.Bloco.TIJOLO: PEDRA,
	Mundo.Bloco.BARRO: ["#a5573f", "#96492f", "#cfc4ae"],
	Mundo.Bloco.COBRE: ["#cc6428", "#ee9440", "#8a3a16", "#86888c"],
	Mundo.Bloco.ESTANHO: DE_OBJETO["veio_estanho"],
	Mundo.Bloco.FERRO: ["#78392f", "#97503f", "#43201f", "#86888c"],
	Mundo.Bloco.CARVAO: DE_OBJETO["veio_carvao"],
}

const LONGE := 40.0  # m

static func do_objeto(pai: Node, tipo: String, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	if Jogo.em_rede and Jogo.mando:
		Junto.conta.lasca(&"objeto", tipo, onde, pra_onde, quebrou)
	_soltar(pai, DE_OBJETO.get(tipo.trim_suffix("_pobre").trim_suffix("_rico"), MADEIRA), onde, pra_onde, quebrou)

# A ferramenta não dá conta: só um risco de fogo, e nada sai do lugar.
static func faisca(pai: Node, onde: Vector3, pra_onde: Vector3) -> void:
	if Jogo.em_rede and Jogo.mando:
		Junto.conta.lasca(&"faisca", null, onde, pra_onde, false)
	_soltar(pai, DE_OBJETO["faisca"], onde, pra_onde, false)

static func do_bloco(pai: Node, id: int, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	if Jogo.em_rede and Jogo.mando:
		Junto.conta.lasca(&"bloco", id, onde, pra_onde, quebrou)
	_soltar(pai, DE_OBJETO["telhado"] if id == Formas.TELHA else DE_BLOCO.get(Formas.material(id), PEDRA), onde, pra_onde, quebrou)

static func _soltar(pai: Node, cores: Array, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	if pai == null or not pai.is_inside_tree():  # teste sem cena
		return
	if is_instance_valid(Jogo.jogador) and Jogo.jogador.corpo != null and Jogo.jogador.corpo.position.distance_to(onde) > LONGE:
		return  # máquina trabalhando sozinha
	var p := CPUParticles3D.new()
	p.position = onde
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = Particulas.quantos(22 if quebrou else 9)
	p.lifetime = 0.75 if quebrou else 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.32 if quebrou else 0.08
	p.direction = (pra_onde + Vector3(0, 0.7, 0)).normalized()
	p.spread = 60.0 if quebrou else 42.0
	p.initial_velocity_min = 2.0 if quebrou else 1.4
	p.initial_velocity_max = 4.6 if quebrou else 3.6
	p.gravity = Vector3(0, -11, 0)
	p.angle_max = 360.0
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0.0, 1.0))
	p.scale_amount_curve.add_point(Vector2(0.6, 1.0))
	p.scale_amount_curve.add_point(Vector2(1.0, 0.0))
	p.color_initial_ramp = Gradient.new()
	p.color_initial_ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.color_initial_ramp.offsets = PackedFloat32Array(range(cores.size()).map(func(i: int) -> float: return float(i) / cores.size()))
	p.color_initial_ramp.colors = PackedColorArray(cores.map(func(c: String) -> Color: return Color(c)))
	var forma := PrismMesh.new()
	forma.size = Vector3(0.075, 0.06, 0.05)
	forma.material = Malha.material()
	p.mesh = forma
	p.finished.connect(p.queue_free)
	pai.add_child(p)
	p.emitting = true

static var _fofo: StandardMaterial3D

static func fofo() -> StandardMaterial3D:
	if _fofo == null:
		_fofo = StandardMaterial3D.new()
		_fofo.vertex_color_use_as_albedo = true
		_fofo.vertex_color_is_srgb = true
		_fofo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fofo.roughness = 1.0
	return _fofo

# Fofos que se abrem rente ao chão quando alguém rola: a cor do bloco, bem clareada, sumindo.
static func poeira(pai: Node, id: int, onde: Vector3, pra_onde: Vector3) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.position = onde
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = Particulas.quantos(13)
	p.lifetime = 0.45
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.28, 0.03, 0.28)
	p.direction = (pra_onde + Vector3(0, 0.25, 0)).normalized()
	p.spread = 75.0
	p.flatness = 0.7
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.6
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0.0, 0.45))
	p.scale_amount_curve.add_point(Vector2(1.0, 1.0))
	p.color = Color(DE_BLOCO.get(id, PEDRA)[1]).lerp(Color("#efe6d2"), 0.62)
	p.color_ramp = Gradient.new()
	p.color_ramp.set_color(0, Color(1, 1, 1, 0.7))
	p.color_ramp.set_color(1, Color(1, 1, 1, 0.0))
	var forma := SphereMesh.new()
	forma.radius = 0.13
	forma.height = 0.2
	forma.radial_segments = 8
	forma.rings = 3
	forma.material = fofo()
	p.mesh = forma
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.finished.connect(p.queue_free)
	pai.add_child(p)
	if pai is Mundo:
		(pai as Mundo).sombrear(p, onde + Vector3.UP)
	p.emitting = true
