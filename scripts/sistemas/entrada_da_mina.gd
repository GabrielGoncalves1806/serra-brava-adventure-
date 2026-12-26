extends MovelDeMasmorra
class_name EntradaDaMina
# A torre de madeira em cima da escada da mina: é por ela que se acha a boca de longe, de dia pela altura e de noite pela lanterna. Não se quebra.

const PES: Array[Vector3i] = [Vector3i(-3, 0, 0), Vector3i(3, 0, 0), Vector3i(-3, 0, -5), Vector3i(3, 0, -5)]  # onde as pernas pisam, contando da porta
const LUZ := Vector3(0, 4.0, -1.72)

var _pes: Array[Vector3i] = []

static func fincar_em(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	var e := EntradaDaMina.new()
	e.masmorra = d
	for p in PES:
		var c := _no_chao(vivas._mundo, d.porta_de_fora() + Lote.girar(p, d.giro))
		e._pes.append_array([c, c + Vector3i.UP])
	e.virado = -d.giro * PI / 2.0
	e.configurar("torre", d.porta_de_fora())
	Recheio.fincar(vivas, e)
	vivas.moveis.append(e)
	for coisa: Array in [["vagonete", Vector3i(4, 0, 2)], ["tralha", Vector3i(-4, 0, 2)], ["cristais", Vector3i(-5, 0, -1)]]:
		var c := _no_chao(vivas._mundo, d.porta_de_fora() + Lote.girar(coisa[1], d.giro))
		if absi(c.y - d.porta_de_fora().y) <= 2 and not vivas._mundo.barra_mesmo_longe(c):
			Recheio.por(vivas, coisa[0], c, Planta.ENTRADA)

# Em cima da terra desta coluna. O que alguém ergueu por cima não conta: senão, ao abrir a partida, a tralha subia no telhado dele. Buraco embaixo, ela desce.
static func _no_chao(mundo: Mundo, c: Vector3i) -> Vector3i:
	c.y = mundo.nasceu(c.x, c.z) + 1
	while c.y > 1 and not mundo.solido(c + Vector3i.DOWN):
		c.y -= 1
	return c

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Modelos.malha("torre_da_mina")
	_corpo.rotation.y = virado
	add_child(_corpo)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#ffb060")
	luz.light_energy = 2.2
	luz.omni_range = 13.0
	luz.position = LUZ + Vector3(0, -0.2, 0.7)
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 40.0
	luz.distance_fade_length = 12.0
	_corpo.add_child(luz)

func celulas() -> Array[Vector3i]:
	return _pes

func _tem_vida() -> bool:
	return false

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	Sons.golpe("arvore", position, false)
	return "Madeira velha e firme: esta torre não cai"
