extends RefCounted
class_name Craft

const ESTACOES := {"fire": "uma fogueira", "workshop": "uma oficina", "mason": "uma mesa de pedreiro"}

# Receitas liberadas. estacao "" = todas; com estação, só as dela.
static func visiveis(concluidos: Array, estacao: StringName) -> Array:
	var ids := []
	for r: Dictionary in Dados.receitas():
		var falta_objetivo: bool = r["requer_objetivo"] != "" and not concluidos.has(r["requer_objetivo"])
		if not falta_objetivo and (estacao == &"" or r["estacao"] == String(estacao)):
			ids.append(r["id"])
	return ids

# A ferramenta que a pessoa já tem, ou uma melhor do mesmo tipo, sai da lista. Na ponta do mouse ainda é dela.
static func superada(receita: Dictionary, inv: Inventario) -> bool:
	var saida := Dados.item(StringName(receita["saida"]))
	if not saida.has("tool"):
		return false
	return (inv.slots + [inv.preso]).any(func(s: Variant) -> bool:
		if s == null:
			return false
		var item := Dados.item(s["id"])
		return item.get("tool", "") == saida["tool"] and int(item["tier"]) >= int(saida["tier"]))

# "" = pode fabricar.
static func motivo(receita: Dictionary, inv: Inventario, estacoes_perto: Array) -> String:
	var saida := StringName(receita["saida"])
	if Dados.item(saida).has("tool") and inv.contar(saida) > 0:
		return "Você já tem"
	var estacao: String = receita["estacao"]
	if estacao == "furn":
		return "Se faz na fornalha"
	if estacao != "" and not estacoes_perto.has(StringName(estacao)):
		return "Precisa de %s perto" % ESTACOES[estacao]
	if receita["exige"] != null and inv.contar(StringName(receita["exige"])) < 1:
		return "Precisa ter " + Dados.nome(StringName(receita["exige"])).to_lower()
	for id: String in receita["custo"]:
		var falta: int = int(receita["custo"][id]) - inv.contar(StringName(id))
		if falta > 0:
			return "Falta %d %s" % [falta, Dados.nome(StringName(id)).to_lower()]
	return ""

# Só mexe na mochila se der tudo certo. A ferramenta antiga é consumida na melhoria.
static func fabricar(receita: Dictionary, inv: Inventario, estacoes_perto: Array = []) -> bool:
	if motivo(receita, inv, estacoes_perto) != "":
		return false
	var antes := inv.salvar()
	for id: String in receita["custo"]:
		inv.remover(StringName(id), int(receita["custo"][id]))
	if receita["exige"] != null:
		inv.remover(StringName(receita["exige"]), 1)
	if inv.adicionar(StringName(receita["saida"]), int(receita["qtd"])) > 0:
		inv.carregar(antes)
		return false
	Eventos.item_fabricado.emit(StringName(receita["saida"]))
	return true
