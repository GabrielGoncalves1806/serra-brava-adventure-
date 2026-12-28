extends Node3D
class_name Repetidas
# Na qualidade Leve, o que não se mexe nas construções iguais de um pedaço é desenhado de uma vez só: corpo, mastro e isolador.
# O nó de cada uma continua lá, e o que anda nela também; só o desenho do que é igual se esconde, tirando a camada dele.

const LADO := 32  # m de cada pedaço
const LUZES := 6  # que podem chegar num monte. No celular cada desenho só recebe 8, e quem passa com a tocha na mão traz duas: além disto as peças perderiam clarão
const SOLTAS: Array[String] = ["trampolim", "porta", "escada_corda"]  # o corpo delas se mexe

var _obras: Construcao
var _sujos: Dictionary = {}    # Vector3i -> true
var _montes: Dictionary = {}   # Vector3i -> Array de MultiMeshInstance3D
var _membros: Dictionary = {}  # Vector3i -> Array de [a construção, a peça dela que está no monte]

func _init(obras: Construcao) -> void:
	_obras = obras
	obras.entrou.connect(_entrou)
	obras.saiu.connect(func(e: Estrutura, _quebrada: bool) -> void: _mexeu(e))
	Eventos.qualidade_mudou.connect(_tudo_de_novo)

func _entrou(e: Estrutura) -> void:
	e.mudou.connect(_mexeu)
	_mexeu(e)

static func _pedaco(e: Estrutura) -> Vector3i:
	return Vector3i((Vector3(e.celula) / LADO).floor())

func _mexeu(e: Estrutura) -> void:
	_sujos[_pedaco(e)] = true
	if not _luzes_de(e).is_empty():  # a conta das luzes muda em volta
		_tudo_de_novo()

static func _luzes_de(e: Node) -> Array[Node]:
	return e.find_children("*", "OmniLight3D", true, false)

func _tudo_de_novo() -> void:
	for e: Estrutura in _obras.todas():
		_sujos[_pedaco(e)] = true

func _process(_dt: float) -> void:
	if _sujos.is_empty():
		return
	var grupos := {}  # pedaço -> {[malha, camada, sombra]: Array de [a construção, a peça]}
	for onde: Vector3i in _sujos:
		_soltar(onde)
		grupos[onde] = {}
	_sujos.clear()
	if not Qualidade.agora()["pintura_leve"]:
		return
	for e: Estrutura in _obras.todas():
		var onde := _pedaco(e)
		if not grupos.has(onde) or e is Peca or e.tipo in SOLTAS:
			continue
		for m in e.parados():
			if m.mesh != null and m.is_visible_in_tree():
				grupos[onde].get_or_add([m.mesh, e.get_meta("camada", 1), m.cast_shadow], []).append([e, m])
	var luzes := _caixas_de_luz()
	for onde: Vector3i in grupos:
		for chave: Array in grupos[onde]:
			_repartir(onde, chave, grupos[onde][chave], luzes)

# Até onde vai cada luz das construções e do lugar. A de quem joga anda: é a folga que LUZES deixa.
func _caixas_de_luz() -> Array[AABB]:
	var lista: Array[AABB] = []
	var quais := {}
	for e: Estrutura in _obras.todas():
		for luz in _luzes_de(e):
			quais[luz] = true
	for luz in get_tree().get_nodes_in_group("clareia"):
		if not _obras.is_ancestor_of(luz) and (Jogo.jogador == null or not Jogo.jogador.is_ancestor_of(luz)):  # a da construção que acabou de sair ainda está na cena neste quadro
			quais[luz] = true
	for luz: OmniLight3D in quais:
		lista.append(AABB(luz.global_position, Vector3.ZERO).grow(luz.omni_range))
	return lista

# Onde chega luz demais, parte ao meio até caber.
func _repartir(onde: Vector3i, chave: Array, quem: Array, luzes: Array[AABB]) -> void:
	if quem.size() < 2:
		return
	var caixa: AABB = quem[0][1].global_transform * quem[0][1].get_aabb()
	for par: Array in quem:
		caixa = caixa.merge(par[1].global_transform * par[1].get_aabb())
	if luzes.reduce(func(n: int, l: AABB) -> int: return n + int(l.intersects(caixa)), 0) <= LUZES:
		_juntar(onde, chave, quem)
		return
	var eixo := 0 if caixa.size.x > caixa.size.z else 2
	quem.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position[eixo] < b[0].position[eixo])
	_repartir(onde, chave, quem.slice(0, quem.size() / 2), luzes)
	_repartir(onde, chave, quem.slice(quem.size() / 2), luzes)

func _soltar(onde: Vector3i) -> void:
	for g: MultiMeshInstance3D in _montes.get(onde, []):
		g.queue_free()
	for par: Array in _membros.get(onde, []):
		if is_instance_valid(par[0]) and is_instance_valid(par[1]):
			par[1].layers = par[0].get_meta("camada", 1)
	_montes.erase(onde)
	_membros.erase(onde)

func _juntar(onde: Vector3i, chave: Array, quem: Array) -> void:
	var lugares := PackedFloat32Array()
	for par: Array in quem:
		var t: Transform3D = par[1].global_transform
		for linha in 3:
			lugares.append_array([t.basis.x[linha], t.basis.y[linha], t.basis.z[linha], t.origin[linha]])
		par[1].layers = 0
	var g := MultiMeshInstance3D.new()
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.mesh = chave[0]
	g.multimesh.instance_count = quem.size()
	g.multimesh.buffer = lugares
	g.layers = chave[1]
	g.cast_shadow = chave[2]
	add_child(g)
	_montes.get_or_add(onde, []).append(g)
	_membros.get_or_add(onde, []).append_array(quem)
