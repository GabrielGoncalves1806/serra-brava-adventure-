extends RefCounted
# O estado da jornada: o que se fez, o que se segue, o que vem depois, e o save (tarefa L81).

var pr: Progressao
var avisos: Array = []

func _nova() -> void:
	pr = Progressao.new()
	Engine.get_main_loop().root.add_child(pr)
	avisos = []
	Eventos.objetivo_concluido.connect(_ouvir)

func _ouvir(id: String) -> void:
	avisos.append(id)

func _limpar() -> void:
	Eventos.objetivo_concluido.disconnect(_ouvir)
	pr.free()
	Jogo.concluidos = []

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

# Cumpre um nó pelas condições dele, como o jogo faria.
func _fazer(id: String) -> void:
	for c: String in Caminhos.no(id)["condicoes"]:
		var a := c.get_slice("|", 0)
		pr.marcar(a.get_slice("*", 0), int(a.get_slice("*", 1)) if a.contains("*") else 1)

func test_conta_pelos_acontecimentos() -> bool:
	_nova()
	var certo := [Jogo.concluidos.is_empty(), pr.atual()["id"] == "ferramentas"]
	Eventos.item_fabricado.emit(&"machado1")
	certo.append(pr.passo_feito("ferramentas", 0) and not pr.passo_feito("ferramentas", 1))
	Eventos.item_fabricado.emit(&"picareta1")
	certo.append(Jogo.concluidos == ["ferramentas"] and pr.atual()["id"] == "fogo")
	# fora de ordem também vale, e o que se segue não muda por isso
	Eventos.item_fabricado.emit(&"enxada")
	Eventos.construido.emit(&"canteiro", Vector3i.ZERO)
	Eventos.plantou.emit("milho")
	certo.append(Jogo.concluidos.has("horta") and pr.atual()["id"] == "fogo")
	Eventos.fez.emit("matou:lobo", 1)
	certo.append(Jogo.concluidos.has("lobo"))
	Eventos.item_fabricado.emit(&"machado1")
	certo.append(avisos == ["ferramentas", "horta", "lobo"])
	_limpar()
	return _certo(certo, avisos)

func test_alternativa_e_contagem() -> bool:
	_nova()
	for c: String in ["construiu:fornalha", "entrou:caverna", "extraiu:cobre", "fabricou:lingote_cobre", "fabricou:machado3"]:
		pr.marcar(c)
	var certo := [Jogo.concluidos == ["cobre"]]  # machado ou picareta, tanto faz
	certo.append(pr.quanto("goblins", 0) == Vector2i(0, 3) and pr.quanto("fogo", 0) == Vector2i(0, 1))
	pr.marcar("matou:goblin")
	pr.marcar("matou:goblin")
	certo.append(pr.quanto("goblins", 0) == Vector2i(2, 3) and not Jogo.concluidos.has("goblins"))
	pr.marcar("matou:goblin", 5)
	certo.append(Jogo.concluidos.has("goblins") and pr.quanto("goblins", 0) == Vector2i(3, 3))
	_limpar()
	return _certo(certo)

func test_seguir_largar_e_o_proximo_do_mesmo_ramo() -> bool:
	_nova()
	pr.seguir("espada_cobre")  # ainda não abriu
	var certo := [pr.seguindo() == "" and pr.atual()["id"] == "ferramentas"]
	_fazer("ferramentas")
	_fazer("fogo")
	certo.append(pr.atual()["id"] == "pedra")
	pr.seguir("lanca")
	certo.append(pr.seguindo() == "lanca" and pr.atual()["id"] == "lanca")
	_fazer("horta")  # acabou outro: o que ele segue fica
	certo.append(pr.atual()["id"] == "lanca")
	_fazer("lanca")
	certo.append(pr.seguindo() == "" and pr.atual()["id"] == "lobo")  # sugere o próximo do mesmo ramo
	_fazer("lobo")
	certo.append(pr.atual()["id"] == "slime")
	_fazer("slime")
	_fazer("escudo")
	_fazer("aparar")
	certo.append(pr.atual()["id"] == "armadura_couro")
	_fazer("armadura_couro")
	certo.append(pr.atual()["id"] == "pedra")  # na luta, o que vem pede cobre: o tronco leva até lá
	_fazer("pedra")
	_fazer("cobre")
	certo.append(pr.atual()["id"] == "espada_cobre")  # e daí ele volta pro ramo
	pr.largar()
	certo.append(pr.seguindo() == "" and pr.atual()["id"] == "bronze")
	pr.seguir("fogo")  # já fez: não se segue
	certo.append(pr.atual()["id"] == "bronze")
	_limpar()
	return _certo(certo)

func test_no_que_nao_acaba() -> bool:
	_nova()
	pr.marcar("colheu", 50)  # antes de abrir não conta
	for id: String in ["ferramentas", "fogo", "horta", "mudas", "pomar"]:
		_fazer(id)
	var certo := [Caminhos.estado(Caminhos.no("despensa"), Jogo.concluidos) == Caminhos.Estado.ABERTO, pr.quanto("despensa", 0) == Vector2i(0, 20), Jogo.concluidos.has("colheita")]
	pr.seguir("despensa")
	avisos.clear()
	pr.marcar("colheu", 19)
	certo.append(pr.quanto("despensa", 0) == Vector2i(19, 20) and avisos.is_empty())
	pr.marcar("colheu")
	certo.append(avisos == ["despensa"] and pr.vezes("despensa") == 1 and pr.quanto("despensa", 0) == Vector2i(0, 20) and not Jogo.concluidos.has("despensa"))
	certo.append(not pr.passo_feito("despensa", 0) and pr.seguindo() == "" and not pr.atual().is_empty())
	pr.marcar("colheu", 20)
	certo.append(avisos == ["despensa", "despensa"] and pr.vezes("despensa") == 2)
	_limpar()
	return _certo(certo, avisos)

func test_vai_e_volta_no_save_sem_comemorar() -> bool:
	_nova()
	for id: String in ["ferramentas", "fogo", "pedra", "lanca", "horta", "colheita", "mudas", "pomar"]:
		_fazer(id)
	pr.marcar("matou:goblin", 2)
	pr.marcar("colheu", 27)
	pr.seguir("escudo")
	var antes := Jogo.concluidos.duplicate()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(pr.salvar()))
	pr.carregar({"feitos": [], "concluidos": []})
	var certo := [Jogo.concluidos.is_empty(), pr.atual()["id"] == "ferramentas", pr.seguindo() == ""]
	avisos.clear()
	pr.carregar(salvo)
	certo.append_array([Jogo.concluidos == antes, avisos.is_empty(), pr.seguindo() == "escudo", pr.quanto("goblins", 0) == Vector2i(2, 3), pr.vezes("despensa") == 1, pr.quanto("despensa", 0) == Vector2i(7, 20)])
	certo.append(JSON.parse_string(JSON.stringify(pr.salvar())) == salvo)
	# nó que mudou de conteúdo, ou saiu do jogo, numa versão seguinte: o que ele fechou continua fechado
	salvo["concluidos"].append_array(["casa", "um_que_nao_existe_mais"])
	pr.carregar(salvo)
	certo.append(Jogo.concluidos.has("casa") and pr.passo_feito("casa", 2) and not Jogo.concluidos.has("um_que_nao_existe_mais"))
	_limpar()
	return _certo(certo)
