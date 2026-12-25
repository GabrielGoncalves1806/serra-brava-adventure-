extends RefCounted
# Várias partidas, cada uma no seu arquivo. Nenhuma pode estragar a outra.

func _limpar() -> void:
	for p: Dictionary in Salvar.partidas():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p["caminho"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.pasta))
	Salvar.caminho = Salvar.antigo
	Salvar.nome = ""
	Salvar._bloqueado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _nova(nome: String, semente: int, tempo: float) -> String:
	Salvar.comecar(nome, semente)
	Jogo.tempo = tempo
	Salvar.salvar()
	return Salvar.caminho

func _escrever(onde: String, texto: String) -> void:
	var f := FileAccess.open(onde, FileAccess.WRITE)
	f.store_string(texto)
	f.close()

func test_cada_partida_guarda_o_seu() -> bool:
	_limpar()
	var a := _nova("Primeira", 111, 50.0)
	var b := _nova("Segunda", 222, 700.0)
	var certo := a != b and Salvar.partidas().size() == 2
	certo = certo and Salvar.abrir(a) and Jogo.semente == 111 and Salvar.nome == "Primeira" and Salvar.carregar() and Jogo.tempo == 50.0
	Jogo.tempo = 60.0
	Salvar.salvar()
	certo = certo and Salvar.abrir(b) and Jogo.semente == 222 and Salvar.nome == "Segunda" and Salvar.carregar() and Jogo.tempo == 700.0
	certo = certo and Salvar.abrir(a) and Salvar.carregar() and Jogo.tempo == 60.0
	_limpar()
	return certo

func test_comecar_zera_o_tempo_e_nunca_pega_arquivo_que_ja_existe() -> bool:
	_limpar()
	var a := _nova("Ilha", 1, 500.0)
	var antes := FileAccess.get_file_as_string(a)
	Salvar.comecar("Ilha", 2)
	var certo := Salvar.caminho != a and Jogo.tempo == 0.0 and Jogo.semente == 2
	Salvar.salvar()
	certo = certo and FileAccess.get_file_as_string(a) == antes and Salvar.partidas().size() == 2
	_limpar()
	return certo

func test_o_save_de_antes_das_partidas_continua_valendo() -> bool:
	_limpar()
	_escrever(Salvar.antigo, '{"versao":2,"semente":777,"sistemas":{"jogo":{"tempo":500.0}}}')
	var lista := Salvar.partidas()
	var certo: bool = lista.size() == 1 and lista[0]["caminho"] == Salvar.antigo and lista[0]["dia"] == 3 and lista[0]["nome"] != "" and lista[0]["serve"]
	certo = certo and Salvar.abrir(Salvar.antigo) and Jogo.semente == 777 and Salvar.carregar() and Jogo.tempo == 500.0
	_limpar()
	return certo

func test_apagar_uma_nao_mexe_na_outra() -> bool:
	_limpar()
	var a := _nova("Fica", 1, 10.0)
	var b := _nova("Vai", 2, 20.0)
	var antes := FileAccess.get_file_as_string(a)
	Salvar.apagar(b)
	var certo := not FileAccess.file_exists(b) and FileAccess.get_file_as_string(a) == antes and Salvar.partidas().size() == 1
	_limpar()
	return certo

func test_quebrada_ou_de_outra_versao_aparece_mas_nao_abre_nem_muda() -> bool:
	_limpar()
	var a := _nova("Boa", 1, 10.0)
	var quebrada := Salvar.pasta + "/quebrada.json"
	var futura := Salvar.pasta + "/futura.json"
	_escrever(quebrada, '{"versao":1,"sem')
	_escrever(futura, '{"versao":99,"nome":"Futura","semente":5,"sistemas":{}}')
	var lista := Salvar.partidas()
	var servem := lista.filter(func(p: Dictionary) -> bool: return p["serve"]).map(func(p: Dictionary) -> String: return p["caminho"])
	var certo := lista.size() == 3 and servem == [a]
	certo = certo and not Salvar.abrir(quebrada) and not Salvar.abrir(futura) and Salvar.caminho == a
	certo = certo and FileAccess.get_file_as_string(quebrada) == '{"versao":1,"sem' and FileAccess.get_file_as_string(futura).begins_with('{"versao":99')
	_limpar()
	return certo
