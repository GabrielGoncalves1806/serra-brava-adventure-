extends Node
# Carrega todo .gd do projeto, inclusive os que ninguém usa. Sai com 1 se algum não compila.

const PASTAS: Array[String] = ["res://scripts", "res://tests", "res://tools"]

var falhas := 0
var total := 0

func _ready() -> void:
	for pasta in PASTAS:
		_varrer(pasta)
	print("Scripts: ", total, " Quebrados: ", falhas)
	get_tree().quit(1 if falhas > 0 or total == 0 else 0)

func _varrer(pasta: String) -> void:
	for sub in DirAccess.get_directories_at(pasta):
		_varrer(pasta + "/" + sub)
	for arquivo in DirAccess.get_files_at(pasta):
		if not arquivo.ends_with(".gd"):
			continue
		total += 1
		var script := load(pasta + "/" + arquivo) as GDScript
		if script == null or not script.can_instantiate():
			falhas += 1
			print("NAO COMPILA: ", pasta, "/", arquivo)
