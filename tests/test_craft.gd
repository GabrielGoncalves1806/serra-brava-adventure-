extends RefCounted

func _receita(id: String) -> Dictionary:
	var f := FileAccess.open("res://data/receitas.json", FileAccess.READ)
	if f == null:
		return {}
	var arr: Array = JSON.parse_string(f.get_as_text())
	f.close()
	for r: Dictionary in arr:
		if r["id"] == id:
			return r
	return {}

func test_falta_de_ingrediente() -> bool:
	var inv := Inventario.new()
	var r := _receita("machado1")
	if Craft.motivo(r, inv, []) == "":
		return false
	if Craft.fabricar(r, inv):
		return false
	return inv.contar("graveto") == 0

func test_estacao_longe() -> bool:
	var inv := Inventario.new()
	inv.adicionar("carne", 1)
	var r := _receita("assada")
	if Craft.motivo(r, inv, []) == "":
		return false
	if Craft.motivo(r, inv, [StringName("fire")]) != "":
		return false
	return true

func test_mochila_cheia_nao_consome() -> bool:
	var inv := Inventario.new()
	inv.adicionar("graveto", 3)
	inv.adicionar("cipo", 2)
	inv.adicionar("pedra", 2)
	var sobrou := inv.adicionar("x", 17)
	if sobrou != 0:
		return false
	var r := _receita("machado1")
	if Craft.fabricar(r, inv):
		return false
	if inv.contar("graveto") != 3:
		return false
	return true

func test_ferramenta_ja_possuida() -> bool:
	var inv := Inventario.new()
	inv.adicionar("machado1", 1)
	inv.adicionar("madeira", 4)
	inv.adicionar("pedra", 6)
	inv.adicionar("cipo", 2)
	var r := _receita("machado2")
	if Craft.motivo(r, inv, []) != "":
		return false
	if not Craft.fabricar(r, inv):
		return false
	if inv.contar("machado2") != 1:
		return false
	return true

func test_visiveis_objetivo() -> bool:
	var vis := Craft.visiveis(["obj_02"], StringName(""))
	for v in vis:
		if v == "machado2":
			return true
	return false
