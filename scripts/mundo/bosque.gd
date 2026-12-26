extends Node3D
class_name Bosque
# Longe do jogador, as árvores e pedras iguais de um chunk são desenhadas de uma vez só. Perto, cada uma é a dela: treme, tomba e fica transparente.
# O nó de cada uma continua lá; só o desenho dele é que se esconde.

const SOLTOS := 1      # chunks em volta do jogador que ficam soltos
const POR_QUADRO := 2

static var ralo := false  # usa a versão de poucas faces

var _quem: Callable            # (chunk) -> Array de ObjetoMundo vivos nele
var _montes: Dictionary = {}   # chunk -> Array de MultiMeshInstance3D
var _membros: Dictionary = {}  # chunk -> Array de ObjetoMundo escondidos
var _falta: Dictionary = {}    # chunks que mudaram; os de perto esperam o jogador sair
var _aqui := Vector2i(-99, -99)

func _init(quem: Callable) -> void:
	_quem = quem

# Nasceu ou sumiu alguém nele.
func mudou(c: Vector2i) -> void:
	_falta[c] = true

func juntos() -> int:
	return _membros.values().reduce(func(soma: int, m: Array) -> int: return soma + m.size(), 0)

func atualizar(aqui: Vector2i) -> void:
	if aqui != _aqui:
		_aqui = aqui
		for c: Vector2i in _membros.keys():
			if _perto(c):
				_soltar(c)
				_falta[c] = true
	var feitos := 0
	for c: Vector2i in _falta.keys():
		if _perto(c):
			continue
		_falta.erase(c)
		_juntar(c)
		feitos += 1
		if feitos >= POR_QUADRO:
			return

func limpar() -> void:
	for c: Vector2i in _membros.keys():
		_soltar(c)
	_falta.clear()

# O chunk saiu da memória.
func soltar(c: Vector2i) -> void:
	_soltar(c)
	_falta.erase(c)

# Troca o detalhe do que já está montado.
func mudar_detalhe(pouco: bool) -> void:
	if ralo == pouco:
		return
	ralo = pouco
	for c: Vector2i in _membros.keys():
		_juntar(c)

# O que está dentro da rocha tem o seu próprio alcance.
func ver_ate(fundo: float) -> void:
	for montes: Array in _montes.values():
		for g: MultiMeshInstance3D in montes:
			if g.has_meta("enterrado"):
				g.visibility_range_end = fundo

func _perto(c: Vector2i) -> bool:
	return maxi(absi(c.x - _aqui.x), absi(c.y - _aqui.y)) <= SOLTOS

func _soltar(c: Vector2i) -> void:
	for g: MultiMeshInstance3D in _montes.get(c, []):
		g.queue_free()
	for o: Variant in _membros.get(c, []):
		if is_instance_valid(o):
			o._corpo.visible = true
	_montes.erase(c)
	_membros.erase(c)

func _juntar(c: Vector2i) -> void:
	_soltar(c)
	var grupos := {}  # [malha, enterrado, camada] -> Array de ObjetoMundo
	for o: ObjetoMundo in _quem.call(c):
		if o.dados().has("altura") and o._corpo.get_child_count() == 0:  # miudeza some antes; o que tem luz ou fruta fica solto
			grupos.get_or_add([o._corpo.mesh, o.enterrado, o._corpo.layers], []).append(o)
	if grupos.is_empty():
		return
	_montes[c] = []
	_membros[c] = []
	for chave: Array in grupos:
		var g := MultiMeshInstance3D.new()
		g.multimesh = MultiMesh.new()
		g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		g.multimesh.mesh = Modelos.rala(chave[0]) if ralo else chave[0]
		g.multimesh.instance_count = grupos[chave].size()
		for k in grupos[chave].size():
			var o: ObjetoMundo = grupos[chave][k]
			g.multimesh.set_instance_transform(k, o.transform * o._corpo.transform)
			o._corpo.visible = false
			_membros[c].append(o)
		g.layers = chave[2]
		if chave[1]:
			g.set_meta("enterrado", true)
			g.visibility_range_end = ObjetoMundo.fundo_ate
		add_child(g)
		_montes[c].append(g)
