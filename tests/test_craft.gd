extends RefCounted

func _receita(id: String) -> Dictionary:
	for r: Dictionary in Dados.receitas():
		if r["id"] == id:
			return r
	return {}

func _com(itens: Dictionary) -> Inventario:
	var inv := Inventario.new()
	for id: String in itens:
		inv.adicionar(StringName(id), itens[id])
	return inv

func test_fabrica_e_gasta() -> bool:
	var inv := _com({"graveto": 4, "cipo": 2, "pedra": 2})
	return Craft.fabricar(_receita("machado1"), inv) and inv.contar(&"machado1") == 1 \
		and inv.contar(&"graveto") == 1 and inv.contar(&"cipo") == 0

func test_falta_de_ingrediente() -> bool:
	var inv := _com({"graveto": 1})
	return Craft.motivo(_receita("machado1"), inv, []) == "Falta 2 graveto" \
		and not Craft.fabricar(_receita("machado1"), inv) and inv.contar(&"graveto") == 1

func test_estacao_longe_e_perto() -> bool:
	var inv := _com({"carne": 1})
	var r := _receita("assada")
	return not Craft.fabricar(r, inv) and inv.contar(&"carne") == 1 \
		and Craft.fabricar(r, inv, [&"fire"]) and inv.contar(&"assada") == 1

func test_mochila_cheia_nao_consome_nada() -> bool:
	var inv := Inventario.new()
	for i in Inventario.TAMANHO - 1:
		inv.slots[i] = {"id": &"terra", "n": 99}
	inv.slots[23] = {"id": &"madeira", "n": 99}
	return not Craft.fabricar(_receita("graveto"), inv) and inv.contar(&"madeira") == 99

func test_ferramenta_repetida_e_melhoria() -> bool:
	var inv := _com({"machado1": 1, "graveto": 3, "madeira": 4, "pedra": 8, "cipo": 4})
	var certo := Craft.motivo(_receita("machado1"), inv, []) == "Você já tem"
	certo = certo and Craft.fabricar(_receita("machado2"), inv)
	return certo and inv.contar(&"machado2") == 1 and inv.contar(&"machado1") == 0

func test_visiveis_sao_as_conhecidas_da_estacao() -> bool:
	return Craft.visiveis({}, &"").is_empty() and Craft.visiveis({"machado2": true, "assada": true}, &"") == ["machado2", "assada"] \
		and Craft.visiveis(Descobertas.todas(), &"fire") == ["assada", "remedio", "peixe_assado", "espeto_cogumelo", "ensopado", "moqueca", "torta_fruta", "figo_em_calda"]
