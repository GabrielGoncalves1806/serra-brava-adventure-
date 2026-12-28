extends RefCounted
# A partida de quando os objetivos eram uma fila abre na árvore com o que a pessoa já fez marcado, e sem recompensa chovendo (tarefa L82).

const DE_VERDADE := "res://tests/dados/partida_efb95d3.json"
var ARQUIVO := "user://arvore_%d.json" % OS.get_process_id()
var avisos: Array = []

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _ouvir(id: String) -> void:
	avisos.append(id)

func _abrir(dados: Dictionary) -> Principal:
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	f.store_string(JSON.stringify(dados))
	f.close()
	Jogo.semente = 0
	Salvar.abrir(ARQUIVO)
	avisos = []
	Eventos.objetivo_concluido.connect(_ouvir)
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	Eventos.objetivo_concluido.disconnect(_ouvir)
	p.free()
	for fim: String in [".json", ".tmp", ".antes", ".mapa_pequeno"]:
		if FileAccess.file_exists(ARQUIVO.get_basename() + fim):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO.get_basename() + fim))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	Jogo.concluidos = []

func _de_antes() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DE_VERDADE))

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _mochila(d: Dictionary) -> Array:
	return d["sistemas"]["jogador"]["inventario"]

# Cada ponto da fila velha: o que ela tinha fechado aparece fechado na árvore.
const DA_FILA := {"obj_00": ["ferramentas"], "obj_01": ["fogo"], "obj_02": ["horta"], "obj_03": [], "obj_04": ["pedra", "cobre"], "obj_05": ["oficina"], "obj_06": ["bronze", "ferro"],
	"obj_07": ["pecas"], "obj_08": ["roda"], "obj_09": ["esteira"], "obj_10": ["eletrica"]}

func test_em_cada_ponto_da_fila() -> bool:
	var antiga: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/jornada_antiga.json"))
	var d := _de_antes()
	var p := _abrir(d)
	Jogo.construcao.carregar({})
	var certo := []
	var feitos := []
	var esperados := []
	for o: Dictionary in antiga["objetivos"]:
		feitos.append_array(o["condicoes"].map(func(c: String) -> String: return c.get_slice("|", 0)))
		esperados.append_array(DA_FILA[o["id"]])
		for i in Inventario.TAMANHO:
			Jogo.inventario.slots[i] = null
		Jogo.progressao.carregar({"feitos": feitos})
		var falta := esperados.filter(func(id: String) -> bool: return not Jogo.concluidos.has(id))
		certo.append(falta.is_empty() and not Jogo.progressao.atual().is_empty() and not Jogo.concluidos.has(Jogo.progressao.atual()["id"]))
		if not certo[-1]:
			print("   até ", o["id"], " faltou ", falta, ", agora ", Jogo.progressao.atual().get("id"))
	certo.append(avisos.is_empty())
	_fechar(p)
	return _certo(certo)

# O que o jogo de então não anotava sai do que ele tem, vestiu, construiu e viu.
func test_o_que_nao_se_anotava() -> bool:
	var d := _de_antes()
	var s: Dictionary = d["sistemas"]
	s["progressao"]["feitos"] = ["fabricou:casaco", "fabricou:espada_cobre", "plantou", "extraiu:cristal", "dica:defender", "dica:aparar", "pagina:2", "viu:mata", "viu:pantano", "viu:serra"]
	s["jogador"]["corpo"] = [["casaco", 1], null]
	s["jogo"]["tempo"] = 20.0 * float(Dados.const_("dia_segundos"))
	var casa := Jogo.semente
	Jogo.semente = int(d["semente"])
	var farol: Dictionary = Ilhas.lista(Jogo.semente)[0]
	var centro := Mapa.quadra(farol["centro"].x, farol["centro"].y)
	Jogo.semente = casa
	s["mapa"]["visto"][str(centro.y)] = [centro.x, 2]
	s["mapa"]["marcadores"] = [[1, "Casa", 1, true, [1, 40, 1]]]
	s["covil"] = {"volta_em": 99.0, "visto": true, "lugar": []}
	s["pomar"] = {"lista": [["muda_arbusto", 9, 40, 9, 0.0, 2, 0.0], ["muda_arbusto", 12, 40, 9, 0.0, 0, 0.0]]}
	var p := _abrir(d)
	var pr := Jogo.progressao
	var feito := Jogo.concluidos
	var certo := []
	for id: String in ["casaco", "espada_cobre", "colheita", "cristal", "aparar", "ruinas", "biomas", "lobo", "ogro", "marcador", "farol", "mudas"]:
		certo.append(feito.has(id))
		if not certo[-1]:
			print("   não lembrou de ", id)
	certo.append(not ["baia", "terra_grande", "cama", "pomar", "remedio", "irrigar", "escudo_ferro"].any(func(id: String) -> bool: return feito.has(id)))
	certo.append(["ferramentas", "fogo", "pedra", "cobre"].all(func(id: String) -> bool: return feito.has(id)))  # quem tem espada de cobre passou por tudo isso
	certo.append(pr.quanto("pomar", 0) == Vector2i(1, 3) and avisos.is_empty())
	_fechar(p)
	return _certo(certo, feito)

# Abrir não dá nada: a mochila sai igual, e o que conta dali em diante conta uma vez.
func test_nao_chove_recompensa_e_a_arvore_fica_no_save() -> bool:
	var d := _de_antes()
	var ditos := []
	var ouvir := func(texto: String) -> void: ditos.append(texto)
	Eventos.aviso.connect(ouvir)
	var p := _abrir(d)
	await _quadros(90)  # as pegadas olham de segundo em segundo
	Eventos.aviso.disconnect(ouvir)
	var antes := _mochila(d)
	antes = antes.slice(0, 6) + [null, null] + antes.slice(6)  # os dois lugares novos da barra
	var agora: Array = JSON.parse_string(JSON.stringify(Jogo.inventario.salvar())) as Array
	var certo := [agora.slice(0, antes.size()) == antes, avisos.is_empty(), Jogo.concluidos.size() >= 4]
	var feito := Jogo.concluidos.duplicate()
	certo.append(not ditos.any(func(texto: String) -> bool: return texto.begins_with("Receita")))  # nada ali é novo pra ele
	certo.append(Salvar.salvar() == OK)
	p.free()
	Jogo.semente = 0
	Salvar.abrir(ARQUIVO)
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	certo.append(Jogo.concluidos == feito and avisos.is_empty())
	_fechar(p)
	return _certo(certo, [feito, avisos])

# Partida nova já nasce com a árvore: ter um lingote achado num baú não vira "fundiu".
func test_partida_de_agora_nao_adivinha() -> bool:
	var pr := Progressao.new()
	Engine.get_main_loop().root.add_child(pr)
	Jogo.inventario = Inventario.do_jogador()
	Jogo.inventario.adicionar(&"lingote_ferro", 2)
	pr.carregar({"feitos": ["fabricou:machado1"], "concluidos": []})
	var certo := [not pr.feito("fabricou:lingote_ferro"), pr.feito("fabricou:machado1")]
	pr.free()
	Jogo.concluidos = []
	return _certo(certo)
