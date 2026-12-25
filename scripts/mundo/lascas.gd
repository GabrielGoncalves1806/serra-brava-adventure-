extends RefCounted
class_name Lascas
# Pedacinhos low poly que voam quando se bate ou quebra alguma coisa.

const MADEIRA := ["#8f5a34", "#c39561", "#6f472a"]
const PEDRA := ["#9aa0a6", "#767b83", "#b1b5b9"]
const DE_OBJETO := {
	"arvore": ["#8f5a34", "#d8ae78", "#37854c", "#489a55"],
	"arvore_mata": ["#5b3a26", "#a9794c", "#1f5a34", "#2f6e3c"],
	"pinheiro_neve": ["#5b3a26", "#ffffff", "#dbe8f5", "#2a5a58"],
	"arvore_brejo": ["#4a3528", "#6b5240", "#6f7a38"],
	"tronco": ["#6b4a30", "#c39561", "#6f8a3a"],
	"pedra_neve": ["#767f8f", "#ffffff", "#c3d6ea"],
	"arbusto": ["#3f8541", "#5aa04c"],
	"pedra": PEDRA,
	"veio_cobre": ["#858a92", "#ee7f2b", "#ffb266"],
	"veio_estanho": ["#7c828c", "#a4d3e2", "#dbf2f8"],
	"veio_ferro": ["#7b7981", "#e8ad8f", "#a8563a"],
	"fogueira": ["#8f949b", "#553521", "#ff8a2e"],
	"fornalha": PEDRA,
	"cristal_luz": ["#8f7bff", "#c3b2ff", "#3a3550"],
	"lampiao": ["#58626a", "#8f7bff"],
	"gerador": ["#5f8a78", "#e07a34", "#454d54"],
	"bomba": ["#5f8a78", "#e07a34", "#454d54"],
	"esteira": ["#66717a", "#2f3438", "#ffcb3d"],
	"canteiro": ["#6b472c", "#83593a", "#4f3420"],
	"coelho": ["#b99b78", "#eee0ce"],
	"cervo": ["#a5764a", "#ecdcc0"],
	"javali": ["#5d483c", "#352822"],
	"lobo": ["#5b6270", "#a4abb6"],
}
const DE_BLOCO := {
	Mundo.Bloco.GRAMA: ["#6f9e4c", "#7a5232", "#5a3a22"],
	Mundo.Bloco.TERRA: ["#6f9e4c", "#7a5232", "#5a3a22"],
	Mundo.Bloco.PEDRA: PEDRA,
	Mundo.Bloco.RUINA: ["#958f82", "#7b766b", "#6f8a3a"],
	Mundo.Bloco.NEVE: ["#ffffff", "#dbe8f5", "#c3d6ea"],
	Mundo.Bloco.LAMA: ["#5d5133", "#433a24", "#6f7a38"],
	Mundo.Bloco.COBRE: DE_OBJETO["veio_cobre"],
	Mundo.Bloco.ESTANHO: DE_OBJETO["veio_estanho"],
	Mundo.Bloco.FERRO: DE_OBJETO["veio_ferro"],
}

static func do_objeto(pai: Node, tipo: String, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	_soltar(pai, DE_OBJETO.get(tipo.trim_suffix("_pobre").trim_suffix("_rico"), MADEIRA), onde, pra_onde, quebrou)

static func do_bloco(pai: Node, id: int, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	_soltar(pai, DE_BLOCO.get(id, PEDRA), onde, pra_onde, quebrou)

static func _soltar(pai: Node, cores: Array, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	if pai == null or not pai.is_inside_tree():  # teste sem cena
		return
	var p := CPUParticles3D.new()
	p.position = onde
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 22 if quebrou else 9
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
