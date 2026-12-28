extends RefCounted
# Abre um segundo jogo, sem janela, neste mesmo Mac, e conversa com ele. É a base da prova de tudo que passa pela rede.
# O que ele faz é um roteiro de tests/segundo_jogo.gd; o que ele viu volta num arquivo. O relógio é o de verdade: a conexão conta segundos, não quadros.

const CENA := "res://tests/segundo_jogo.tscn"
const VIVE_S := 150  # s: daí em diante ele morre sozinho, mesmo que ninguém o feche

var porta := randi_range(25000, 60000)
var pid := -1
var passo_ms := 2  # entre um quadro e outro daqui; 16 = no passo do relógio de verdade, que é o do outro jogo
var _saida := "user://segundo_jogo_%d_%d.json" % [OS.get_process_id(), randi()]

# com: o que o roteiro precisa saber, tudo texto ou número
func abrir(roteiro: String, com := {}) -> void:
	var ordens := {"roteiro": roteiro, "porta": porta, "saida": ProjectSettings.globalize_path(_saida)}.merged(com)
	# sem arquivo de log e com fim marcado: um erro a cada quadro, num jogo esquecido, enche o disco
	var args := ["-e", "alarm shift; exec @ARGV", str(VIVE_S), OS.get_executable_path(), "--headless", "--log-file", "/dev/null", "--max-fps", "60",
		"--path", ProjectSettings.globalize_path("res://"), CENA, "--"]
	for chave: String in ordens:
		args.append("--%s=%s" % [chave, ordens[chave]])
	pid = OS.create_process("perl", args)  # o exec troca o perl pelo jogo: o pid é o dele

# Hospeda aqui numa porta livre.
func hospedar() -> bool:
	for vez in 20:
		if Junto.hospedar(porta) == OK:
			return true
		porta = randi_range(25000, 60000)
	return false

# Espera até `serve` dizer que sim, ou passar o tempo. Devolve se deu. O tempo é só o de desistir: com o Mac cheio, abrir o outro jogo ou um quadro só pode demorar segundos.
func ate(serve: Callable, segundos := 45.0) -> bool:
	var limite := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < limite:
		if serve.call():
			return true
		OS.delay_msec(passo_ms)
		await Engine.get_main_loop().process_frame
	return serve.call()

func passar(segundos: float) -> void:
	await ate(func() -> bool: return false, segundos)

func rodando() -> bool:
	return pid > 0 and OS.is_process_running(pid)

# O que ele escreveu ao acabar; {} = não acabou, ou quebrou no meio.
func contou(segundos := 60.0) -> Dictionary:
	await ate(func() -> bool: return FileAccess.file_exists(_saida), segundos)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(_saida)) if FileAccess.file_exists(_saida) else null
	return d if d is Dictionary else {}

# Quem está só de visita pode ir embora, pela porta.
func dispensar() -> void:
	FileAccess.open(_saida + ".sai", FileAccess.WRITE).close()

# Ele fez a parte dele e espera (segundo_jogo._pronto).
func pronto() -> bool:
	return FileAccess.file_exists(_saida + ".pronto")

# Some sem avisar, como quem ficou sem bateria.
func matar() -> void:
	if rodando():
		OS.kill(pid)
		pid = -1

# Como o celular com a tela apagada: o processo para, e depois volta de onde estava.
func congelar(sim: bool) -> void:
	OS.execute("kill", ["-STOP" if sim else "-CONT", str(pid)])

func fechar() -> void:
	if rodando():
		congelar(false)
		matar()
	Junto.sair()
	for arquivo: String in [_saida, _saida + ".sai", _saida + ".pronto"]:
		if FileAccess.file_exists(arquivo):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
