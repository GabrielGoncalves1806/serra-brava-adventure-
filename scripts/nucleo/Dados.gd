extends Node

var itens: Dictionary = {}
var etiquetas: Array = []  # todas as que valem, na ordem em que o baú se organiza
var receitas_arr: Array = []
var objetivos_arr: Array = []
var constantes_arr: Dictionary = {}
var diario_arr: Array = []
var masmorras_arr: Dictionary = {}
var salas_arr: Array = []
var plantas_arr: Dictionary = {}
var saque_arr: Dictionary = {}

func _ready() -> void:
	var f := FileAccess.open("res://data/itens.json", FileAccess.READ)
	itens = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/etiquetas.json", FileAccess.READ)
	etiquetas = JSON.parse_string(f.get_as_text())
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

	f = FileAccess.open("res://data/diario.json", FileAccess.READ)
	diario_arr = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/masmorras.json", FileAccess.READ)
	masmorras_arr = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/salas.json", FileAccess.READ)
	salas_arr = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/plantas.json", FileAccess.READ)
	plantas_arr = JSON.parse_string(f.get_as_text())
	f.close()

	f = FileAccess.open("res://data/saque.json", FileAccess.READ)
	saque_arr = JSON.parse_string(f.get_as_text())
	f.close()

func item(id: StringName) -> Dictionary:
	return itens.get(id, {})

func nome(id: StringName) -> String:
	return item(id).get("n", String(id))

# As etiquetas dele, do geral pro específico: "minerio/ferro" no arquivo vale também "minerio".
func tags(id: StringName) -> Array[String]:
	var todas: Array[String] = []
	for t: String in item(id).get("tags", []):
		var geral := t.get_slice("/", 0)
		for uma: String in [geral, t]:
			if not todas.has(uma):
				todas.append(uma)
	return todas

func tem_tag(id: StringName, tag: String) -> bool:
	return tag in tags(id)

# Na ordem do arquivo.
func com_tag(tag: String) -> Array[StringName]:
	var achados: Array[StringName] = []
	for id: String in itens:
		if tem_tag(id, tag):
			achados.append(StringName(id))
	return achados

# O lugar dele numa arrumação por tipo: a primeira etiqueta, e dentro dela a ordem do arquivo.
func ordem(id: StringName) -> int:
	var minhas: Array = item(id).get("tags", [])
	var qual := etiquetas.find(minhas[0]) if not minhas.is_empty() else -1
	return (qual if qual >= 0 else etiquetas.size()) * 1000 + itens.keys().find(String(id))

func icone(id: StringName) -> Texture2D:
	var caminho := "res://assets/icones/%s.png" % id
	return load(caminho) if ResourceLoader.exists(caminho) else null

func receitas() -> Array:
	return receitas_arr.duplicate()

func objetivos() -> Array:
	return objetivos_arr.duplicate()

# As páginas, na ordem: {titulo, onde, texto}
func diario() -> Array:
	return diario_arr.duplicate()

func const_(chave: String) -> Variant:
	return constantes_arr.get(chave, null)

# A receita de uma dungeon.
func masmorra(id: String) -> Dictionary:
	return masmorras_arr[id]

func masmorras() -> Array:
	return masmorras_arr.keys()

# As tabelas de sorteio dos baús de uma dungeon: raridade -> [[item, de, até, peso]].
func saque(id: String) -> Dictionary:
	return saque_arr[id]

# Os recheios de sala: {nome, tipo, desenho: linhas de letras}. O que cada letra é está na Alvenaria.
func salas() -> Array:
	return salas_arr

# Uma planta de dungeon escrita à mão: {escada, salas, portas}. Quem lê é a PlantaDesenhada.
func planta(nome_dela: String) -> Dictionary:
	return plantas_arr[nome_dela]
