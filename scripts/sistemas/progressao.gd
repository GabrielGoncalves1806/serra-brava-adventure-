extends Node
class_name Progressao
# A jornada: anota o que já foi feito e, por aí, quais nós da árvore de caminhos acabaram. Feito uma vez, continua feito.
# Condição: "fabricou:machado1"; "a|b" = tanto faz qual; "matou:goblin*3" = três vezes.

const COM_O_QUE := {"parede": "bloco_tabua", "telha": "telha", "escada": "escada_tabua", "janela": "janela"}  # "ergueu:parede" vale com qualquer material; a receita que se mostra é esta
const NAO_COUBE := "Não coube na mochila. Continua esperando"
const DICA := "dica:"  # a dica que já apareceu: é de cada um, e não da ilha

var _feitos: Dictionary = {}   # condição -> true
var _conta: Dictionary = {}    # a que pede mais de uma vez, sem o "*3" -> quantas já foram
var _rodada: Dictionary = {}   # nó que não acaba -> quantas nesta volta
var _vezes: Dictionary = {}    # e quantas voltas já deu
var _premios: Dictionary = {}  # missão cumprida -> quantos prêmios dela esperam quem joga aqui
var _seguindo := ""            # o nó que a pessoa escolheu; "" = o que o jogo sugere
var _ramo := Caminhos.TRONCO   # de onde sai a sugestão
static var _partes: Dictionary = {}  # condição -> as alternativas dela, cada uma [o quê, quantas vezes]
static var _onde: Dictionary = {}    # o quê -> os nós que pedem

func _enter_tree() -> void:
	add_to_group("persistente")
	Eventos.item_fabricado.connect(func(id: StringName) -> void: marcar("fabricou:" + id))
	Eventos.construido.connect(func(id: StringName, _p: Vector3i) -> void:
		marcar("construiu:" + id)
		marcar("ergueu")
		if Trofeus.tem(id):
			marcar("pendurou"))
	Eventos.extraiu.connect(func(id: StringName) -> void: marcar("extraiu:" + id))
	Eventos.plantou.connect(func(_cultura: String) -> void: marcar("plantou"))
	Eventos.automatizou.connect(marcar)
	Eventos.fez.connect(marcar)
	if _onde.is_empty():
		for n: Dictionary in Dados.objetivos_arr:
			for c: String in n["condicoes"]:
				for a: Array in _alternativas(c):
					if not _onde.get_or_add(a[0], []).has(n):
						_onde[a[0]].append(n)
	Jogo.concluidos = []

static func _alternativas(condicao: String) -> Array:
	if not _partes.has(condicao):
		_partes[condicao] = Array(condicao.split("|")).map(func(c: String) -> Array:
			return [c.get_slice("*", 0), int(c.get_slice("*", 1)) if c.contains("*") else 1])
	return _partes[condicao]

func marcar(condicao: String, quantos := 1) -> void:
	var nova := not _feitos.has(condicao)
	if not Jogo.mando:  # a jornada é da ilha, e quem conta é quem hospeda. A dica é de cada um
		var dele := JornadaNaRede.so_ele_sabe(condicao)
		if nova and (dele or condicao.begins_with(DICA)):
			_feitos[condicao] = true
			if dele:
				Junto.jornada.contar(condicao)
		return
	_feitos[condicao] = true
	var mudou := nova
	var novos := []
	for n: Dictionary in _onde.get(condicao, []):
		if Jogo.concluidos.has(n["id"]) or not nova and not _pede_mais(n, condicao):
			continue
		if Caminhos.repete(n):
			if Caminhos.estado(n, Jogo.concluidos) != Caminhos.Estado.ABERTO:
				continue  # o que não acaba só conta depois de aberto
			if _deu_a_volta(n, quantos):
				novos.append(n["id"])
		mudou = true
	if mudou:
		_conta[condicao] = _conta.get(condicao, 0) + quantos
		novos.append_array(_recontar(_onde.get(condicao, [])))
		if novos.has(_seguindo):
			_seguindo = ""  # e a sugestão continua no ramo dele
		Eventos.jornada_mudou.emit()
	for id: String in novos:
		_premiar(id)
		Eventos.objetivo_concluido.emit(id)

func _pede_mais(n: Dictionary, condicao: String) -> bool:
	return n["condicoes"].any(func(c: String) -> bool: return _alternativas(c).any(func(a: Array) -> bool: return a[0] == condicao and a[1] > 1))

func _deu_a_volta(n: Dictionary, quantos: int) -> bool:
	var id: String = n["id"]
	_rodada[id] = _rodada.get(id, 0) + quantos
	if _rodada[id] < _alternativas(n["condicoes"][0])[0][1]:
		return false
	_rodada[id] -= _alternativas(n["condicoes"][0])[0][1]
	_vezes[id] = vezes(id) + 1
	return true

func feito(condicao: String) -> bool:
	return _alternativas(condicao).any(func(a: Array) -> bool:
		return _feitos.has(a[0]) if a[1] == 1 else _conta.get(a[0], 0) >= a[1])

# Do passo de um nó: quanto já foi e quanto é, pra "2 de 3".
func quanto(id: String, n: int) -> Vector2i:
	var o := Caminhos.no(id)
	var a: Array = _alternativas(o["condicoes"][n])[0]
	if passo_feito(id, n) or a[1] == 1:
		return Vector2i(int(passo_feito(id, n)), 1) if a[1] == 1 else Vector2i(a[1], a[1])
	return Vector2i(mini(_rodada.get(id, 0) if Caminhos.repete(o) else _conta.get(a[0], 0), a[1]), a[1])

func feitos() -> Array:
	return _feitos.keys()

func passo_feito(id: String, n: int) -> bool:
	var o := Caminhos.no(id)
	return Jogo.concluidos.has(id) or not o.is_empty() and not Caminhos.repete(o) and feito(o["condicoes"][n])

# O primeiro passo por fazer.
func passo_de_agora(n: Dictionary) -> int:
	for i in n["passos"].size():
		if not passo_feito(n["id"], i):
			return i
	return 0

# A receita que ele pede; {} = não se faz com material, ou a coisa já está na mochila.
func receita_de_agora(n: Dictionary) -> Dictionary:
	var c: String = _alternativas(n["condicoes"][passo_de_agora(n)])[0][0]
	var id: String = COM_O_QUE.get(c.get_slice(":", 1), "") if c.begins_with("ergueu:") else c.get_slice(":", 1)
	if not c.get_slice(":", 0) in ["fabricou", "construiu", "ergueu"] or id == "" or Jogo.inventario == null or Jogo.inventario.contar(StringName(id)) > 0:
		return {}
	for r: Dictionary in Dados.receitas_arr:
		if r["saida"] == id:
			return r
	return {}

# Tudo o que esta receita leva: o material e, na melhoria, a ferramenta de antes.
static func leva(r: Dictionary) -> Dictionary:
	var tudo: Dictionary = r.get("custo", {}).duplicate()
	if r.get("exige") != null:
		tudo[r["exige"]] = 1
	return tudo

# O passo de agora, pra ler sozinho: antes de colocar, tem que fabricar.
func ordem_de_agora(n: Dictionary) -> String:
	var r := receita_de_agora(n)
	if not r.is_empty() and not String(n["condicoes"][passo_de_agora(n)]).begins_with("fabricou"):  # construiu ou ergueu
		return "Fabricar " + Dados.nome(StringName(r["saida"])).to_lower()
	return n["passos"][passo_de_agora(n)]

# O prêmio espera na Jornada, um inteiro pra cada um que está na ilha agora.
func _premiar(id: String) -> void:
	_premios[id] = _premios.get(id, 0) + 1
	for quem: int in Junto.gente if Junto.estado == Junto.Estado.HOSPEDA else {}:
		if quem != 1:
			Jogo.visitantes.premiar(Junto.gente[quem]["numero"], id)

# missão -> quantos prêmios dela esperam por esta pessoa. Os de quem visita ficam com quem hospeda.
func premios_de(quem: Jogador) -> Dictionary:
	if quem is Amigo:
		var id: int = (quem as Amigo).id
		return Jogo.visitantes.de(Junto.gente[id]["numero"])["premios"] if Junto.gente.has(id) else {}
	return _premios

# Os que esperam quem joga aqui, na ordem em que foram ganhos.
func esperam() -> Array:
	return _premios.keys()

# Quem chama é o pedido. id: a missão; "" = todos. Cada prêmio vai inteiro ou não vai: o que não coube continua esperando.
func resgatar(quem: Jogador, id: String) -> String:
	var espera := premios_de(quem)
	if espera.is_empty() or id != "" and not espera.has(id):
		return "Este prêmio você já pegou"
	var pegou := 0
	var ficou := 0
	for qual: String in [id] if id != "" else espera.keys():
		var da: Dictionary = Caminhos.no(qual)["recompensa"]
		while espera.has(qual):
			if not _cabe(da, quem.inventario):
				ficou += 1
				break
			for item: String in da:
				quem.inventario.adicionar(StringName(item), int(da[item]))
			pegou += 1
			espera[qual] -= 1
			if espera[qual] <= 0:
				espera.erase(qual)
	if pegou > 0:
		Junto.conta.som_pra(quem, "pegar")
		Eventos.jornada_mudou.emit()
	return "" if ficou == 0 else NAO_COUBE

static func _cabe(da: Dictionary, mochila: Inventario) -> bool:
	var ensaio := Inventario.do_jogador()
	ensaio.calada = true
	ensaio.slots = mochila.slots.duplicate(true)
	return da.keys().all(func(item: String) -> bool: return ensaio.adicionar(StringName(item), int(da[item])) == 0)

# Do arquivo ou da rede: só missão que existe, e número que faça sentido.
static func premios_conferidos(d: Variant) -> Dictionary:
	var r := {}
	for id: Variant in d if d is Dictionary else {}:
		if id is String and not Caminhos.no(id).is_empty() and (d[id] is int or d[id] is float) and is_finite(d[id]) and d[id] >= 1:
			r[id] = mini(int(d[id]), 999)
	return r

func vezes(id: String) -> int:
	return _vezes.get(id, 0)

# O nó de agora: o que a pessoa segue ou, sem escolha, o que o jogo sugere. Sempre tem um.
func atual() -> Dictionary:
	var n := Caminhos.no(_seguindo)
	if not n.is_empty() and Caminhos.estado(n, Jogo.concluidos) == Caminhos.Estado.ABERTO:
		return n
	return Caminhos.proximo(_ramo, Jogo.concluidos)

func seguindo() -> String:
	return _seguindo

# Só dá pra seguir o que já abriu e não acabou.
func seguir(id: String) -> void:
	var n := Caminhos.no(id)
	if n.is_empty() or Caminhos.estado(n, Jogo.concluidos) != Caminhos.Estado.ABERTO:
		return
	_seguindo = id
	_ramo = n["ramo"]
	Eventos.jornada_mudou.emit()

# Volta pra sugestão do jogo, a partir do tronco.
func largar() -> void:
	_seguindo = ""
	_ramo = Caminhos.TRONCO
	Eventos.jornada_mudou.emit()

# Devolve os que acabaram agora.
func _recontar(quais: Array) -> Array:
	var novos := []
	for n: Dictionary in quais:
		if not Caminhos.repete(n) and not Jogo.concluidos.has(n["id"]) and not novos.has(n["id"]) and n["condicoes"].all(feito):
			novos.append(n["id"])
	Jogo.concluidos = Jogo.concluidos + novos
	return novos

func id_save() -> StringName:
	return &"progressao"

func salvar() -> Dictionary:
	var d := {"feitos": _feitos.keys(), "conta": _conta.duplicate(), "rodada": _rodada.duplicate(), "vezes": _vezes.duplicate(), "concluidos": Jogo.concluidos.duplicate(), "seguindo": _seguindo, "ramo": _ramo}
	if not _premios.is_empty():  # sem nenhum esperando, a partida grava como sempre
		d["premios"] = _premios.duplicate()
	return d

func carregar(d: Dictionary) -> void:
	_feitos.clear()
	for c: String in d.get("feitos", []):
		_feitos[c] = true
	_conta = _inteiros(d.get("conta", {}))
	_rodada = _inteiros(d.get("rodada", {}))
	_vezes = _inteiros(d.get("vezes", {}))
	_premios = premios_conferidos(d.get("premios"))  # missão cumprida antes de o prêmio esperar já o deu
	_seguindo = d.get("seguindo", "")
	_ramo = d.get("ramo", Caminhos.TRONCO)
	Jogo.concluidos = d.get("concluidos", []).filter(func(id: String) -> bool: return not Caminhos.no(id).is_empty())
	var antiga := not d.has("concluidos")
	if antiga:
		var lembrado := Passado.lembrar(_feitos.keys(), feito)
		for c: String in lembrado:
			if lembrado[c] > 0:
				_feitos[c] = true
				_conta[c] = lembrado[c]
	_recontar(Dados.objetivos_arr)
	if antiga:
		Jogo.concluidos = Caminhos.com_o_tronco(Jogo.concluidos)
	Eventos.jornada_mudou.emit()

# Alguma missão pede isto?
static func pedem(condicao: String) -> bool:
	return _onde.has(condicao)

# ---- com um amigo na ilha

# O que é de todos.
func da_ilha() -> Dictionary:
	return {"feitos": _feitos.keys().filter(func(c: String) -> bool: return not c.begins_with(DICA)), "concluidos": Jogo.concluidos, "conta": _conta, "rodada": _rodada, "vezes": _vezes}

# E o que é de quem joga aqui: a missão que segue e as dicas que já leu.
func da_pessoa() -> Dictionary:
	return {"seguindo": _seguindo, "ramo": _ramo, "dicas": _feitos.keys().filter(func(c: String) -> bool: return c.begins_with(DICA))}

# Vem de fora, e vai pro arquivo de quem hospeda. {} = nada que preste.
static func da_pessoa_conferida(d: Variant) -> Dictionary:
	if not (d is Dictionary and d.get("seguindo") is String and d.get("ramo") is String and d.get("dicas") is Array):
		return {}
	var dicas: Array = d["dicas"].filter(func(c: Variant) -> bool: return c is String and c.begins_with(DICA) and c.length() <= 32).slice(0, 64)
	return {"seguindo": d["seguindo"] if not Caminhos.no(d["seguindo"]).is_empty() else "", "ramo": d["ramo"] if Caminhos.RAMOS.has(d["ramo"]) else Caminhos.TRONCO, "dicas": dicas}

# A jornada desta ilha, no formato do save, com o que é de quem chega no lugar do que é de quem hospeda.
static func pra_quem_chega(salva: Dictionary, dele: Dictionary, premios: Dictionary) -> Dictionary:
	var feitos: Array = salva["feitos"].filter(func(c: String) -> bool: return not c.begins_with(DICA)) + dele.get("dicas", [])
	return salva.merged({"feitos": feitos, "seguindo": dele.get("seguindo", ""), "ramo": dele.get("ramo", Caminhos.TRONCO), "premios": premios}, true)

# Visitando: os prêmios que me esperam, pela conta de quem hospeda.
func premios_de_fora(d: Dictionary) -> void:
	_premios = premios_conferidos(d)
	Eventos.jornada_mudou.emit()

# Visitando: a jornada andou na ilha de quem hospeda.
func por_de_fora(novo: Dictionary, acabaram: Array) -> void:
	for c: String in novo["feitos"]:
		_feitos[c] = true
	_conta.merge(novo["conta"], true)
	_rodada.merge(novo["rodada"], true)
	_vezes.merge(novo["vezes"], true)
	Jogo.concluidos = Jogo.concluidos + novo["concluidos"].filter(func(id: String) -> bool: return not Jogo.concluidos.has(id) and not Caminhos.no(id).is_empty())
	if acabaram.has(_seguindo):
		_seguindo = ""
	Eventos.jornada_mudou.emit()
	for id: String in acabaram:
		Eventos.objetivo_concluido.emit(id)

static func _inteiros(d: Dictionary) -> Dictionary:
	var r := {}
	for k: String in d:
		r[k] = int(d[k])
	return r
