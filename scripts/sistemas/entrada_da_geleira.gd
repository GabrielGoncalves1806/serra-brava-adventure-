extends MovelDeMasmorra
class_name EntradaDaGeleira
# A boca de gelo em cima da escada da geleira, na neve: garras de gelo que se fecham por cima, brasa no fundo e uma coluna de vapor, que é por onde se acha de longe. Não se quebra.

# Onde as garras pisam, contando da porta: quatro de cada lado, e as do fundo.
const PES: Array[Vector3i] = [Vector3i(-4, 0, 0), Vector3i(4, 0, 0), Vector3i(-4, 0, -2), Vector3i(4, 0, -2), Vector3i(-4, 0, -4), Vector3i(4, 0, -4), Vector3i(-4, 0, -6), Vector3i(4, 0, -6), Vector3i(-2, 0, -8), Vector3i(0, 0, -8), Vector3i(2, 0, -8)]
const ENTERRA := 3.56              # m do modelo que ficam embaixo do chão: a serra desce em degrau, e garra no ar se vê
const VAPOR := Vector3(0, 6.5, -7.0)   # acima da cabeça de quem entra: de perto, nuvem na frente da câmera pesa
const LUZ := Vector3(0, 1.6, -3.4)

var _pes: Array[Vector3i] = []

static func fincar_em(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	var e := EntradaDaGeleira.new()
	e.masmorra = d
	for p in PES:
		var c := EntradaDaMina._no_chao(vivas._mundo, d.porta_de_fora() + Lote.girar(p, d.giro))
		e._pes.append_array([c, c + Vector3i.UP, c + Vector3i.UP * 2])
	e.virado = -d.giro * PI / 2.0
	e.configurar("boca", d.porta_de_fora())
	Recheio.fincar(vivas, e)
	vivas.moveis.append(e)

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Modelos.malha("boca_da_geleira")
	_corpo.rotation.y = virado
	_corpo.position.y = -ENTERRA
	add_child(_corpo)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ff9048")
	luz.light_energy = 2.0
	luz.omni_range = 9.0
	luz.position = LUZ + Vector3.UP * ENTERRA
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 40.0
	luz.distance_fade_length = 12.0
	_corpo.add_child(luz)
	var vapor := Fogo.de_vapor()
	vapor.position = VAPOR + Vector3.UP * ENTERRA
	_corpo.add_child(vapor)

func celulas() -> Array[Vector3i]:
	return _pes

func _tem_vida() -> bool:
	return false

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	Lascas.do_bloco(_mundo, Mundo.Bloco.GELO, position + Vector3.UP * 1.4, Vector3.UP, false)
	Sons.golpe("pedra", position, false)
	return "Gelo mais velho que a serra: não quebra"
