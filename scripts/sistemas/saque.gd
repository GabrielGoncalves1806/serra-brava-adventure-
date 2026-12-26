extends RefCounted
class_name Saque
# O que sai de cada baú de dungeon. As tabelas estão em data/saque.json: por dungeon, uma lista de [item, de, até, peso] em cada raridade; coisa nova é uma linha lá.
# Em data/masmorras.json, cada baú diz quanto tira de cada uma: certo ({item: n}, sempre), comum e raro (vezes; o que passa do inteiro é chance), unico (chance).
# A sorte sai da ilha, da dungeon e da sala: fechar sem salvar e abrir de novo não muda nada.

const RARIDADES := ["comum", "raro", "unico"]
const COR := {"comum": Color("#f6ead2"), "raro": Color("#6fc3ff"), "unico": Color("#ffb13b")}
const NOME := {"raro": "Item raro", "unico": "Arma única"}

# {tem: {id: n}, raridade: a mais alta que saiu}
static func do_bau(d: Masmorra, sala: int, semente: int) -> Dictionary:
	var baus: Array = d.dados()["bau"]
	var regra: Dictionary = d.dados()["bau_do_chefe"] if sala == Planta.CHEFE else baus[d.planta.salas[sala].bau % baus.size()]
	if not regra.has("comum"):  # lista fixa
		return {"tem": regra, "raridade": "comum"}
	var ja := []
	if sala == Planta.CHEFE:  # arma única que já saiu no caminho não se repete no dele
		for k in d.planta.salas.size():
			if d.planta.salas[k].bau >= 0:
				ja.append_array(do_bau(d, k, semente)["tem"].keys())
	return sortear(regra, d.planta.id, hash("%s %d baú %d" % [d.planta.id, semente, sala]), ja)

static func sortear(regra: Dictionary, qual: String, semente: int, ja := []) -> Dictionary:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	var tem := {}
	for id: String in regra.get("certo", {}):
		tem[id] = int(regra["certo"][id])
	var maior := 0
	for r in RARIDADES.size():
		var vezes: float = regra.get(RARIDADES[r], 0.0)
		var quantas := floori(vezes) + (1 if sorte.randf() < fposmod(vezes, 1.0) else 0)
		var tabela: Array = Dados.saque(qual)[RARIDADES[r]].filter(func(l: Array) -> bool: return r < 2 or not l[0] in ja)
		if tabela.is_empty():
			tabela = Dados.saque(qual)[RARIDADES[r]]
		for vez in quantas:
			var linha := _uma(tabela, sorte)
			tem[linha[0]] = tem.get(linha[0], 0) + sorte.randi_range(int(linha[1]), int(linha[2]))
			tabela = tabela.filter(func(l: Array) -> bool: return l != linha) if tabela.size() > 1 else tabela
			maior = r
	return {"tem": tem, "raridade": RARIDADES[maior]}

static func _uma(tabela: Array, sorte: RandomNumberGenerator) -> Array:
	var soma := 0.0
	for l: Array in tabela:
		soma += float(l[3])
	var dado := sorte.randf() * soma
	for l: Array in tabela:
		dado -= float(l[3])
		if dado <= 0:
			return l
	return tabela[-1]

# A cor do nome de um item: a da raridade dele, em data/itens.json, ou `sem` pra quem não tem.
static func cor(id: StringName, sem: Color) -> Color:
	return COR.get(Dados.item(id).get("raridade", ""), sem)
