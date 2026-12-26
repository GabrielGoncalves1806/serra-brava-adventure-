extends RefCounted
class_name Caminhos
# A árvore de caminhos: que nó abre depois de qual, de que ramo é, e qual vem em seguida. Só a conta; quem sabe o que já foi feito é a Progressao.
# Os nós moram em data/objetivos.json. O tronco é o que todo mundo faz; ramo se segue se quiser, e nunca é preciso pra andar no tronco nem em outro ramo.

enum Estado { FECHADO, ABERTO, FEITO }

const TRONCO := "tronco"
# na ordem em que se sugere. guardado = ainda não tem nó, e não aparece
const RAMOS := {
	"tronco": {"nome": "Principal", "cor": Color("#ffd166"), "icone": "picareta2"},
	"luta": {"nome": "Luta", "cor": Color("#ff6f61"), "icone": "espada_cobre"},
	"exploracao": {"nome": "Exploração", "cor": Color("#59c3f0"), "icone": "barco"},
	"casa": {"nome": "Casa", "cor": Color("#f39c4a"), "icone": "parede_porta"},
	"terra": {"nome": "Terra", "cor": Color("#8ed35f"), "icone": "cenoura"},
	"automacao": {"nome": "Tecnologia", "cor": Color("#c39bff"), "icone": "engrenagem"},
	"historia": {"nome": "História", "cor": Color("#f2e6c8"), "icone": "tocha", "guardado": true},
}

static var _por_id: Dictionary = {}

static func no(id: String) -> Dictionary:
	if _por_id.is_empty():
		for n: Dictionary in Dados.objetivos_arr:
			_por_id[n["id"]] = n
	return _por_id.get(id, {})

static func do_ramo(ramo: String) -> Array:
	return Dados.objetivos_arr.filter(func(n: Dictionary) -> bool: return n["ramo"] == ramo)

# Este não acaba: cada vez que se cumpre, conta de novo.
static func repete(n: Dictionary) -> bool:
	return n.get("repete", false)

static func estado(n: Dictionary, feitos: Array) -> Estado:
	if feitos.has(n["id"]) and not repete(n):
		return Estado.FEITO
	return Estado.ABERTO if n["pede"].all(feitos.has) else Estado.FECHADO

# Quem começa só vê o tronco. O ramo aparece, inteiro, quando abre o primeiro nó dele.
static func ramo_a_vista(ramo: String, feitos: Array) -> bool:
	return ramo == TRONCO or do_ramo(ramo).any(func(n: Dictionary) -> bool: return estado(n, feitos) != Estado.FECHADO)

# As abas da Jornada, na ordem: um ramo cada uma.
static func abas() -> Array:
	return RAMOS.keys().filter(func(r: String) -> bool: return not RAMOS[r].get("guardado", false))

# O nó do tronco que abre a aba; {} na principal.
static func abre_com(ramo: String) -> Dictionary:
	for n: Dictionary in do_ramo(ramo):
		for id: String in n["pede"]:
			if ramo != TRONCO and no(id)["ramo"] == TRONCO:
				return no(id)
	return {}

# Quantos do ramo já foram, e de quantos. O que não acaba não conta.
static func quantos(ramo: String, feitos: Array) -> Vector2i:
	var contam := do_ramo(ramo).filter(func(n: Dictionary) -> bool: return not repete(n))
	return Vector2i(contam.filter(func(n: Dictionary) -> bool: return feitos.has(n["id"])).size(), contam.size())

# Os que abrem depois deste.
static func depois(id: String) -> Array:
	return Dados.objetivos_arr.filter(func(n: Dictionary) -> bool: return n["pede"].has(id))

# De onde sai linha até ele no desenho: os de antes que são do mesmo ramo, ou o nó do tronco em que o ramo nasce. O resto do que ele pede se diz na ficha.
static func linhas(n: Dictionary) -> Array:
	var de: Array = n["pede"].map(no)
	var do_mesmo := de.filter(func(o: Dictionary) -> bool: return o["ramo"] == n["ramo"])
	return do_mesmo if not do_mesmo.is_empty() else de

# O que falta fazer pra este abrir.
static func falta(n: Dictionary, feitos: Array) -> Array:
	return n["pede"].filter(func(id: String) -> bool: return not feitos.has(id)).map(no)

# O próximo de quem está neste ramo: outro dele, senão o tronco, senão qualquer ramo. Os que não acabam ficam pro fim, então sempre tem um.
static func proximo(ramo: String, feitos: Array) -> Dictionary:
	var ordem: Array = [ramo] + RAMOS.keys()
	for sem_fim: bool in [false, true]:
		for r: String in ordem:
			for n: Dictionary in do_ramo(r):
				if repete(n) == sem_fim and estado(n, feitos) == Estado.ABERTO:
					return n
	return {}

# Quem chegou até aqui passou pelo tronco que vem antes. Só pelo tronco: o que é de ramo pode ser mais novo que a partida.
static func com_o_tronco(feitos: Array) -> Array:
	var todos := feitos.duplicate()
	var fila := feitos.duplicate()
	while not fila.is_empty():
		for id: String in no(fila.pop_back()).get("pede", []):
			if no(id)["ramo"] == TRONCO and not todos.has(id):
				todos.append(id)
				fila.append(id)
	return todos
