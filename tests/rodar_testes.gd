extends Node

var falhas := 0
var testes_rodados := 0

func _ready() -> void:
	await get_tree().process_frame  # antes disso a raiz não aceita nós novos
	var dir := DirAccess.open("res://tests/")
	if dir == null:
		falhas += 1
		print("FALHA: não abriu res://tests/")
		_finalizar()
		return

	# tools/checar.sh passa aqui os testes de tarefas que ainda não foram feitas
	var ignorar := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ignorar="):
			ignorar = arg.trim_prefix("--ignorar=").split(",", false)

	var arquivos := dir.get_files()
	for arquivo in arquivos:
		if arquivo in ignorar:
			continue
		if arquivo.begins_with("test_") and arquivo.ends_with(".gd"):
			await _rodar_arquivo(arquivo)

	_finalizar()

func _rodar_arquivo(arquivo: String) -> void:
	var caminho := "res://tests/" + arquivo
	var script := load(caminho) as GDScript
	if script == null or not script.can_instantiate():
		falhas += 1
		print("FALHA: ", arquivo, " não compila")
		return

	var instancia: Object = script.new()
	var metodos = instancia.get_method_list()
	var rodados_antes := testes_rodados
	for metodo in metodos:
		var nome := str(metodo["name"])
		if nome.begins_with("test_"):
			testes_rodados += 1
			var resultado: Variant = await instancia.call(nome)  # teste pode usar await
			if not (resultado is bool and resultado):
				falhas += 1
				print("FALHA: ", arquivo, "::", nome)
	if testes_rodados == rodados_antes:
		falhas += 1
		print("FALHA: ", arquivo, " não tem nenhum teste")

func _finalizar() -> void:
	print("Testes rodados: ", str(testes_rodados), " Falhas: ", str(falhas))
	get_tree().quit(1 if falhas > 0 else 0)
