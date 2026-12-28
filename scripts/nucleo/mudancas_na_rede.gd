extends Node
class_name MudancasNaRede
# O bloco e a água que mudaram na ilha, de quem hospeda pra quem visita. Vai o que há na célula agora, e não o que aconteceu: chegar duas vezes, ou depois de outra, não estraga nada.
# Mora em Junto.mudancas: o mesmo lugar nos dois jogos.

const JUNTA_MS := 50   # a água muda dezenas de células por passo: vão juntas
const LOTE := 1500     # células por recado. O índice de fora de casa não cabe em 32 bits

var _mundo: Mundo      # hospedando: o que se escuta; null = ninguém tem a ilha ainda
var _mudou := {}       # índice -> true, pra todos que têm a ilha
var _so_pra := {}      # id -> {índice: true}
var _tem := {}         # id de quem já recebeu a ilha
var _manda_em := 0
var _espera: Array[PackedInt64Array] = []  # visitando: o que chegou antes de a ilha ficar de pé
var _de_pe := false
var _de_longe := {}    # visitando: id da ilha que aqui ainda não se levantou -> {índice: [bloco, força]}

func esquecer() -> void:
	if _mundo != null and is_instance_valid(_mundo):
		_mundo.agua_mudou.disconnect(_anotar)
	if Eventos.bloco_mudou.is_connected(_anotar):
		Eventos.bloco_mudou.disconnect(_anotar)
	_mundo = null
	for d: Dictionary in [_mudou, _so_pra, _tem, _de_longe]:
		d.clear()
	_espera.clear()
	_de_pe = false

# Hospedando: a ilha dele acabou de sair daqui. Do que mudar em diante, ele fica sabendo.
func comecar(id: int) -> void:
	_tem[id] = true
	if _mundo == null:
		_mundo = Jogo.mundo
		_mundo.agua_mudou.connect(_anotar)
		Eventos.bloco_mudou.connect(_anotar)

func saiu(id: int) -> void:
	_tem.erase(id)
	_so_pra.erase(id)

func _anotar(p: Vector3i) -> void:
	_mudou[Mundo.indice(p)] = true

# Só pra esta pessoa: o que há nesta célula de verdade. É pra quem adiantou um bloco e pode ter errado.
func contar_de_novo(id: int, p: Vector3i) -> void:
	if Mundo.dentro(p):
		_so_pra.get_or_add(id, {})[Mundo.indice(p)] = true

# A água que corre neste pedaço de 16 x 16: quem recebeu os blocos dele de novo ficou sem a força dela.
func contar_a_corrente(id: int, c: Vector2i) -> void:
	for i: int in Jogo.mundo.corrente:
		var p := Mundo.lugar(i)
		if Mundo.pedaco(p.x, p.z) == c:
			contar_de_novo(id, p)

# Não há nada por mandar?
func parada() -> bool:
	return _mudou.is_empty() and _so_pra.is_empty()

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if parada() or agora < _manda_em or Jogo.mundo == null:
		return
	_manda_em = agora + JUNTA_MS
	for id: int in _tem:
		_mandar(id, _mudou.keys())
	for id: int in _so_pra:
		if Junto.gente.has(id):
			_mandar(id, _so_pra[id].keys())
	_mudou.clear()
	_so_pra.clear()

func _mandar(id: int, quais: Array) -> void:
	for de in range(0, quais.size(), LOTE):
		var recado := PackedInt64Array()
		for i: int in quais.slice(de, de + LOTE):
			recado.append_array([i, Jogo.mundo.bloco(Mundo.lugar(i)), Jogo.mundo.corrente.get(i, 0)])
		_mudaram.rpc_id(id, recado)

@rpc("authority", "call_remote", "reliable", 0)
func _mudaram(recado: PackedInt64Array) -> void:
	if not _de_pe:
		_espera.append(recado)
	else:
		_por(recado)

# Visitando: a ilha está de pé, e o que mudou enquanto ela se montava entra agora.
func montou() -> void:
	_de_pe = true
	Jogo.arquipelago.chegou.connect(_chegou_a_ilha)
	for recado in _espera:
		_por(recado)
	_espera.clear()

func _por(recado: PackedInt64Array) -> void:
	if Jogo.mundo == null or Jogo.mando or recado.size() % 3 != 0:
		return
	for k in range(0, recado.size(), 3):
		var longe := Jogo.arquipelago.por_levantar(Mundo.lugar(recado[k])) if recado[k] >= Mundo.CASA else ""
		if longe != "":  # a ilha viria por cima do que se pusesse agora
			_de_longe.get_or_add(longe, {})[recado[k]] = [recado[k + 1], recado[k + 2]]
		else:
			Jogo.mundo.por_de_fora(recado[k], recado[k + 1], recado[k + 2])

func _chegou_a_ilha(ilha: Ilha) -> void:
	var dela: Dictionary = _de_longe.get(ilha.info["id"], {})
	_de_longe.erase(ilha.info["id"])
	for i: int in dela:
		Jogo.mundo.por_de_fora(i, dela[i][0], dela[i][1])
