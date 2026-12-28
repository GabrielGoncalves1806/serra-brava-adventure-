extends Node
class_name MapaNaRede
# O mapa é da ilha: o que um viu, os dois veem, e o marcador é de todos. Quem hospeda junta o que cada um descobre, e conta.
# Mora em Junto.mapa: o mesmo lugar nos dois jogos.

const JUNTA_MS := 500

var _tem := {}          # hospedando: id de quem já recebeu a ilha
var _viram := PackedInt32Array()  # quadras novas, x e z de cada uma
var _marcou := false
var _manda_em := 0
var _de_pe := false
var _espera := PackedInt32Array()  # visitando: o que chegou antes de a ilha ficar de pé
var _marcas: Variant = null

func esquecer() -> void:
	_calar()
	_tem.clear()
	_viram.clear()
	_espera.clear()
	_marcas = null
	_marcou = false
	_de_pe = false

func _calar() -> void:
	if is_instance_valid(Jogo.mapa) and Jogo.mapa.marcou.is_connected(_anotar):
		Jogo.mapa.marcou.disconnect(_anotar)

func comecar(id: int) -> void:
	if _tem.is_empty():
		_calar()
		Jogo.mapa.marcou.connect(_anotar)
	_tem[id] = true

func saiu(id: int) -> void:
	if _tem.erase(id) and _tem.is_empty():
		_calar()
		_viram.clear()
		_marcou = false

func _anotar() -> void:
	_marcou = true
	_manda_em = 0  # quem marcou está olhando pro mapa

# Quem chama é o Mapa de quem hospeda, com mais alguém na ilha.
func viu(q: Vector2i) -> void:
	if not _tem.is_empty():
		_viram.append_array([q.x, q.y])

func parada() -> bool:
	return _viram.is_empty() and not _marcou

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if parada() or agora < _manda_em or Jogo.mapa == null:
		return
	_manda_em = agora + JUNTA_MS
	for id: int in _tem:
		if not _viram.is_empty():
			_vejam.rpc_id(id, _viram)
		if _marcou:
			_marquem.rpc_id(id, Jogo.mapa.salvar_marcadores())
	_viram.clear()
	_marcou = false

@rpc("authority", "call_remote", "reliable", 0)
func _vejam(quadras: PackedInt32Array) -> void:
	if not _de_pe:
		_espera.append_array(quadras)
	elif Jogo.mapa != null:
		for k in range(0, quadras.size() - 1, 2):
			Jogo.mapa.ver_de_fora(Vector2i(quadras[k], quadras[k + 1]))

@rpc("authority", "call_remote", "reliable", 0)
func _marquem(lista: Array) -> void:
	if not _de_pe:
		_marcas = lista
	elif Jogo.mapa != null:
		Jogo.mapa.marcadores_de_fora(lista)

func montou() -> void:
	_de_pe = true
	_vejam(_espera)
	_espera.clear()
	if _marcas != null:
		_marquem(_marcas)
	_marcas = null
