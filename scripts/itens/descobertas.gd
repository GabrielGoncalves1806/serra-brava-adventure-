extends Node
class_name Descobertas
# As receitas que a pessoa já conhece. Objetivo nenhum trava receita: cada uma aparece quando ela já teve na mão tudo de que a coisa é feita, e a mesa em que se faz.

const MESAS := {"fire": "fogueira", "furn": "fornalha", "workshop": "oficina", "mason": "mesa_pedreiro"}
const ANTIGA := "res://data/jornada_antiga.json"  # o que cada objetivo da fila de antes liberava

static var _de_antes: Array = []
var _vistos: Dictionary = {}  # todo item que já passou pela mochila -> true
var _novas: Array = []        # receitas e ferramentas deste quadro, por anunciar no fim dele: abrir uma partida no meio esquece as duas
var _achadas: Array = []
var _marcado := false

func _enter_tree() -> void:
	add_to_group("persistente")
	Jogo.receitas = {}
	Eventos.inventario_mudou.connect(_olhar)
	Eventos.estacao_aberta.connect(func(estacao: StringName) -> void:  # a mesa de outra pessoa também ensina
		if Jogo.mando:
			usou(String(estacao))
		else:
			Junto.jornada.usei_a_mesa(String(estacao)))

static func todas() -> Dictionary:
	var ids := {}
	for r: Dictionary in Dados.receitas_arr:
		ids[r["id"]] = true
	return ids

# As receitas do tempo em que objetivo as travava. A que nasceu depois não diz o que ele teve na mão: ninguém fez tocha de gosma antes de existir sapo.
static func de_antes() -> Array:
	if _de_antes.is_empty():
		var antiga: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ANTIGA))
		_de_antes = antiga["sempre"].duplicate()
		for o: Dictionary in antiga["objetivos"]:
			_de_antes.append_array(o["libera"])
	return Dados.receitas_arr.filter(func(r: Dictionary) -> bool: return r["id"] in _de_antes)

func visto(id: StringName) -> bool:
	return _vistos.has(String(id))

func _olhar() -> void:
	if Jogo.inventario != null and Jogo.mando:
		olhar(Jogo.inventario)

# O que há nesta mochila, minha ou de quem visita, ensina a ilha toda. menos: o que foi emprestado, que ninguém achou nem fez.
func olhar(mochila: Inventario, menos := []) -> void:
	_ver(_na_mochila(mochila).filter(func(id: String) -> bool: return not menos.has(StringName(id)) or mochila.contar(StringName(id)) > 1))

func usou(estacao: String) -> void:
	_ver([MESAS.get(estacao, "")])

# Visitando: a ilha aprendeu estas.
func por_de_fora(ids: Array) -> void:
	var novas := ids.filter(func(id: String) -> bool: return not Jogo.receitas.has(id) and todas().has(id))
	if novas.is_empty():
		return
	for id: String in novas:
		Jogo.receitas[id] = true
	Eventos.receitas_novas.emit(novas)
	Eventos.aviso.emit(frase(novas))

func _na_mochila(mochila: Inventario) -> Array:
	return (mochila.slots + [mochila.preso]).filter(func(s: Variant) -> bool: return s != null) \
		.map(func(s: Dictionary) -> String: return String(s["id"]))

func _ver(ids: Array, avisa := true) -> void:
	var novos := ids.filter(func(id: String) -> bool: return id != "" and not _vistos.has(id))
	if novos.is_empty():
		return
	for id: String in novos:
		_vistos[id] = true
	var novas := []
	for r: Dictionary in Dados.receitas_arr:
		if not Jogo.receitas.has(r["id"]) and _da_pra_saber(r):
			Jogo.receitas[r["id"]] = true
			novas.append(r["id"])
	if not avisa:
		return
	_novas.append_array(novas)
	_achadas.append_array(novos.filter(func(id: String) -> bool: return Dados.item(StringName(id)).has("tool")))
	if not _marcado:
		_marcado = true
		_anunciar.call_deferred()  # depois do "+3 Madeira", que senão apagava o aviso
	if not novas.is_empty():
		Eventos.receitas_novas.emit(novas)

func _da_pra_saber(r: Dictionary) -> bool:
	return r["custo"].keys().all(func(id: String) -> bool: return _vistos.has(id)) and (r["estacao"] == "" or _vistos.has(MESAS[r["estacao"]]))

func _anunciar() -> void:
	_marcado = false
	var receitas := _novas
	var ferramentas := _achadas
	_novas = []
	_achadas = []
	for id: String in ferramentas:  # achou pronta: a Oficina não deixa fazer outra, então vale como feita
		Eventos.fez.emit("fabricou:" + id, 1)
	if not receitas.is_empty():
		Eventos.aviso.emit(frase(receitas))

# "Receita nova: Fogueira" ou "Receitas novas: Fogueira, Barco e mais 6".
static func frase(ids: Array) -> String:
	var nomes: Array[String] = []
	for r: Dictionary in Dados.receitas_arr:
		var nome := Dados.nome(StringName(r["saida"]))
		if ids.has(r["id"]) and not nomes.has(nome):
			nomes.append(nome)
	if nomes.size() == 1:
		return "Receita nova: " + nomes[0]
	if nomes.size() < 4:
		return "Receitas novas: " + ", ".join(nomes.slice(0, -1)) + " e " + nomes[-1]
	return "Receitas novas: %s, %s e mais %d" % [nomes[0], nomes[1], nomes.size() - 2]

func id_save() -> StringName:
	return &"descobertas"

func salvar() -> Dictionary:
	return {"vistos": _vistos.keys(), "receitas": Jogo.receitas.keys()}

func carregar(d: Dictionary) -> void:
	_novas = []
	_achadas = []
	_vistos.clear()
	Jogo.receitas = {}
	for id: String in d.get("receitas", []):
		Jogo.receitas[id] = true
	if d.has("vistos"):
		_ver(d["vistos"], false)
	else:
		_lembrar()
	_ver(_na_mochila(Jogo.inventario), false)

# Partida de quando objetivo travava receita: tudo o que a pessoa já via continua à vista, e o que ela já teve conta como visto.
func _lembrar() -> void:
	var antiga: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ANTIGA))
	for o: Dictionary in antiga["objetivos"]:
		if o["condicoes"].all(Jogo.progressao.feito):
			for id: String in o["libera"]:
				Jogo.receitas[id] = true
	for id: String in antiga["sempre"]:
		Jogo.receitas[id] = true
	var teve := {}
	for c: String in Jogo.progressao.feitos():
		if c.get_slice(":", 0) in ["fabricou", "extraiu", "construiu"]:
			teve[c.get_slice(":", 1)] = true
	for r: Dictionary in de_antes():
		if teve.has(r["saida"]) and Jogo.progressao.feito("fabricou:" + r["saida"]):
			teve.merge(r["custo"])
	for e: Estrutura in Jogo.construcao.todas():
		teve[e.tipo] = true
		var dentro: RefCounted = Jogo.fabrica.peca(e)
		if dentro != null:
			for id: StringName in dentro.conteudo():
				teve[String(id)] = true
	_ver(teve.keys(), false)
