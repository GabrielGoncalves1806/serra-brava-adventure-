extends RefCounted
class_name Craft

const ESTACOES := {"fire": "uma fogueira", "workshop": "uma oficina", "mason": "uma mesa de pedreiro"}

# Das receitas que a pessoa conhece (Jogo.receitas), as desta estação. "" = todas.
static func visiveis(conhecidas: Dictionary, estacao: StringName) -> Array:
	var ids := []
	for r: Dictionary in Dados.receitas():
		if conhecidas.has(r["id"]) and (estacao == &"" or r["estacao"] == String(estacao)):
			ids.append(r["id"])
	return ids

# A ferramenta que a pessoa já tem, ou uma melhor do mesmo tipo, sai da lista. Na ponta do mouse ainda é dela. Armadura não: cada uma tem a sua cara, e só sai a que ela tem. Arma achada (com raridade) também não esconde nada. Acessório, como a armadura: um basta.
static func superada(receita: Dictionary, inv: Inventario) -> bool:
	var saida := Dados.item(StringName(receita["saida"]))
	if not saida.has("tool") and not saida.has("acessorio"):
		return false
	return (inv.slots + [inv.preso]).any(func(s: Variant) -> bool:
		if s == null:
			return false
		if saida.has("acessorio") or saida["tool"] == "armor":
			return s["id"] == StringName(receita["saida"])
		var item := Dados.item(s["id"])
		return item.get("tool", "") == saida["tool"] and not item.has("raridade") and int(item["tier"]) >= int(saida["tier"]))

# Quantos há na mochila e nos baús. `nos_baus` já vem somado (Despensa.contar): uma vez pra tela toda, e não uma por cartão.
static func tem(id: StringName, inv: Inventario, nos_baus: Dictionary = {}) -> int:
	return inv.contar(id) + int(nos_baus.get(id, 0))

# "" = pode fabricar.
static func motivo(receita: Dictionary, inv: Inventario, estacoes_perto: Array, nos_baus: Dictionary = {}) -> String:
	var saida := StringName(receita["saida"])
	if Inventario.pilha(saida) == 1 and (inv.contar(saida) > 0 or inv.usa(saida)):
		return "Você já tem"
	var estacao: String = receita["estacao"]
	if estacao == "furn":
		return "Se faz na fornalha"
	if estacao != "" and not estacoes_perto.has(StringName(estacao)):
		return "Precisa de %s perto" % ESTACOES[estacao]
	if receita["exige"] != null and tem(StringName(receita["exige"]), inv, nos_baus) < 1:
		return "Precisa ter " + Dados.nome(StringName(receita["exige"])).to_lower()
	for id: String in receita["custo"]:
		var falta: int = int(receita["custo"][id]) - tem(StringName(id), inv, nos_baus)
		if falta > 0:
			return "Falta %d %s" % [falta, Dados.nome(StringName(id)).to_lower()]
	return ""

# Só mexe se der tudo certo. Gasta a mochila e depois os baús, na ordem dada. A ferramenta antiga é consumida na melhoria.
static func fabricar(receita: Dictionary, inv: Inventario, estacoes_perto: Array = [], baus: Array[Inventario] = []) -> bool:
	if motivo(receita, inv, estacoes_perto, Despensa.contar(baus)) != "":
		return false
	var onde: Array[Inventario] = [inv]
	onde.append_array(baus)
	var antes := onde.map(func(i: Inventario) -> Array: return i.slots.duplicate(true))
	for id: String in receita["custo"]:
		_gastar(onde, StringName(id), int(receita["custo"][id]))
	if receita["exige"] != null:
		_gastar(onde, StringName(receita["exige"]), 1)
	if inv.adicionar(StringName(receita["saida"]), int(receita["qtd"])) > 0:
		for k in onde.size():  # não coube: cada coisa volta pro lugar de onde saiu
			for s in onde[k].slots.size():
				onde[k].slots[s] = antes[k][s]
		Eventos.inventario_mudou.emit()
		return false
	Eventos.item_fabricado.emit(StringName(receita["saida"]))
	return true

static func _gastar(onde: Array[Inventario], id: StringName, n: int) -> void:
	for i in onde:
		var vai := mini(n, i.contar(id))
		if vai > 0 and i.remover(id, vai):
			n -= vai
