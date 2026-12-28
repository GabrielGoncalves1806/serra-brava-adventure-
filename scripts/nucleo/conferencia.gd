extends Node
class_name Conferencia
# A mesma semente não dá a mesma ilha em todo aparelho: do Mac pro Android, uma viga da Terra Grande nasce um bloco mais alta (medido em 28/12/2026).
# Então quem chega manda a soma de cada pedaço de 16 x 16, e quem hospeda devolve inteiro o que não bate com o dele. Mora em Junto.conferencia.

signal acabou(certos: int)    # visitando: tudo conferido, e quantos pedaços vieram trocados

const POR_QUADRO_US := 3000   # dos dois lados: ninguém pode sentir
const LOTE := 64              # pedaços por recado
const TAMANHO := Mundo.CHUNK * Mundo.CHUNK * Mundo.TAM.y

var trocados := 0
var _por_somar: Array = []    # visitando: os que faltam
var _somas := PackedInt64Array()  # x, z, soma, um atrás do outro
var _por_ver := {}            # hospedando: id -> PackedInt64Array que ele mandou
var _de_olho := false

func esquecer() -> void:
	_por_somar.clear()
	_somas.clear()
	_por_ver.clear()
	_de_olho = false
	trocados = 0

# Visitando, com a ilha de pé. A ilha que se levantar depois entra na conta quando chegar.
func comecar() -> void:
	esquecer()
	_por_somar = Jogo.mundo.pedacos()
	_de_olho = true
	Jogo.arquipelago.chegou.connect(func(ilha: Ilha) -> void:
		if _de_olho:
			for x in ilha.trecho.lado.x / Mundo.CHUNK:
				for z in ilha.trecho.lado.y / Mundo.CHUNK:
					_por_somar.append(ilha.trecho.origem / Mundo.CHUNK + Vector2i(x, z)))

static func soma(mundo: Mundo, c: Vector2i) -> int:
	return hash(mundo.quadrado(c.x * Mundo.CHUNK, c.y * Mundo.CHUNK, Mundo.CHUNK))

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar() -> void:
	if Jogo.mundo == null or _por_somar.is_empty() and _por_ver.is_empty():
		return
	var de := Time.get_ticks_usec()
	while not _por_somar.is_empty() and Time.get_ticks_usec() - de < POR_QUADRO_US:
		var c: Vector2i = _por_somar.pop_back()
		_somas.append_array([c.x, c.y, soma(Jogo.mundo, c)])
		if _somas.size() >= LOTE * 3 or _por_somar.is_empty():
			_confere.rpc_id(1, _somas, _por_somar.is_empty())
			_somas.clear()
	for id: int in _por_ver.keys():
		var fila: Array = _por_ver[id]
		while not fila.is_empty() and Time.get_ticks_usec() - de < POR_QUADRO_US:
			_ver(id, fila)
		if fila.is_empty():
			_por_ver.erase(id)

@rpc("any_peer", "call_remote", "reliable", 2)
func _confere(somas: PackedInt64Array, ultimo: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if Junto.estado != Junto.Estado.HOSPEDA or not Junto.gente.has(id) or somas.size() % 3 != 0 or somas.size() > LOTE * 3:
		return
	var fila: Array = _por_ver.get_or_add(id, [])
	for k in range(0, somas.size(), 3):
		fila.append([Vector2i(somas[k], somas[k + 1]), somas[k + 2]])
	if ultimo:
		fila.append([])

func _ver(id: int, fila: Array) -> void:
	var um: Array = fila.pop_front()
	if um.is_empty():
		_conferido.rpc_id(id)
		return
	var c: Vector2i = um[0]
	if Jogo.mundo.tem_blocos(c) and soma(Jogo.mundo, c) != um[1]:  # ilha que aqui ainda não se levantou, não há com que comparar
		_certo.rpc_id(id, c, Jogo.mundo.quadrado(c.x * Mundo.CHUNK, c.y * Mundo.CHUNK, Mundo.CHUNK).compress(FileAccess.COMPRESSION_ZSTD))
		Junto.mudancas.contar_a_corrente(id, c)

# O pedaço como ele é na ilha de quem hospeda: troca só os blocos que diferem. No mesmo canal do que muda, senão um pedaço velho chegaria por cima do novo.
@rpc("authority", "call_remote", "reliable", 0)
func _certo(c: Vector2i, bytes: PackedByteArray) -> void:
	if Jogo.mundo == null or Jogo.mando or bytes.size() > TAMANHO * 2:
		return
	var de_la := bytes.decompress(TAMANHO, FileAccess.COMPRESSION_ZSTD)
	if de_la.size() != TAMANHO or not Jogo.mundo.tem_blocos(c):
		return
	trocados += 1
	var daqui := Jogo.mundo.quadrado(c.x * Mundo.CHUNK, c.y * Mundo.CHUNK, Mundo.CHUNK)
	for i in TAMANHO:
		if daqui[i] != de_la[i]:
			Jogo.mundo.definir_bloco(Vector3i(c.x * Mundo.CHUNK + i % Mundo.CHUNK, i / (Mundo.CHUNK * Mundo.CHUNK), c.y * Mundo.CHUNK + i / Mundo.CHUNK % Mundo.CHUNK), de_la[i])

@rpc("authority", "call_remote", "reliable", 0)
func _conferido() -> void:
	acabou.emit(trocados)
