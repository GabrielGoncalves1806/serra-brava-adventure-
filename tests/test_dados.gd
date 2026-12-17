extends RefCounted

func _carregar_json(caminho: String) -> Variant:
	var f := FileAccess.open(caminho, FileAccess.READ)
	var texto := f.get_as_text()
	f.close()
	return JSON.parse_string(texto)

func test_ids_nao_repetem() -> bool:
	var receitas: Array = _carregar_json("res://data/receitas.json") as Array
	var visto: Dictionary = {}
	for i in receitas.size():
		var r: Dictionary = receitas[i] as Dictionary
		var id_rec: String = r["id"] as String
		if visto.has(id_rec):
			return false
		visto[id_rec] = true
	return true

func test_custo_existe_em_itens() -> bool:
	var itens: Dictionary = _carregar_json("res://data/itens.json") as Dictionary
	var receitas: Array = _carregar_json("res://data/receitas.json") as Array
	for i in receitas.size():
		var r: Dictionary = receitas[i] as Dictionary
		var custo: Dictionary = r["custo"] as Dictionary
		var chaves: Array = custo.keys()
		for j in chaves.size():
			var id_custo: Variant = chaves[j]
			if not itens.has(id_custo):
				print("Custo ausente em itens: ", str(id_custo), " (receita: ", r["id"], ")")
				return false
	return true

func test_saida_existe_em_itens() -> bool:
	var itens: Dictionary = _carregar_json("res://data/itens.json") as Dictionary
	var receitas: Array = _carregar_json("res://data/receitas.json") as Array
	for i in receitas.size():
		var r: Dictionary = receitas[i] as Dictionary
		var saida: String = r["saida"] as String
		if not itens.has(saida):
			print("Saída ausente em itens: ", saida, " (receita: ", r["id"], ")")
			return false
	return true
