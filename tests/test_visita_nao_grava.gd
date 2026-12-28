extends RefCounted
# Visitando a ilha de um amigo, nada no disco muda: nem a partida de quem visita, nem uma nova. Sozinho, tudo como sempre.

var PASTA := "user://partidas_visita_%d" % OS.get_process_id()
var MINHA := PASTA + "/ilha_1.json"

func _limpar() -> void:
	for a in DirAccess.get_files_at(PASTA) if DirAccess.dir_exists_absolute(PASTA) else PackedStringArray():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA + "/" + a))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA))
	Salvar.acabar_visita()
	Salvar.pasta = "user://partidas_teste_%d" % OS.get_process_id()
	Salvar.caminho = Salvar.antigo
	Salvar.nome = ""
	Salvar.do_jogo = ""
	Salvar.automatico = false
	Salvar._bloqueado = false
	Jogo.em_rede = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

# arquivo -> o que tem dentro, de tudo que há na pasta das partidas e do save de antes delas
func _disco() -> Dictionary:
	var tudo := {}
	for a in DirAccess.get_files_at(PASTA):
		tudo[a] = FileAccess.get_file_as_bytes(PASTA + "/" + a).hex_encode()
	tudo["antigo"] = FileAccess.file_exists(Salvar.antigo)
	return tudo

func _aperta(p: Principal, acao: String) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = true
	p._unhandled_input(e)

# Uma partida minha no disco, e o retrato de outra ilha, como chega pela rede.
func _preparar() -> Dictionary:
	_limpar()
	DirAccess.make_dir_recursive_absolute(PASTA)
	Salvar.pasta = PASTA
	Salvar.comecar("Ilha do amigo", 4321)
	var p := _abrir()
	Jogo.mundo.definir_bloco(Vector3i(134, Jogo.mundo.altura(134, 134) - 1, 134), Mundo.Bloco.AR)
	Jogo.tempo = 700.0
	var dele: Dictionary = JSON.parse_string(JSON.stringify(Salvar.retrato()))
	p.free()
	Salvar.comecar("Minha", 777)
	p = _abrir()
	Salvar.salvar()
	p.free()
	return dele

func test_o_retrato_e_o_mesmo_que_vai_pro_arquivo() -> bool:
	_limpar()
	DirAccess.make_dir_recursive_absolute(PASTA)
	Salvar.pasta = PASTA
	Salvar.comecar("Minha", 777)
	var p := _abrir()
	var certo := Salvar.salvar() == OK and FileAccess.get_file_as_string(MINHA) == JSON.stringify(Salvar.retrato())
	p.free()
	_limpar()
	return certo

func test_visitando_nada_muda_no_disco() -> bool:
	var dele := _preparar()
	var antes := _disco()
	var certo := [antes.size() == 2, Jogo.mando]
	Salvar.do_jogo = "outra versao"  # a que copiaria a partida ao abrir
	Salvar.receber(dele)
	certo.append(not Jogo.mando and Jogo.semente == 4321 and Salvar.semente_salva() == 4321)
	var p := _abrir()
	certo.append(Jogo.tempo >= 700.0 and Jogo.mundo.diferencas.size() == 1)
	Salvar.automatico = true
	Salvar.salvar()
	Salvar._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	Salvar._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	Salvar._process(Salvar.AUTOSAVE_S + 1.0)
	Salvar.carregar()
	_aperta(p, "ui_save")
	_aperta(p, "ui_load")
	Salvar.apagar(MINHA)
	Salvar._guardar_copia("quebrado")
	Salvar._copiar_como_estava(".antes")
	certo.append(_disco() == antes)
	# caiu a conexão com a ilha do amigo ainda aberta: a trava continua até ela sair da cena
	Salvar.acabar_visita()
	Salvar.automatico = true
	Salvar.salvar()
	Salvar._process(Salvar.AUTOSAVE_S + 1.0)
	certo.append(not Jogo.mando and _disco() == antes)
	p.free()
	certo.append(_disco() == antes)
	certo.append(Jogo.mando and Salvar.caminho == MINHA and Salvar.nome == "Minha")
	if certo.has(false):
		print("visita: ", certo, " tempo ", Jogo.tempo)
	_limpar()
	return not certo.has(false)

func test_depois_da_visita_a_minha_partida_abre_e_grava_como_antes() -> bool:
	var dele := _preparar()
	var antes := _disco()
	Salvar.receber(dele)
	_abrir().free()
	var certo := [Salvar.abrir(MINHA) and Jogo.semente == 777]
	var p := _abrir()
	certo.append(Jogo.mundo.diferencas.is_empty() and Jogo.tempo < 600.0)
	certo.append(Salvar.salvar() == OK and _disco().size() == antes.size())
	var gravada: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MINHA))
	certo.append(int(gravada["semente"]) == 777 and gravada["nome"] == "Minha")
	p.free()
	if certo.has(false):
		print("depois da visita: ", certo)
	_limpar()
	return not certo.has(false)

func test_com_gente_na_ilha_ninguem_recarrega() -> bool:
	_limpar()
	DirAccess.make_dir_recursive_absolute(PASTA)
	Salvar.pasta = PASTA
	Salvar.comecar("Minha", 777)
	var p := _abrir()
	Salvar.salvar()
	var c := Vector3i(134, Jogo.mundo.altura(134, 134) - 1, 134)
	Jogo.mundo.definir_bloco(c, Mundo.Bloco.AR)
	Jogo.em_rede = true
	_aperta(p, "ui_load")
	var junto := Jogo.mundo.bloco(c) == Mundo.Bloco.AR
	Jogo.em_rede = false
	_aperta(p, "ui_load")
	var sozinho := Jogo.mundo.bloco(c) != Mundo.Bloco.AR
	p.free()
	_limpar()
	return junto and sozinho
