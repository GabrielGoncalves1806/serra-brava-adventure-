extends RefCounted
# Versão nova do jogo guarda a partida como estava antes de gravar por cima.

var ARQUIVO := "user://save_copia_%d.json" % OS.get_process_id()
var COPIA := ARQUIVO.get_basename() + ".antes"

func _limpar() -> void:
	for a: String in [ARQUIVO, COPIA, ARQUIVO.get_basename() + ".tmp"]:
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Salvar.do_jogo = ""
	Salvar._bloqueado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _escrever(jogo: String) -> String:
	Salvar.caminho = ARQUIVO
	Jogo.semente = 5
	var d := {"versao": Salvar.VERSAO, "nome": "Ilha", "semente": 5, "sistemas": {}}
	if jogo != "":
		d["jogo"] = jogo
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	return FileAccess.get_file_as_string(ARQUIVO)

func test_versao_nova_copia_antes_de_gravar() -> bool:
	_limpar()
	var antes := _escrever("")  # de antes do carimbo
	Salvar.do_jogo = "bbb"
	var certo := Salvar.carregar() and FileAccess.get_file_as_string(COPIA) == antes
	certo = certo and Salvar.salvar() == OK and FileAccess.get_file_as_string(COPIA) == antes
	certo = certo and FileAccess.get_file_as_string(ARQUIVO) != antes
	_limpar()
	return certo

func test_mesma_versao_nao_mexe_na_copia() -> bool:
	_limpar()
	var antes := _escrever("aaa")
	Salvar.do_jogo = "bbb"
	var certo := Salvar.carregar() and Salvar.salvar() == OK
	certo = certo and Salvar.carregar() and FileAccess.get_file_as_string(COPIA) == antes
	_limpar()
	return certo

func test_sem_versao_nao_copia() -> bool:
	_limpar()
	_escrever("aaa")
	var certo := Salvar.carregar() and not FileAccess.file_exists(COPIA)
	_limpar()
	return certo

func test_copia_nao_vira_partida_na_lista() -> bool:
	_limpar()
	DirAccess.make_dir_recursive_absolute(Salvar.pasta)
	var copia := Salvar.pasta + "/ilha_1.antes"
	var f := FileAccess.open(copia, FileAccess.WRITE)
	f.store_string(JSON.stringify({"versao": Salvar.VERSAO, "semente": 5, "sistemas": {}}))
	f.close()
	var certo := Salvar.partidas().all(func(p: Dictionary) -> bool: return not String(p["caminho"]).ends_with(".antes"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copia))
	_limpar()
	return certo
