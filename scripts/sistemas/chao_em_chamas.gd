extends Node3D
class_name ChaoEmChamas
# O fogo que fica no chão depois da dinamite do rei e do sopro do dragão. Quem entra pega fogo (Males); rolando se passa. Não se espalha nem queima mais nada.
# Primeiro aparece a borda, e só depois ele queima. Nunca são mais de MAIS, e nunca fecham a saída de quem joga.

const ACENDE_S := 0.5
const DURA_S := 3.5       # contando o acender
const APAGA_S := 0.45     # do fim, em que já não queima
const MAIS := 3
const ALTO := 1.2         # m do chão até onde pega
const PERTO := 8.0        # m: de quem está mais longe que isto, a saída não se olha
const CORREDOR := 4.0     # m que se tem que poder andar
const FOLGA := 0.5        # m entre o meio da pessoa e a borda
const RUMOS := 16
const MEIO_CORREDOR := 0.5 # m pra cada lado de quem anda por ele
const CHAMAS := 11

static var _todos: Array[ChaoEmChamas] = []
static var _chao: ArrayMesh

var raio := 1.0
var _mundo: Mundo
var _ha := 0.0
var _chamas := MultiMeshInstance3D.new()
var _brasa := MeshInstance3D.new()

# null = ali não dá: não é chão, ou fecharia a saída de alguém.
static func acender(pai: Node, mundo: Mundo, onde: Vector3, novo_raio: float) -> ChaoEmChamas:
	var c := Vector3i((onde + Vector3.UP * 0.3).floor())
	if pai == null or mundo.barra(c) or not mundo.solido(c + Vector3i.DOWN) or mundo.agua(c) > 0:
		return null
	var f := ChaoEmChamas.new()
	f._mundo = mundo
	f.raio = novo_raio
	f.position = Vector3(onde.x, c.y, onde.z)
	if not _todos_saem(mundo, [f]):  # nem ele sozinho cabe
		f.free()
		return null
	var com_ele := acesos(mundo)
	com_ele.append(f)
	while com_ele.size() > MAIS or not _todos_saem(mundo, com_ele):
		com_ele.pop_front().apagar()
	f._desenhar()
	pai.add_child(f)
	mundo.sombrear(f, f.position + Vector3.UP * 0.5)
	_todos.append(f)
	return f

# Do mais velho ao mais novo.
static func acesos(mundo: Mundo) -> Array[ChaoEmChamas]:
	_todos = _todos.filter(func(f: Variant) -> bool: return is_instance_valid(f) and not f.is_queued_for_deletion())
	return _todos.filter(func(f: ChaoEmChamas) -> bool: return f._mundo == mundo)

static func _todos_saem(mundo: Mundo, fogos: Array[ChaoEmChamas]) -> bool:
	return Jogo.pessoas.all(func(q: Pessoa) -> bool:
		return not is_instance_valid(q) or q.corpo == null or fogos.all(func(f: ChaoEmChamas) -> bool: return f.position.distance_to(q.corpo.position) > PERTO) or tem_saida(mundo, q.corpo.position, fogos))

# De p, dá pra andar CORREDOR m por algum lado, sem parede e sem entrar num fogo? De dentro de um se pode sair, mas não cair em outro.
static func tem_saida(mundo: Mundo, p: Vector3, fogos: Array[ChaoEmChamas]) -> bool:
	return range(RUMOS).any(func(k: int) -> bool: return _da_pra_ir(mundo, p, Vector3.FORWARD.rotated(Vector3.UP, k * TAU / RUMOS), fogos))

static func _da_pra_ir(mundo: Mundo, p: Vector3, pra: Vector3, fogos: Array[ChaoEmChamas]) -> bool:
	var dentro := fogos.filter(func(f: ChaoEmChamas) -> bool: return f._longe(p) < f.raio + FOLGA)
	for k in range(1, ceili(CORREDOR / 0.5) + 1):
		var q := p + pra * k * 0.5
		for lado: float in [-MEIO_CORREDOR, 0.0, MEIO_CORREDOR]:
			var c := Vector3i((q + pra.cross(Vector3.UP) * lado + Vector3.UP * 0.1).floor())
			if mundo.barra(c + Vector3i.UP) or mundo.barra(c) and mundo.barra(c + Vector3i.UP * 2):
				return false
		for f in fogos:
			var pega: bool = f._longe(q) < f.raio + FOLGA
			if pega and not f in dentro:
				return false
			if not pega:
				dentro.erase(f)
	return dentro.is_empty()

func _longe(p: Vector3) -> float:
	return Vector2(p.x - position.x, p.z - position.z).length()

func queima() -> bool:
	return _ha >= ACENDE_S and _ha < DURA_S - APAGA_S

# Já, sem esperar o fim.
func apagar() -> void:
	_todos.erase(self)
	queue_free()

func _physics_process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	_ha += dt
	if _ha >= DURA_S:
		apagar()
		return
	if queima():
		for quem: Pessoa in Jogo.pessoas:
			if is_instance_valid(quem) and quem.corpo != null and _longe(quem.corpo.position) < raio and absf(quem.corpo.position.y - position.y) < ALTO and not quem.intocavel():
				quem.status.males.pegar(&"fogo")
	var vivo := minf(smoothstep(0.0, ACENDE_S, _ha), smoothstep(0.0, APAGA_S, DURA_S - _ha))
	_chamas.scale = Vector3(1.0, maxf(0.01, vivo), 1.0)
	_brasa.scale = Vector3(raio, 1.0, raio) * Vector3(vivo if _ha > ACENDE_S else 1.0, 1.0, vivo if _ha > ACENDE_S else 1.0)

# ---------- desenho ----------
func _desenhar() -> void:
	if _chao == null:
		_chao = _fazer_o_chao()
	_brasa.mesh = _chao
	_brasa.material_override = Malha.material_aceso()
	_brasa.position.y = 0.045
	_brasa.scale = Vector3(raio, 1.0, raio)
	var monte := MultiMesh.new()
	monte.transform_format = MultiMesh.TRANSFORM_3D
	monte.mesh = Modelos.malha("chama")
	monte.instance_count = Particulas.quantos(CHAMAS)
	for k in monte.instance_count:  # em girassol: enche a roda sem fila
		var longe := raio * 0.84 * sqrt((k + 0.5) / monte.instance_count)
		var tam := 0.46 + 0.13 * (k % 3)
		monte.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3(tam, tam * 1.1, tam)), Vector3(cos(k * 2.399) * longe, 0.02, sin(k * 2.399) * longe)))
	_chamas.multimesh = monte
	_chamas.material_override = Fogo.tinta_da_chama()
	_chamas.scale.y = 0.01
	for no: GeometryInstance3D in [_brasa, _chamas]:
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)

# De raio 1: brasa no meio, e a borda clara inteira em volta.
static func _fazer_o_chao() -> ArrayMesh:
	const LADOS := 28
	const BORDA := 0.87
	var m := Molde.new()
	for k in LADOS:
		var a := Vector3(cos(k * TAU / LADOS), 0, sin(k * TAU / LADOS))
		var b := Vector3(cos((k + 1) * TAU / LADOS), 0, sin((k + 1) * TAU / LADOS))
		m.quadro(a, b, b * BORDA, a * BORDA, Color("#c08420"))
		m.triangulo(a * BORDA, b * BORDA, Vector3.ZERO, Color("#5c1a0b") if k % 2 else Color("#6d220d"))
	return m.malha()
