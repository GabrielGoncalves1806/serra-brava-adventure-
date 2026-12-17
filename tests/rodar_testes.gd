extends Node

var falhas := 0
var testes_rodados := 0

func _ready() -> void:
	var dir := DirAccess.open("res://tests/")
	if dir == null:
		push_error("Não abriu res://tests/")
		_finalizar()
		return

	var arquivos := dir.get_files()
	for arquivo in arquivos:
		if arquivo.begins_with("test_") and arquivo.ends_with(".gd"):
			_rodar_arquivo(arquivo)

	_finalizar()

func _rodar_arquivo(arquivo: String) -> void:
	var caminho := "res://tests/" + arquivo
	var script := load(caminho)
	if script == null:
		push_error("Não carregou: " + caminho)
		return

	var instancia: Object = script.new()
	var metodos = instancia.get_method_list()
	for metodo in metodos:
		var nome := str(metodo["name"])
		if nome.begins_with("test_"):
			testes_rodados += 1
			var resultado: Variant = instancia.call(nome)
			if not resultado:
				falhas += 1
				print("FALHA: ", arquivo, "::", nome)

func _finalizar() -> void:
	print("Testes rodados: ", str(testes_rodados), " Falhas: ", str(falhas))
	get_tree().quit(1 if falhas > 0 else 0)
