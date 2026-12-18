extends RefCounted
class_name Craft

static func visiveis(concluidos: Array, estacao: StringName) -> Array:
	var resultado := []
	for r: Dictionary in _carregar_receitas():
		if not _objetivo_ok(r, concluidos):
			continue
		if not _estacao_ok(r, estacao):
			continue
		resultado.append(r["id"])
	return resultado

static func motivo(receita: Dictionary, inv: Inventario, estacoes_perto: Array) -> String:
	for k in receita["custo"].keys():
		var n: int = receita["custo"][k]
		if inv.contar(StringName(k)) < n:
			return "Faltam " + str(k) + " (precisa de " + str(n) + ")"
	var exige: Variant = receita.get("exige", null)
	if exige != null and inv.contar(StringName(str(exige))) < 1:
		return "Ferramenta " + str(exige) + " ausente"
	var estacao_req: String = str(receita["estacao"])
	if estacao_req != "" and not estacoes_perto.has(StringName(estacao_req)):
		return "Estação longe"
	return ""

static func fabricar(receita: Dictionary, inv: Inventario) -> bool:
	if motivo(receita, inv, []) != "":
		return false
	var saida: String = str(receita["saida"])
	var qtd: int = int(receita["qtd"])
	if not inv.cabe(StringName(saida), qtd):
		return false
	for k in receita["custo"].keys():
		var n: int = receita["custo"][k]
		if not inv.remover(StringName(k), n):
			return false
	inv.adicionar(StringName(saida), qtd)
	return true

static func _carregar_receitas() -> Array:
	var f := FileAccess.open("res://data/receitas.json", FileAccess.READ)
	if f == null:
		return []
	var texto := f.get_as_text()
	f.close()
	var arr: Array = JSON.parse_string(texto)
	return arr

static func _objetivo_ok(r: Dictionary, concluidos: Array) -> bool:
	var req: Variant = r.get("requer_objetivo", "")
	if req == "" or req == null:
		return true
	return concluidos.has(req)

static func _estacao_ok(r: Dictionary, estacao: StringName) -> bool:
	var est: String = str(r["estacao"])
	if est == "":
		return true
	return StringName(est) == estacao
