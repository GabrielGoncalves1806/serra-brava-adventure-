extends Node
class_name JornadaNaRede
# A jornada e as receitas são da ilha: quem hospeda conta, o que um cumpre ou aprende vale pros dois, e cada um segue o que quiser na sua tela.
# Mora em Junto.jornada: o mesmo lugar nos dois jogos.

const JUNTA_MS := 150
# O que só o aparelho de quem visita sabe, e ele conta. O resto quem hospeda vê acontecer.
const SO_ELE_SABE := ["viu:", "chegou:", "achou:", "desceu:", "vestiu:", "comeu_prato", "subiu:cogumelo", "atravessou:ponte"]
const LISTAS := ["feitos", "concluidos", "receitas"]
const CONTAS := ["conta", "rodada", "vezes"]

var _tem := {}          # hospedando: id de quem já recebeu a ilha
var _mandei := {}       # a jornada como eles a conhecem
var _premios := {}      # id -> os que o esperam, como ele sabe
var _acabaram := []     # missões cumpridas desde então, a que se repete também
var _mudou := false
var _manda_em := 0
var _de_pe := false
var _espera: Array = []      # visitando: o que chegou antes de a ilha ficar de pé
var _por_contar: Array = []  # e o que se fez antes disso
var _meus: Variant = null    # e os prêmios que me esperam

func esquecer() -> void:
	_calar()
	_tem.clear()
	_premios.clear()
	_acabaram.clear()
	_espera.clear()
	_meus = null
	_por_contar.clear()
	_mudou = false
	_de_pe = false

func _calar() -> void:
	if Eventos.jornada_mudou.is_connected(_anotar):
		Eventos.jornada_mudou.disconnect(_anotar)
		Eventos.receitas_novas.disconnect(_aprendeu)
		Eventos.objetivo_concluido.disconnect(_acabou)

func comecar(id: int) -> void:
	if _tem.is_empty():
		_calar()
		Eventos.jornada_mudou.connect(_anotar)
		Eventos.receitas_novas.connect(_aprendeu)
		Eventos.objetivo_concluido.connect(_acabou)
		_mandei = _como_esta()
	_tem[id] = true
	_mudou = true

func saiu(id: int) -> void:
	_premios.erase(id)
	if _tem.erase(id) and _tem.is_empty():
		_calar()
		_acabaram.clear()
		_mudou = false

func _anotar() -> void:
	_mudou = true

func _aprendeu(_ids: Array) -> void:
	_mudou = true

func _acabou(id: String) -> void:
	_acabaram.append(id)
	_mudou = true

func parada() -> bool:
	return not _mudou

static func _como_esta() -> Dictionary:
	return Jogo.progressao.da_ilha().merged({"receitas": Jogo.receitas.keys()}).duplicate(true)

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if not _mudou or agora < _manda_em or Jogo.progressao == null:
		return
	_manda_em = agora + JUNTA_MS
	_mudou = false
	_contar_premios()
	var esta := _como_esta()
	var novo := {}
	for nome: String in LISTAS:
		novo[nome] = esta[nome].filter(func(x: String) -> bool: return not _mandei[nome].has(x))
	for nome: String in CONTAS:
		novo[nome] = {}
		for x: String in esta[nome]:
			if _mandei[nome].get(x) != esta[nome][x]:
				novo[nome][x] = esta[nome][x]
	_mandei = esta
	var acabaram := _acabaram.duplicate()
	_acabaram.clear()
	if not acabaram.is_empty() or novo.values().any(func(v: Variant) -> bool: return not v.is_empty()):
		for id: int in _tem:
			_andou.rpc_id(id, novo, acabaram)

# Antes da missão cumprida: quem festeja já tem o prêmio esperando.
func _contar_premios() -> void:
	for id: int in _tem:
		var espera: Dictionary = Jogo.visitantes.de(Junto.gente[id]["numero"])["premios"]
		if _premios.get(id) != espera:
			_premios[id] = espera.duplicate()
			_seus.rpc_id(id, espera)

@rpc("authority", "call_remote", "reliable", 0)
func _seus(premios: Dictionary) -> void:
	if not _de_pe:
		_meus = premios
	elif Jogo.progressao != null:
		Jogo.progressao.premios_de_fora(premios)

@rpc("authority", "call_remote", "reliable", 0)
func _andou(novo: Dictionary, acabaram: Array) -> void:
	if not LISTAS.all(func(n: String) -> bool: return novo.get(n) is Array and novo[n].all(func(x: Variant) -> bool: return x is String)) \
			or not CONTAS.all(func(n: String) -> bool: return novo.get(n) is Dictionary and novo[n].keys().all(func(x: Variant) -> bool: return x is String and novo[n][x] is int)):
		return
	if not _de_pe:
		_espera.append([novo, acabaram])
	elif Jogo.progressao != null:
		Jogo.descobertas.por_de_fora(novo["receitas"])
		Jogo.progressao.por_de_fora(novo, acabaram.filter(func(x: Variant) -> bool: return x is String and not Caminhos.no(x).is_empty()))

func montou() -> void:
	_de_pe = true
	if _meus != null:
		_seus(_meus)
	for veio: Array in _espera:
		_andou(veio[0], veio[1])
	_espera.clear()
	for condicao: String in _por_contar:
		_fiz.rpc_id(1, condicao)
	_por_contar.clear()

# ---- o que quem visita fez

static func so_ele_sabe(condicao: String) -> bool:
	return SO_ELE_SABE.any(func(c: String) -> bool: return condicao.begins_with(c) if c.ends_with(":") else condicao == c)

func contar(condicao: String) -> void:
	if not Junto.visitando():
		return
	if _de_pe:
		_fiz.rpc_id(1, condicao)
	else:
		_por_contar.append(condicao)

func usei_a_mesa(estacao: String) -> void:
	if Junto.visitando() and _de_pe:
		_mesa.rpc_id(1, estacao)

@rpc("any_peer", "call_remote", "reliable", 0)
func _fiz(condicao: String) -> void:
	if _e_da_ilha(multiplayer.get_remote_sender_id()) and so_ele_sabe(condicao) and Progressao.pedem(condicao):
		Jogo.progressao.marcar(condicao)

@rpc("any_peer", "call_remote", "reliable", 0)
func _mesa(estacao: String) -> void:
	if _e_da_ilha(multiplayer.get_remote_sender_id()):
		Jogo.descobertas.usou(estacao)

static func _e_da_ilha(id: int) -> bool:
	return Junto.estado == Junto.Estado.HOSPEDA and Junto.gente.has(id) and Jogo.progressao != null and Jogo.descobertas != null
