extends Node
class_name IlhaNaRede
# A ilha indo de quem hospeda pra quem chega, em pedaços, e a hora dela depois disso. Mora em Junto.ilha: o mesmo lugar nos dois jogos.

signal chegou(deu: bool)      # visitando: a ilha está em Salvar, pronta pra abrir; false = veio torta
signal veio(quanto: float)    # 0 a 1

const PEDACO := 32768         # bytes
const MAIOR := 64 * 1024 * 1024  # a ilha aberta; mais que isto não é uma ilha
const HORA_MS := 2000
const FOLGA_S := 1.0          # de diferença que não se acerta: ninguém nota, e o sol não pula

var acertar_hora := true
var _partes: Array[PackedByteArray] = []
var _hora_em := 0

func esquecer() -> void:
	_partes.clear()
	_hora_em = 0

func pedir() -> void:
	_partes.clear()
	_quero.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable", 0)
func _quero() -> void:
	var id := multiplayer.get_remote_sender_id()
	if Junto.estado != Junto.Estado.HOSPEDA or not Junto.gente.has(id) or Jogo.mundo == null:
		return
	var inteira := JSON.stringify(Visita.retrato(Junto.gente[id]["numero"])).to_utf8_buffer()
	Junto.mudancas.comecar(id)
	Junto.itens.comecar(id)
	Junto.coisas.comecar(id)
	Junto.jornada.comecar(id)
	Junto.mapa.comecar(id)
	Junto.caidos.comecar(id)
	var bytes := inteira.compress(FileAccess.COMPRESSION_ZSTD)
	var quantos := ceili(bytes.size() / float(PEDACO))
	for k in quantos:
		_pedaco.rpc_id(id, k, quantos, inteira.size(), bytes.slice(k * PEDACO, (k + 1) * PEDACO))

@rpc("authority", "call_remote", "reliable", 2)
func _pedaco(k: int, quantos: int, tamanho: int, bytes: PackedByteArray) -> void:
	if k != _partes.size() or quantos < 1 or quantos * PEDACO > MAIOR or tamanho > MAIOR or bytes.size() > PEDACO:
		_partes.clear()
		return
	_partes.append(bytes)
	veio.emit(float(k + 1) / quantos)
	if _partes.size() < quantos:
		return
	var tudo := PackedByteArray()
	for parte in _partes:
		tudo.append_array(parte)
	_partes.clear()
	chegou.emit(_abrir(tudo.decompress(tamanho, FileAccess.COMPRESSION_ZSTD)))

func _abrir(bytes: PackedByteArray) -> bool:
	var json := JSON.new()
	if bytes.is_empty() or json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return false
	var d: Dictionary = json.data
	if not d.has_all(["versao", "semente", "sistemas"]) or not d["sistemas"] is Dictionary or not int(d["versao"]) in Salvar.ABRE:
		return false
	Salvar.receber(d)
	return true

# Quem chama é o Junto, a cada quadro de quem hospeda.
func passar(agora: int) -> void:
	if agora >= _hora_em and Junto.gente.size() > 1:
		_hora_em = agora + HORA_MS
		_hora.rpc(Jogo.tempo)

@rpc("authority", "call_remote", "reliable", 0)
func _hora(tempo: float) -> void:
	if acertar_hora and not Jogo.mando and (Jogo.sono == null or not Jogo.sono.apagou()) and is_finite(tempo) and absf(tempo - Jogo.tempo) > FOLGA_S:
		Jogo.tempo = tempo
