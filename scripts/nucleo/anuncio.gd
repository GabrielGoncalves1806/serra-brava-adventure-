extends RefCounted
class_name Anuncio
# Achar a ilha sozinho na rede de casa: quem hospeda grita quem é a cada segundo, quem procura escuta. Do jeito do Hesper.
# Vai o nome da ilha e o de quem hospeda, e mais nada de ninguém: o endereço, quem escuta já vê de onde veio.

static var porta_de_sempre := 24571 if DisplayServer.get_name() != "headless" else 20000 + OS.get_process_id() % 40000  # cada teste na sua: vários rodam juntos
const CADA_MS := 1000
const SOME_MS := 3500        # parou de gritar: sai da lista
const REDES_MS := 10000      # a cada tanto olha de novo em que rede está: o celular pode ter trocado
const MARCA := "valbrava"
const LISTA_ATE := 16        # ilhas; mais que isto é barulho

var achadas := {}            # endereço -> {ilha, quem, n, cabem, versao, porta, forte, visto}
var so_aqui := DisplayServer.get_name() == "headless"  # teste nunca grita na rede de verdade
var _udp: PacketPeerUDP
var _porta := 0
var _diz := Callable()       # () -> Dictionary; inválido = está escutando
var _para: Array[String] = []
var _grita_em := 0
var _redes_em := 0

# diz: o que gritar agora, chamado a cada vez, porque a conta de gente muda.
func gritar(diz: Callable, porta := Anuncio.porta_de_sempre) -> void:
	parar()
	_porta = porta
	_diz = diz
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)

func escutar(porta := Anuncio.porta_de_sempre) -> Error:
	parar()
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)  # no Android é isto que faz o Wi-Fi entregar o que é pra todos
	var deu := _udp.bind(porta, "127.0.0.1" if so_aqui else "0.0.0.0")
	if deu != OK:
		parar()
	return deu

func parar() -> void:
	if _udp != null:
		_udp.close()
	_udp = null
	_diz = Callable()
	_grita_em = 0
	_redes_em = 0
	achadas.clear()

func passar(agora := Time.get_ticks_msec()) -> void:
	if _udp == null:
		return
	if _diz.is_valid():
		if agora >= _grita_em:
			_grita_em = agora + CADA_MS
			_gritar(agora)
		return
	for vez in mini(_udp.get_available_packet_count(), 64):
		var bytes := _udp.get_packet()
		_ouvir(_udp.get_packet_ip(), bytes, agora)
	for ip: String in achadas.keys():
		if agora - int(achadas[ip]["visto"]) > SOME_MS:
			achadas.erase(ip)

func _gritar(agora: int) -> void:
	if agora >= _redes_em:
		_redes_em = agora + REDES_MS
		_para = ["127.0.0.1"] as Array[String] if so_aqui else pra_todos(IP.get_local_addresses())
	var bytes := JSON.stringify((_diz.call() as Dictionary).merged({"jogo": MARCA})).to_utf8_buffer()
	for ip in _para:
		_udp.set_dest_address(ip, _porta)
		_udp.put_packet(bytes)

func _ouvir(ip: String, bytes: PackedByteArray, agora: int) -> void:
	var d := ler(bytes)
	if not d.is_empty() and ip != "" and (achadas.has(ip) or achadas.size() < LISTA_ATE):
		d["visto"] = agora
		achadas[ip] = d

# O que veio da rede, conferido; {} = não é uma ilha.
static func ler(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > 512:
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not d.get("jogo") is String or d["jogo"] != MARCA:
		return {}
	for chave: String in ["ilha", "quem", "versao"]:
		if not d.get(chave) is String:
			return {}
	for chave: String in ["n", "cabem", "porta"]:
		if not d.get(chave) is float:
			return {}
	if d["porta"] < 1024 or d["porta"] > 65535 or String(d["versao"]).length() > 40:
		return {}
	return {"ilha": Junto.limpo(d["ilha"], 24), "quem": Junto.limpo(d["quem"]), "versao": d["versao"], "n": int(d["n"]), "cabem": int(d["cabem"]),
		"porta": int(d["porta"]), "forte": d.get("forte") is bool and d["forte"]}

# Pra onde gritar: o "todo mundo" de cada rede de casa em que este aparelho está. Tem roteador que só passa o geral, e tem os que só passam o da rede.
static func pra_todos(enderecos: PackedStringArray) -> Array[String]:
	var lista: Array[String] = ["255.255.255.255"]
	for ip in enderecos:
		if de_casa(ip):
			var todos := ip.rsplit(".", true, 1)[0] + ".255"
			if not lista.has(todos):
				lista.append(todos)
	return lista

# É um endereço de rede local, e não o próprio aparelho nem a internet?
static func de_casa(ip: String) -> bool:
	var p := ip.split(".")
	if p.size() != 4:
		return false
	return p[0] == "10" or p[0] == "192" and p[1] == "168" or p[0] == "172" and int(p[1]) >= 16 and int(p[1]) <= 31

# Os que se passa pro amigo digitar.
static func meus() -> Array[String]:
	var lista: Array[String] = []
	for ip in IP.get_local_addresses():
		if de_casa(ip) and not lista.has(ip):
			lista.append(ip)
	return lista
