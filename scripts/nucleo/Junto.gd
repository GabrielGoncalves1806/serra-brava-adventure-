extends Node
# Jogar com um amigo na mesma rede: quem está na ilha, quem entra e quem sai. Um hospeda, e os outros falam só com ele.
# Desligado, não abre porta nem gasta quadro: quem joga sozinho não passa por aqui.
# Antes de entrar a pessoa se apresenta (versão, nome, número do aparelho). Quem está na mesma rede, com a mesma versão, entra direto; até ali, não recebe nada da ilha.

signal conectou                               # visitando: quem hospeda deixou entrar
signal entrou(id: int)
signal montou(id: int)                        # hospedando: a ilha dele está de pé, ele já anda nela
signal saiu(id: int, motivo: String)
signal calou(id: int, sim: bool)              # parou de responder, ou voltou
signal acabou(motivo: String)                 # a conexão acabou sem a gente pedir; "" nunca

enum Estado { FORA, HOSPEDA, CHAMA, VISITA }

const PORTA := 24570
const MAX := 4               # pessoas, com quem hospeda
const PROTOCOLO := 2         # muda quando a conversa muda, mesmo na mesma versão do jogo
const CANAIS := 3            # 0 = o que mudou no mundo, 1 = onde cada um está, 2 = a ilha inteira
const NOME_ATE := 16
const APRESENTA_MS := 5000   # na porta sem dizer quem é, vai embora
const RECUSA_MS := 700       # o motivo chega antes de a porta fechar
const BATE_MS := 700         # de quanto em quanto se diz que está vivo
const VERSAO_OUTRA := "A versão do jogo é diferente da de quem hospeda. Os dois precisam da mesma"
const CHEIA := "A ilha está cheia"
const TIRARAM := "Quem hospeda tirou você da ilha"
const NAO_ACHEI := "Não achei a ilha. Confira se os dois estão na mesma rede e se ela está aberta"
const CAIU := "A conexão com a ilha caiu"
const FECHOU := "Quem hospedava fechou a ilha"

var estado := Estado.FORA
var cabem := MAX
var ilha := IlhaNaRede.new()  # a ilha, indo e chegando
var corpos := CorposNaRede.new()  # e quem anda nela
var conferencia := Conferencia.new()  # os blocos dos dois lados são os mesmos?
var pedidos := PedidosNaRede.new()  # e o que quem visita quer fazer nela
var mochilas := MochilasNaRede.new()  # e o que cada um carrega nela
var mudancas := MudancasNaRede.new()  # e o que mudou nos blocos e na água
var itens := ItensNaRede.new()  # e o que está no chão
var coisas := CoisasNaRede.new()  # e o que está fincado
var conta := ContaNaRede.new()  # e o que se ouve, se lê e se vê voar por causa disso
var noite := NoiteNaRede.new()  # e a noite, que passa quando todos deitam
var jornada := JornadaNaRede.new()  # e as missões e as receitas, que são da ilha
var mapa := MapaNaRede.new()  # e o que já se viu dela, com os marcadores
var caidos := CaidosNaRede.new()  # e os corpos de quem desmaiou
var recado := ""             # por que a última visita acabou, pro menu dizer
var gente := {}              # id -> {nome, numero}. 1 é quem hospeda. Só quem já entrou
var chama_ms := 6000         # quanto se espera alguém atender
var cala_ms := 3000          # sem ouvir nada disto, parou de responder
var cai_ms := 30000          # e disto, caiu
var _peer: ENetMultiplayerPeer
var _na_porta := {}          # id -> {desde, nome, numero}; sem nome = ainda não se apresentou
var _saindo := {}            # id -> quando se solta quem foi recusado ou tirado
var _tirados := {}           # números de quem foi tirado: não voltam enquanto esta ilha estiver aberta
var _ouvi := {}              # id -> quando se ouviu por último
var _calados := {}
var _limite := 0             # chamando: até quando
var _bate_em := 0
var _antes := 0              # o relógio no quadro passado
var _anuncio := Anuncio.new()  # hospedando, grita; procurando, escuta
var _procura := false
var _porta := PORTA
var _montada := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	ilha.name = "Ilha"
	add_child(ilha)
	corpos.name = "Corpos"
	add_child(corpos)
	conferencia.name = "Conferencia"
	add_child(conferencia)
	pedidos.name = "Pedidos"
	add_child(pedidos)
	mochilas.name = "Mochilas"
	add_child(mochilas)
	mudancas.name = "Mudancas"
	add_child(mudancas)
	itens.name = "Itens"
	add_child(itens)
	coisas.name = "Coisas"
	add_child(coisas)
	conta.name = "Conta"
	add_child(conta)
	noite.name = "Noite"
	add_child(noite)
	jornada.name = "Jornada"
	add_child(jornada)
	mapa.name = "Mapa"
	add_child(mapa)
	caidos.name = "Caidos"
	add_child(caidos)
	var m := _rede()
	m.server_relay = false  # ninguém fala por cima de quem hospeda
	m.auth_timeout = 0.0    # quem conta o tempo na porta é isto aqui
	m.peer_connected.connect(_chegou)
	m.peer_disconnected.connect(_foi)
	m.peer_authenticating.connect(_bateu_na_porta)
	m.peer_authentication_failed.connect(func(id: int) -> void:
		_na_porta.erase(id)
		_saindo.erase(id))
	m.connection_failed.connect(func() -> void: _acabar(NAO_ACHEI))
	m.server_disconnected.connect(func() -> void:  # voltando de uma parada comprida, quem sumiu fui eu
		_acabar(CAIU if _calados.has(1) or Time.get_ticks_msec() - _antes > 1000 else FECHOU))

func _rede() -> SceneMultiplayer:
	return multiplayer as SceneMultiplayer

func ligado() -> bool:
	return estado != Estado.FORA

func visitando() -> bool:
	return estado == Estado.VISITA

func eu() -> int:
	return _rede().get_unique_id() if ligado() else 1

# O nome que os outros veem. Nunca o do aparelho.
static func meu_nome() -> String:
	var n := limpo(String(Opcoes.pegar("nome_junto")))
	return n if n != "" else "Visitante"

# De um texto que veio de fora, ou que alguém escreveu: uma linha só, e curta.
static func limpo(nome: String, ate := NOME_ATE) -> String:
	return nome.replace("\n", " ").replace("\t", " ").strip_edges().strip_escapes().left(ate).strip_edges()

# Sorteado na primeira vez e guardado: é por ele que a ilha reconhece quem volta. Não diz nada do aparelho.
static func meu_numero() -> String:
	if String(Opcoes.pegar("numero_junto")) == "":
		Opcoes.mudar("numero_junto", Crypto.new().generate_random_bytes(8).hex_encode())
		Opcoes.guardar()
	return Opcoes.pegar("numero_junto")

func hospedar(porta := PORTA) -> Error:
	sair()
	_peer = ENetMultiplayerPeer.new()
	var deu := _peer.create_server(porta, 8)  # mais que os que cabem: o que sobra ouve que está cheia. Sem dizer os canais: o Godot 4.7 os põe no lugar da banda, e quem visita joga fora as posições pra não passar dela
	if deu != OK:
		_peer = null
		return deu
	estado = Estado.HOSPEDA
	gente = {1: {"nome": meu_nome(), "numero": meu_numero()}}
	_porta = porta
	_anuncio.gritar(_o_que_gritar)
	_ligar()
	return OK

# Procurar ilhas abertas na rede; quem quer a lista lê achadas(). false = para.
func procurar(sim: bool) -> void:
	if estado != Estado.FORA or sim == _procura:
		return
	_procura = sim and _anuncio.escutar() == OK
	if not _procura:
		_anuncio.parar()
	set_process(_procura)

# endereço -> {ilha, quem, n, cabem, versao, porta, forte}. forte = hospeda num computador, e não num celular.
func achadas() -> Dictionary:
	return _anuncio.achadas

func _o_que_gritar() -> Dictionary:
	return {"ilha": Salvar.nome, "quem": meu_nome(), "n": gente.size(), "cabem": cabem, "versao": Salvar.do_jogo, "porta": _porta, "forte": not OS.has_feature("mobile")}

func entrar(endereco: String, porta := PORTA) -> Error:
	sair()
	_peer = ENetMultiplayerPeer.new()
	var deu := _peer.create_client(endereco.strip_edges(), porta, CANAIS)
	if deu != OK:
		_peer = null
		return deu
	estado = Estado.CHAMA
	recado = ""
	_limite = Time.get_ticks_msec() + chama_ms
	_ligar()
	return OK

func sair() -> void:
	procurar(false)
	if not ligado():
		return
	set_process(false)
	_anuncio.parar()
	for id: int in gente if estado == Estado.HOSPEDA else {}:  # fechou com gente dentro: o que é deles fica guardado
		if id != 1:
			mochilas.saiu(id)
	estado = Estado.FORA
	_rede().auth_callback = Callable()
	_rede().multiplayer_peer = OfflineMultiplayerPeer.new()  # o de quem nunca ligou
	_peer.close()
	_peer = null
	for lista: Dictionary in [gente, _na_porta, _saindo, _tirados, _ouvi, _calados]:
		lista.clear()
	_montada = false
	ilha.esquecer()
	conferencia.esquecer()
	pedidos.esquecer()
	mochilas.esquecer()
	mudancas.esquecer()
	itens.esquecer()
	coisas.esquecer()
	jornada.esquecer()
	mapa.esquecer()
	caidos.esquecer()
	for id: int in corpos.amigos.keys():
		corpos.tirar(id)
	_acertar_pausa()

# Põe alguém pra fora: ele fica sabendo, e não volta enquanto a ilha estiver aberta.
func tirar(id: int) -> void:
	if estado != Estado.HOSPEDA or id == 1 or not gente.has(id) or _saindo.has(id):
		return
	_tirados[gente[id]["numero"]] = true
	_voce_sai.rpc_id(id)
	_saindo[id] = Time.get_ticks_msec() + RECUSA_MS

func _recusar(id: int, motivo: String) -> void:
	_rede().send_auth(id, var_to_bytes({"nao": motivo}))
	_saindo[id] = Time.get_ticks_msec() + RECUSA_MS

func _ligar() -> void:
	_antes = Time.get_ticks_msec()
	_bate_em = 0
	_rede().auth_callback = _ler_apresentacao
	_rede().multiplayer_peer = _peer
	set_process(true)

func _acabar(motivo: String) -> void:
	if ligado():
		sair()
		recado = motivo
		acabou.emit(motivo)

# A ilha está de pé aqui, minha ou do amigo. Visitando, antes disto ela se monta com o jogo parado, como qualquer partida.
func montei(p: Principal) -> void:
	corpos.subir(p)
	_montada = estado == Estado.VISITA
	_acertar_pausa()
	if _montada:
		_ver_se_parei(Time.get_ticks_msec())  # montar demora, e não é ter dormido: se fecharem a ilha agora, o motivo é esse
		mudancas.montou()
		itens.montou()
		coisas.montou()
		_montei.rpc_id(1, Amigo.retratar(Jogo.jogador))
		jornada.montou()
		mapa.montou()
		caidos.montou()
		conferencia.comecar()

@rpc("any_peer", "call_remote", "reliable", 0)
func _montei(onde: Dictionary) -> void:
	var id := _rede().get_remote_sender_id()
	if estado == Estado.HOSPEDA and gente.has(id):
		corpos.nascer(id, onde)
		corpos.contar_roupas(id)
		mochilas.deve(id)
		if Jogo.sono.apagou():
			noite.contar_a(id, Jogo.sono.fase, Jogo.sono.falta())
		montou.emit(id)

# Só com mais alguém aqui o menu deixa de parar o mundo.
func _acertar_pausa() -> void:
	var junto := estado == Estado.HOSPEDA and gente.size() > 1 or _montada
	if Jogo.em_rede != junto:
		Jogo.em_rede = junto
		Jogo.pausar(Jogo.pausado)

# ---- na porta

func _bateu_na_porta(id: int) -> void:
	_segurar(id)
	if estado == Estado.HOSPEDA:
		_na_porta[id] = {"desde": Time.get_ticks_msec()}
	else:
		_rede().send_auth(id, var_to_bytes({"protocolo": PROTOCOLO, "versao": Salvar.do_jogo, "nome": meu_nome(), "numero": meu_numero(), "forte": not OS.has_feature("mobile")}))

# O ENet só desiste de alguém depois de cai_ms: um celular que apagou a tela por uns segundos volta de onde estava.
func _segurar(id: int) -> void:
	var p := _peer.get_peer(id)
	if p != null:
		p.set_timeout(32, cai_ms, cai_ms)
		p.throttle_configure(5000, 32, 0)  # senão, com a rede irregular, ele joga fora os pacotes de posição justo quando mais fazem falta

func _ler_apresentacao(id: int, bytes: PackedByteArray) -> void:
	var d: Variant = bytes_to_var(bytes) if bytes.size() <= 512 else null
	if estado == Estado.HOSPEDA:
		_quem_e(id, d if d is Dictionary else {})
	elif d is Dictionary and d.get("nao") is String:
		_acabar.call_deferred(String(d["nao"]))  # daqui, no meio da leitura, não se fecha a conexão
	elif d is Dictionary and d.has("sim"):
		_limite = Time.get_ticks_msec() + chama_ms
		_rede().complete_auth(id)

func _quem_e(id: int, d: Dictionary) -> void:
	if not _na_porta.has(id) or _na_porta[id].has("nome") or _saindo.has(id):
		return
	if not (d.get("versao") is String and d.get("nome") is String and d.get("numero") is String) \
			or typeof(d.get("protocolo")) != TYPE_INT or d["numero"] == "" or d["protocolo"] != PROTOCOLO or d["versao"] != Salvar.do_jogo:
		_recusar(id, VERSAO_OUTRA)
		return
	var nome := limpo(d["nome"])
	_na_porta[id].merge({"nome": nome if nome != "" else "Visitante", "numero": String(d["numero"]).left(32), "forte": d.get("forte") is bool and d["forte"]})
	if _tirados.has(_na_porta[id]["numero"]):
		_recusar(id, TIRARAM)
	elif gente.size() - int(_com_o_numero(_na_porta[id]["numero"]) != 0) >= cabem:
		_recusar(id, CHEIA)
	else:
		_rede().send_auth(id, var_to_bytes({"sim": true}))
		_rede().complete_auth(id)

# Quem está na ilha com este número, sem contar quem hospeda; 0 = ninguém.
func _com_o_numero(numero: String) -> int:
	for id: int in gente:
		if id != 1 and gente[id]["numero"] == numero:
			return id
	return 0

# ---- dentro

func _chegou(id: int) -> void:
	_ouvi[id] = Time.get_ticks_msec()
	if estado == Estado.HOSPEDA:
		var antes := _com_o_numero(_na_porta[id]["numero"])
		if antes != 0:  # caiu e voltou antes de se dar por falta dele: o de antes já não é ninguém
			_soltar(antes)
		gente[id] = {"nome": _na_porta[id]["nome"], "numero": _na_porta[id]["numero"], "forte": _na_porta[id]["forte"]}
		_na_porta.erase(id)
		_acertar_pausa()
		_dizer_quem_esta()
		entrou.emit(id)
	elif id == 1:
		estado = Estado.VISITA
		conectou.emit()

func _foi(id: int) -> void:
	if estado != Estado.HOSPEDA or not gente.has(id):
		return
	var nome: String = gente[id]["nome"]
	var caiu := _calados.has(id)
	mochilas.saiu(id)
	mudancas.saiu(id)
	itens.saiu(id)
	coisas.saiu(id)
	jornada.saiu(id)
	mapa.saiu(id)
	caidos.saiu(id)
	corpos.tirar(id)
	for lista: Dictionary in [gente, _ouvi, _calados, _saindo]:
		lista.erase(id)
	_acertar_pausa()
	_dizer_quem_esta()
	saiu.emit(id, "A conexão de %s caiu" % nome if caiu else "%s saiu da ilha" % nome)

func _dizer_quem_esta() -> void:
	var nomes := {}
	for id: int in gente:
		nomes[id] = gente[id]["nome"]
	_estao.rpc(nomes)

# O número de cada um fica com quem hospeda: os outros só precisam do nome.
@rpc("authority", "call_remote", "reliable", 0)
func _estao(nomes: Dictionary) -> void:
	for id: int in gente.keys():
		if not nomes.has(id):
			var nome: String = gente[id]["nome"]
			gente.erase(id)
			corpos.tirar(id)
			saiu.emit(id, "%s saiu da ilha" % nome)
	for id: Variant in nomes:
		if id is int and nomes[id] is String and not gente.has(id):
			gente[id] = {"nome": limpo(nomes[id])}
			if id != eu():
				entrou.emit(id)

@rpc("authority", "call_remote", "reliable", 0)
func _voce_sai() -> void:
	_acabar.call_deferred(TIRARAM)

@rpc("any_peer", "call_remote", "unreliable", 1)
func _vivo() -> void:
	ouvi(_rede().get_remote_sender_id())

# Parou de responder, e ainda não caiu?
func calado(id: int) -> bool:
	return _calados.has(id)

# Chegou alguma coisa desta pessoa.
func ouvi(id: int) -> void:
	_ouvi[id] = Time.get_ticks_msec()
	if _calados.erase(id):
		calou.emit(id, false)

func _process(_dt: float) -> void:
	var agora := Time.get_ticks_msec()
	_ver_se_parei(agora)
	_anuncio.passar(agora)
	if estado == Estado.FORA:
		return
	if estado == Estado.CHAMA:
		if agora > _limite:
			_acabar(NAO_ACHEI)
		return
	if estado == Estado.HOSPEDA:
		ilha.passar(agora)
	if gente.size() > 1:
		corpos.passar(agora)
		conferencia.passar()
		mudancas.passar(agora)
		coisas.passar(agora)
		jornada.passar(agora)
		mapa.passar(agora)
		caidos.passar()
		itens.passar(agora)
		mochilas.passar(agora)
	for id: int in _na_porta.keys():
		if not _saindo.has(id) and agora - int(_na_porta[id]["desde"]) > APRESENTA_MS:
			_soltar(id)
	for id: int in _saindo.keys():
		if agora >= _saindo[id]:
			_soltar(id)
	if agora >= _bate_em:
		_bate_em = agora + BATE_MS
		if not _ouvi.is_empty():
			_vivo.rpc()
	for id: int in _ouvi.keys():
		var ha: int = agora - _ouvi[id]
		if ha >= cai_ms:
			if estado == Estado.VISITA:
				_calados[id] = true
				_acabar(CAIU)
				return
			_soltar(id)
		elif ha >= cala_ms and not _calados.has(id):
			_calados[id] = true
			calou.emit(id, true)

# Se quem parou fui eu (a tela apagou, ou um quadro comprido), o silêncio não é dos outros.
func _ver_se_parei(agora: int) -> void:
	var parado := agora - _antes
	_antes = agora
	if parado <= 1000:
		return
	for id: int in _ouvi:
		_ouvi[id] += parado
	for id: int in _saindo:
		_saindo[id] += parado
	for id: int in _na_porta:
		_na_porta[id]["desde"] += parado

func _soltar(id: int) -> void:
	_na_porta.erase(id)
	_saindo.erase(id)
	_rede().disconnect_peer(id)
	_foi(id)
