extends RefCounted
# A árvore de caminhos (tarefa L81): todo nó se alcança, nenhum ramo tranca outro, e sempre tem um próximo.

const VERBOS := ["fabricou", "construiu", "extraiu", "matou", "chegou", "entrou", "viu", "vestiu", "pagina"]
const SOLTAS := ["plantou", "colheu", "plantou_muda", "cresceu_muda", "ergueu", "marcou", "navegou", "descobriu", "defendeu", "aparou", "dormiu", "venceu",
	"serrou", "serrou_sozinha", "transportou", "fundiu_sozinha"]  # cada uma provada em test_acontecimentos.gd ou test_automacao_na_jornada.gd

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _nos() -> Array:
	return Dados.objetivos()

func test_todo_no_esta_inteiro() -> bool:
	var ruins := []
	var ids := {}
	for n: Dictionary in _nos():
		var id: String = n["id"]
		if ids.has(id):
			ruins.append(id + " repetido")
		ids[id] = true
		if not Caminhos.RAMOS.has(n["ramo"]) or n["passos"].size() != n["condicoes"].size() or n["passos"].is_empty():
			ruins.append(id + ": ramo ou passos")
		for campo: String in ["nome", "desc", "vale", "como"]:
			if String(n.get(campo, "")).length() < 5:
				ruins.append(id + " sem " + campo)
		if n["recompensa"].is_empty() or not n["recompensa"].keys().all(func(i: String) -> bool: return Dados.itens.has(i) and int(n["recompensa"][i]) in range(1, 13)):
			ruins.append(id + ": recompensa")
		for c: String in n["condicoes"]:
			for a: String in c.split("|"):
				var oque := a.get_slice("*", 0)
				var verbo := oque.get_slice(":", 0)
				var coisa := oque.get_slice(":", 1) if oque.contains(":") else ""
				var existe: bool = oque in SOLTAS if coisa == "" else verbo in VERBOS
				match verbo:
					"fabricou":
						existe = Dados.receitas().any(func(r: Dictionary) -> bool: return r["saida"] == coisa)
					"construiu":
						existe = coisa == "canteiro" or coisa == "fornalha_eletrica" or Construcao.conhece(StringName(coisa))
					"matou":
						existe = Animal.ESPECIES.has(coisa)
					"chegou":
						existe = Ilhas.FORMAS.has(coisa) or coisa == "baia"
				if not existe:
					ruins.append("%s: ninguém faz %s" % [id, a])
	for n: Dictionary in _nos():
		for pede: String in n["pede"]:
			if not ids.has(pede):
				ruins.append(n["id"] + " pede " + pede + ", que não existe")
	return _certo([ruins.is_empty(), _nos().size() >= 40], ruins)

# Cada ramo é uma aba da Jornada: toda quest numa só, nenhuma aba vazia, e cada uma diz de que nó do tronco nasce (tarefa L97).
func test_cada_ramo_e_uma_aba() -> bool:
	var ruins := []
	var abas := Caminhos.abas()
	var nomes: Array = abas.map(func(r: String) -> String: return Caminhos.RAMOS[r]["nome"])
	var vistos := []
	for ramo: String in abas:
		if Caminhos.do_ramo(ramo).is_empty():
			ruins.append(ramo + " vazia")
		vistos.append_array(Caminhos.do_ramo(ramo).map(func(n: Dictionary) -> String: return n["id"]))
		if ramo != Caminhos.TRONCO:
			var abre := Caminhos.abre_com(ramo)
			if abre.get("ramo", "") != Caminhos.TRONCO or not Caminhos.ramo_a_vista(ramo, Caminhos.com_o_tronco([abre["id"]])):
				ruins.append(ramo + " não diz o que a abre")
	for n: Dictionary in _nos():
		if vistos.count(n["id"]) != 1:
			ruins.append(n["id"] + " em %d abas" % vistos.count(n["id"]))
	var certo := [ruins.is_empty(), nomes == ["Principal", "Luta", "Exploração", "Casa", "Terra", "Tecnologia"], Caminhos.abre_com("casa")["id"] == "pedra", Caminhos.abre_com(Caminhos.TRONCO).is_empty()]
	# quanto já foi não conta o que não acaba: senão a aba nunca fecharia a conta
	certo.append(Caminhos.quantos("casa", []) == Vector2i(0, 5) and Caminhos.quantos("casa", ["mesa", "obra", "pedra"]) == Vector2i(1, 5))
	return _certo(certo, [ruins, nomes])

func test_nenhum_ramo_tranca_outro() -> bool:
	var ruins := []
	for n: Dictionary in _nos():
		for id: String in n["pede"]:
			if not Caminhos.no(id)["ramo"] in [Caminhos.TRONCO, n["ramo"]]:
				ruins.append("%s pede %s" % [n["id"], id])
	for n: Dictionary in Caminhos.do_ramo(Caminhos.TRONCO):
		for id: String in n["pede"]:
			if Caminhos.no(id)["ramo"] != Caminhos.TRONCO:
				ruins.append("o tronco pede " + id)
	# fazendo só o tronco, e só um ramo, dá pra chegar até o fim dele
	for ramo: String in Caminhos.RAMOS:
		var feitos := []
		var andou := true
		while andou:
			andou = false
			for n: Dictionary in Caminhos.do_ramo(Caminhos.TRONCO) + Caminhos.do_ramo(ramo):
				if not Caminhos.repete(n) and Caminhos.estado(n, feitos) == Caminhos.Estado.ABERTO:
					feitos.append(n["id"])
					andou = true
		for n: Dictionary in Caminhos.do_ramo(ramo):
			if Caminhos.estado(n, feitos) == Caminhos.Estado.FECHADO:
				ruins.append("não se chega em " + n["id"])
	return _certo([ruins.is_empty()], ruins)

func test_quem_comeca_so_ve_o_tronco_e_os_ramos_vao_abrindo() -> bool:
	var ramos := func(feitos: Array) -> Array:
		return Caminhos.RAMOS.keys().filter(func(r: String) -> bool: return Caminhos.ramo_a_vista(r, feitos))
	var certo := [ramos.call([]) == ["tronco"]]
	var tronco: Array = Caminhos.do_ramo(Caminhos.TRONCO).map(func(n: Dictionary) -> String: return n["id"])
	certo.append(tronco == ["ferramentas", "fogo", "pedra", "cobre", "bronze", "ferro"])
	for k in range(1, 5):  # cada passo do começo abre um ramo, ou dois
		var antes: int = ramos.call(tronco.slice(0, k - 1)).size()
		var agora: int = ramos.call(tronco.slice(0, k)).size()
		certo.append(agora > antes and agora <= antes + 2)
	certo.append(ramos.call(tronco).size() == 6 and not ramos.call(tronco).has("historia"))
	certo.append(ramos.call(["ogro"]).has("luta"))  # fez fora de ordem: aparece
	return _certo(certo)

# Mil jogadas ao acaso, seguindo, largando e fazendo fora de ordem: sempre tem um próximo, e ele dá pra fazer.
func test_sempre_tem_um_proximo() -> bool:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 81
	var ruins := []
	for vez in 25:
		var pr := Progressao.new()
		Engine.get_main_loop().root.add_child(pr)
		for passo in 60:
			var agora := pr.atual()
			if agora.is_empty() or Caminhos.estado(agora, Jogo.concluidos) != Caminhos.Estado.ABERTO:
				ruins.append([vez, passo, agora.get("id", "nada"), Jogo.concluidos.duplicate()])
				break
			match sorte.randi() % 5:
				0:
					pr.seguir(_nos()[sorte.randi() % _nos().size()]["id"])
				1:
					pr.largar()
				2:
					_cumprir(pr, _nos()[sorte.randi() % _nos().size()])
				_:
					_cumprir(pr, agora)
		pr.free()
	# e com tudo feito
	var pr := Progressao.new()
	Engine.get_main_loop().root.add_child(pr)
	for n: Dictionary in _nos():
		if not Caminhos.repete(n):
			_cumprir(pr, n)
	var abertos: Array = _nos().filter(func(n: Dictionary) -> bool: return not Caminhos.repete(n) and not Jogo.concluidos.has(n["id"]))
	for ramo: String in ["luta", "exploracao", "casa", "terra", "automacao"]:
		var sem_fim: Array = Caminhos.do_ramo(ramo).filter(Caminhos.repete)
		if sem_fim.size() != 1:
			ruins.append(ramo + " acaba")
			continue
		pr.seguir(sem_fim[0]["id"])
		_cumprir(pr, sem_fim[0])
		if pr.atual().get("id", "") != sem_fim[0]["id"]:  # de novo o do mesmo ramo
			ruins.append([ramo, pr.atual()])
	pr.free()
	Jogo.concluidos = []
	return _certo([ruins.is_empty(), abertos.is_empty()], ruins)

# Até com tudo marcado no save, inclusive o que não acaba (tarefa L87).
func test_save_estranho_ainda_tem_proximo() -> bool:
	var tudo: Array = _nos().map(func(n: Dictionary) -> String: return n["id"])
	var certo := [not Caminhos.proximo("luta", tudo).is_empty(), Caminhos.estado(Caminhos.no("cacada"), tudo) == Caminhos.Estado.ABERTO]
	return _certo(certo)

func _cumprir(pr: Progressao, n: Dictionary) -> void:
	for c: String in n["condicoes"]:
		var a := c.get_slice("|", 0)
		pr.marcar(a.get_slice("*", 0), int(a.get_slice("*", 1)) if a.contains("*") else 1)

# No desenho: um nó por lugar, e nenhuma linha passa por cima de outro nó.
func test_as_linhas_nao_passam_por_cima_de_ninguem() -> bool:
	var ruins := []
	var onde := {}
	for n: Dictionary in _nos():
		var p := Vector2(n["onde"][0], n["onde"][1])
		for id: String in onde:
			if onde[id].distance_to(p) < 0.95:
				ruins.append("%s em cima de %s" % [n["id"], id])
		onde[n["id"]] = p
	for n: Dictionary in _nos():
		for de: Dictionary in Caminhos.linhas(n):
			var a: Vector2 = onde[de["id"]]
			var b: Vector2 = onde[n["id"]]
			for id: String in onde:
				if id != n["id"] and id != de["id"] and Geometry2D.get_closest_point_to_segment(onde[id], a, b).distance_to(onde[id]) < 0.45:
					ruins.append("a linha de %s até %s passa em %s" % [de["id"], n["id"], id])
			if a.distance_to(b) > 2.2:
				ruins.append("%s longe de %s" % [n["id"], de["id"]])
		if not n["pede"].is_empty() and Caminhos.linhas(n).is_empty():
			ruins.append(n["id"] + " solto")
	return _certo([ruins.is_empty()], ruins)
