extends Node

const MEDE_TEMPO := "test_visao_mundo.gd"  # precisa da máquina livre: fica fora das partes
# Os mais demorados, do maior pro menor (medidos em 26/12/2026). Vão primeiro na divisão, senão caem vários na mesma parte e ela passa do tempo da trava.
const PESADOS := ["cavernas", "rio", "terreno", "filoes", "escudo_no_jogo", "ruinas", "c1_gerador", "toque_modos", "lote", "arquipelago", "a_terra_grande", "partida", "tocas",
	"paridade", "carvao", "mapa", "flechado", "rolar", "golpe", "menu_aberto", "arco", "riqueza", "mundo_maior", "duas_pessoas", "veios", "mudas", "alvenaria", "salas_vivas", "arbusto", "covil", "quadro_e_recompensa",
	"slots_do_corpo", "arvore_na_tela", "naufragio", "tela_mapa", "mochila_no_dedo", "toque", "dungeon_noutra_ilha", "mina", "berco", "depois_do_rei", "rei_da_mina", "saque"]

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

	# --parte=1/3 roda um terço dos arquivos; --so=arquivo roda um só; sem nada, roda tudo
	var parte := PackedStringArray(["0", "1"])
	var so := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parte="):
			parte = arg.trim_prefix("--parte=").split("/")
		elif arg.begins_with("--so="):
			so = arg.trim_prefix("--so=")

	var arquivos := _na_ordem(dir.get_files())
	var partes := int(parte[1])
	var vez := -1
	for arquivo in arquivos:
		if arquivo in ignorar or not arquivo.begins_with("test_") or not arquivo.ends_with(".gd"):
			continue
		if so != "":
			if arquivo != so:
				continue
		elif partes > 1:
			if arquivo == MEDE_TEMPO:
				continue
			vez += 1
			var volta := vez % (2 * partes)  # vai e volta: quem pegou o mais pesado pega o mais leve em seguida
			if (volta if volta < partes else 2 * partes - 1 - volta) != int(parte[0]):
				continue
		await _rodar_arquivo(arquivo)

	_finalizar()

func _na_ordem(todos: PackedStringArray) -> Array[String]:
	var ordem: Array[String] = []
	for nome: String in PESADOS:
		if todos.has("test_%s.gd" % nome):
			ordem.append("test_%s.gd" % nome)
	for arquivo in todos:
		if not ordem.has(arquivo):
			ordem.append(arquivo)
	return ordem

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
