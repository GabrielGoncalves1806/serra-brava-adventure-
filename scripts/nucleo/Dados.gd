extends Node

var itens: Dictionary = {}
var receitas_arr: Array = []
var objetivos_arr: Array = []
var constantes_arr: Dictionary = {}

func _ready() -> void:
	var f := FileAccess.open("res://data/itens.json", FileAccess.READ)
	itens = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/receitas.json", FileAccess.READ)
	receitas_arr = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/objetivos.json", FileAccess.READ)
	objetivos_arr = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/constantes.json", FileAccess.READ)
	constantes_arr = JSON.parse_string(f.get_as_text())
	f.close()

func item(id: StringName) -> Dictionary:
	return itens.get(id, {})

func receitas() -> Array:
	return receitas_arr.duplicate()

func objetivos() -> Array:
	return objetivos_arr.duplicate()

func const_(chave: String) -> Variant:
	return constantes_arr.get(chave, null)
