extends Node
class_name CoisasNaRede
# Árvore, pedra, graveto, construção, canteiro e muda: o que está fincado numa célula. Quem hospeda diz como cada uma está agora, pela célula, e não o que aconteceu com ela.
# Mora em Junto.coisas: o mesmo lugar nos dois jogos.

const JUNTA_MS := 50

var _tem := {}         # hospedando: id de quem já recebeu a ilha
var _mudou := {}       # célula -> pra onde a pancada empurrou, ou ZERO
var _manda_em := 0
var _de_pe := false
var _espera: Array = []    # visitando: o que chegou antes de a ilha ficar de pé
var _de_longe := {}        # e o de ilha que aqui ainda não se levantou: id dela -> {célula: estado}

func esquecer() -> void:
	_calar()
	for d: Dictionary in [_tem, _mudou, _de_longe]:
		d.clear()
	_espera.clear()
	_de_pe = false

func _calar() -> void:
	if Eventos.coisa_mudou.is_connected(_mexeu):
		Eventos.coisa_mudou.disconnect(_mexeu)
	if is_instance_valid(Jogo.objetos) and Jogo.objetos.mudou.is_connected(_anotar):
		Jogo.objetos.mudou.disconnect(_anotar)
	if is_instance_valid(Jogo.construcao) and Jogo.construcao.entrou.is_connected(_entrou):
		Jogo.construcao.entrou.disconnect(_entrou)
		Jogo.construcao.saiu.disconnect(_saiu)

func comecar(id: int) -> void:
	if _tem.is_empty():
		_calar()
		Eventos.coisa_mudou.connect(_mexeu)
		Jogo.objetos.mudou.connect(_anotar)
		Jogo.construcao.entrou.connect(_entrou)
		Jogo.construcao.saiu.connect(_saiu)
	_tem[id] = true

func saiu(id: int) -> void:
	if _tem.erase(id) and _tem.is_empty():
		_calar()
		_mudou.clear()

func _mexeu(o: ObjetoMundo) -> void:
	if not o is MovelDeMasmorra:  # os da dungeon vêm na R22b
		_mudou[o.celula] = o._pancada

func _anotar(c: Vector3i) -> void:
	_mudou.get_or_add(c, Vector3.ZERO)

func _entrou(e: Estrutura) -> void:
	_anotar(e.celula)

func _saiu(e: Estrutura, _quebrada: bool) -> void:
	_anotar(e.celula)

func parada() -> bool:
	return _mudou.is_empty()

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if _mudou.is_empty() or agora < _manda_em or Jogo.objetos == null:
		return
	_manda_em = agora + JUNTA_MS
	var estados := []
	for c: Vector3i in _mudou:
		estados.append([c, Jogo.objetos.estado(c), Jogo.pomar.linha(c), Jogo.construcao.estado(c), _mudou[c]])
	_mudou.clear()
	for id: int in _tem:
		_estao.rpc_id(id, estados)

@rpc("authority", "call_remote", "reliable", 0)
func _estao(estados: Array) -> void:
	if _de_pe:
		_por(estados)
	else:
		_espera.append(estados)

func montou() -> void:
	_de_pe = true
	Jogo.arquipelago.chegou.connect(_chegou_a_ilha)
	for estados: Array in _espera:
		_por(estados)
	_espera.clear()

func _por(estados: Array) -> void:
	for e: Variant in estados:
		if Jogo.mando or Jogo.objetos == null or not (e is Array and e.size() == 5 and e[0] is Vector3i and e[1] is Array and e[2] is Array and e[3] is Array and e[4] is Vector3):
			return
		var c: Vector3i = e[0]
		var longe := Jogo.arquipelago.por_levantar(c) if not Mundo.em_casa(c.x, c.z) else ""
		if longe != "":
			_de_longe.get_or_add(longe, {})[c] = e
			continue
		Jogo.objetos.por_de_fora(c, e[1], e[4])
		Jogo.pomar.por_de_fora(c, e[2], e[4])
		Jogo.construcao.por_de_fora(c, e[3])

func _chegou_a_ilha(ilha: Ilha) -> void:
	var dela: Dictionary = _de_longe.get(ilha.info["id"], {})
	_de_longe.erase(ilha.info["id"])
	_por(dela.values())
