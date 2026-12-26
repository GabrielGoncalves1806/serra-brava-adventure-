extends RefCounted
# A partida de quando o mapa era só a ilha abre no mundo maior com tudo no lugar (L55).
# tests/dados/partida_efb95d3.json foi feita na versão efb95d3: casa, fábrica com fio, horta, lago, vala com a água correndo, item no chão,
# mapa e marcador, bloco e baú na beira, nos cantos e no fundo do mapa, e caverna cavada. Quem joga está em cima da linha onde o mapa acabava.

const DE_VERDADE := "res://tests/dados/partida_efb95d3.json"
const IGUAIS := ["mundo", "jogador", "drops", "mapa", "objetos", "status", "jogo"]
var ARQUIVO := "user://mapa_pequeno_%d.json" % OS.get_process_id()

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _limpar() -> void:
	for fim: String in [".json", ".tmp", ".antes", ".mapa_pequeno", ".mapa_pequeno.tmp", ".antes.tmp", "_quebrado.json"]:
		if FileAccess.file_exists(ARQUIVO.get_basename() + fim):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO.get_basename() + fim))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Salvar.do_jogo = ""
	Salvar._bloqueado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _escrever(caminho: String, texto: String) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(texto)
	f.close()

func _abrir() -> Principal:
	Jogo.semente = 0
	Salvar.abrir(ARQUIVO)
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	return p

func _ler(caminho: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(caminho))

func test_abre_com_tudo_no_lugar_e_grava_igual() -> bool:
	_limpar()
	var texto := FileAccess.get_file_as_string(DE_VERDADE)
	_escrever(ARQUIVO, texto)
	var era: Dictionary = _ler(ARQUIVO)["sistemas"]
	var p := _abrir()
	var m := Jogo.mundo
	var errados := 0
	var lista: Array = era["mundo"]["diferencas"]
	for k in range(0, lista.size(), 2):  # a conta do lugar é a do mapa de antes, escrita aqui à mão
		var i := int(lista[k])
		errados += 0 if m.bloco(Vector3i(i % 256, i / 65536, i / 256 % 256)) == int(lista[k + 1]) else 1
	for c: Array in era["construcoes"]["lista"]:
		var e := Jogo.construcao.no_canto(Vector3i(c[1], c[2], c[3]))
		errados += 0 if e != null and e.giro == int(c[4]) and (e.tipo == c[0] or c[0] == "fornalha") else 1
	var certo := [lista.size() > 4000, errados == 0]
	certo.append(p.jogador.corpo.position.is_equal_approx(Vector3(era["jogador"]["pos"][0], era["jogador"]["pos"][1], era["jogador"]["pos"][2])))
	certo.append(Jogo.drops.lista().size() == era["drops"]["itens"].size() and Jogo.fabrica.energia.fios().size() == era["fabrica"]["fios"].size())
	certo.append(Salvar.salvar() == OK)
	var agora := _ler(ARQUIVO)
	for k: String in IGUAIS:
		certo.append(agora["sistemas"][k] == era[k])
		if not certo[-1]:
			print("   mudou: ", k)
	certo.append(era["progressao"]["feitos"].all(func(c: String) -> bool: return agora["sistemas"]["progressao"]["feitos"].has(c)))
	certo.append(era["agua"]["fila"].all(func(i: float) -> bool: return agora["sistemas"]["agua"]["fila"].has(i)))  # ao abrir, a corrente toda acorda junto
	certo.append(agora["versao"] == 2.0)  # dá pra voltar pra versão de antes
	p.free()
	# abrir e gravar de novo não muda mais nada
	p = _abrir()
	certo.append(Salvar.salvar() == OK and _ler(ARQUIVO)["sistemas"] == agora["sistemas"])
	p.free()
	_limpar()
	return _certo(certo)

func test_guarda_a_partida_do_mapa_pequeno_pra_sempre() -> bool:
	_limpar()
	var texto := FileAccess.get_file_as_string(DE_VERDADE)
	_escrever(ARQUIVO, texto)
	var copia := ARQUIVO.get_basename() + ".mapa_pequeno"
	Salvar.do_jogo = "aaa"
	var p := _abrir()
	var certo := [FileAccess.get_file_as_string(copia) == texto, FileAccess.get_file_as_string(ARQUIVO) == texto]
	Jogo.mundo.definir_bloco(Vector3i(100, 50, 100), Mundo.Bloco.TIJOLO)
	certo.append(Salvar.salvar() == OK)
	p.free()
	Salvar.do_jogo = "bbb"  # a versão seguinte troca a .antes, e não esta
	p = _abrir()
	certo.append_array([FileAccess.get_file_as_string(copia) == texto, FileAccess.get_file_as_string(ARQUIVO.get_basename() + ".antes") != texto, Jogo.mundo.bloco(Vector3i(100, 50, 100)) == Mundo.Bloco.TIJOLO])
	p.free()
	_limpar()
	return _certo(certo)

# O jogo morreu no meio de gravar, ou no meio de copiar: a partida é a última que ficou inteira.
func test_interrompido_no_meio() -> bool:
	_limpar()
	var texto := FileAccess.get_file_as_string(DE_VERDADE)
	_escrever(ARQUIVO, texto)
	_escrever(ARQUIVO.get_basename() + ".tmp", texto.left(9000))
	_escrever(ARQUIVO.get_basename() + ".mapa_pequeno.tmp", texto.left(5000))
	Salvar.do_jogo = "aaa"
	var p := _abrir()
	var certo := [Jogo.semente == 92848, Jogo.construcao.todas().size() == 71, FileAccess.get_file_as_string(ARQUIVO.get_basename() + ".mapa_pequeno") == texto]
	certo.append(Salvar.salvar() == OK and _ler(ARQUIVO)["sistemas"]["mundo"] == JSON.parse_string(texto)["sistemas"]["mundo"])
	p.free()
	# e se a de verdade é que está cortada, ela vira cópia, e nada grava por cima
	_escrever(ARQUIVO, texto.left(20000))
	certo.append(not Salvar.abrir(ARQUIVO) and FileAccess.get_file_as_string(ARQUIVO) == texto.left(20000))
	_limpar()
	return _certo(certo)

# O jogo de antes só conhece a ilha. Enquanto nada sai dela, a partida ainda abre lá; depois, ele recusa em vez de estragar.
func test_so_vira_partida_nova_quando_algo_sai_da_ilha() -> bool:
	var mar := [300.5, 33.0, 40.5]
	var casos := {
		"nada": [{"mundo": {"diferencas": [5, 1], "corrente": [Mundo.CASA - 1, 3]}, "jogador": {"pos": [255.9, 33.0, 0.0]}, "drops": {"itens": [["pedra", 1, 0.0, 1.0, 255.5]]}}, false],
		"bloco": [{"mundo": {"diferencas": [5, 1, Mundo.indice(Vector3i(-1, 3, 9)), 2]}}, true],
		"corrente": [{"mundo": {"corrente": [Mundo.indice(Vector3i(256, 3, 9)), 2]}}, true],
		"gente": [{"jogador": {"pos": mar}}, true],
		"item": [{"drops": {"itens": [["pedra", 1, -0.5, 33.0, 9.0]]}}, true],
		"construção": [{"construcoes": {"lista": [["bau", 256, 33, 9, 0, "", 0.0]]}}, true],
		"muda": [{"pomar": {"lista": [["muda_arvore", 128, 33, 0, 0.0, 0, 0.0]]}}, true],
	}
	var certo := []
	for nome: String in casos:
		certo.append(Salvar._saiu_de_casa(casos[nome][0]) == casos[nome][1])
		if not certo[-1]:
			print("   ", nome)
	# de ponta a ponta: um bloco no mar vai e volta
	_limpar()
	_escrever(ARQUIVO, FileAccess.get_file_as_string(DE_VERDADE))
	var p := _abrir()
	Jogo.mundo.definir_bloco(Vector3i(-40, 33, 300), Mundo.Bloco.TIJOLO)
	Jogo.construcao.colocar(&"bau", Vector3i(-40, 34, 300), 2)
	certo.append(Salvar.salvar() == OK and _ler(ARQUIVO)["versao"] == 3.0)
	p.free()
	p = _abrir()
	certo.append_array([Jogo.mundo.bloco(Vector3i(-40, 33, 300)) == Mundo.Bloco.TIJOLO, Jogo.construcao.em(Vector3i(-40, 34, 300)) != null, Jogo.construcao.todas().size() == 72])
	p.free()
	_limpar()
	return _certo(certo)
