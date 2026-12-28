extends RefCounted
# A árvore de caminhos (tarefa L81): todo nó se alcança, nenhum ramo tranca outro, e sempre tem um próximo.

const DA_EXPLORACAO := {"dungeons": ["marcador", "entrada"], "ilhas": ["marcador"]}  # as que nascem dela, e o caminho até o nó que abre
const VERBOS := ["atravessou", "fabricou", "construiu", "ergueu", "extraiu", "matou", "chegou", "entrou", "viu", "vestiu", "pagina", "flechou", "masmorra", "porta_grande", "revanche", "achou", "pegou", "pescou", "desceu", "abriu", "subiu", "usou"]
const SOLTAS := ["plantou", "colheu", "plantou_muda", "cresceu_muda", "ergueu", "marcou", "navegou", "descobriu", "defendeu", "aparou", "dormiu", "venceu",
	"serrou", "derrubou_sozinho", "replantou_sozinho", "juntou_sozinho", "separou", "serrou_sozinha", "transportou", "fundiu_sozinha", "revanche", "pescou", "comeu_prato", "pendurou", "trouxe", "prendeu_pa", "oito_pas", "compostou", "dobrou"]  # cada uma provada em test_acontecimentos.gd ou test_automacao_na_jornada.gd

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
						existe = Dados.receitas().any(func(r: Dictionary) -> bool: return r["saida"] == coisa) or Armadura.inteira(StringName(coisa))  # a de antes, de quem já tinha feito
					"construiu":
						existe = coisa == "canteiro" or coisa == "fornalha_eletrica" or Construcao.conhece(StringName(coisa))
					"ergueu":
						existe = coisa == "" or Progressao.COM_O_QUE.has(coisa) and Dados.receitas().any(func(r: Dictionary) -> bool: return r["saida"] == Progressao.COM_O_QUE[coisa])
					"matou", "flechou":
						existe = Animal.ESPECIES.has(coisa) or coisa.begins_with("chefe_") and Dados.masmorras().has(coisa.trim_prefix("chefe_"))
					"masmorra", "porta_grande", "revanche":
						existe = Dados.masmorras().has(coisa) or oque in SOLTAS
					"atravessou":  # a PonteDeCorda, de uma ponta à outra
						existe = coisa == "ponte"
					"subiu":  # o CogumeloGigante, no bosque de outono
						existe = coisa == "cogumelo"
					"pegou":
						existe = StringName(coisa) in Bichinhos.ITEM
					"achou":
						existe = coisa in ["dungeon", "ravina", "geodo"]
					"desceu":
						existe = coisa == "ravina"
					"abriu":
						existe = coisa == "sopro"
					"chegou":
						existe = Ilhas.FORMAS.has(coisa) or coisa == "baia"
				if not existe:
					ruins.append("%s: ninguém faz %s" % [id, a])
	for n: Dictionary in _nos():
		for pede: String in n["pede"]:
			if not ids.has(pede):
				ruins.append(n["id"] + " pede " + pede + ", que não existe")
	return _certo([ruins.is_empty(), _nos().size() >= 40], ruins)

# Cada ramo é uma aba da Jornada: toda quest numa só, nenhuma aba vazia, e cada uma diz de que nó nasce: do tronco, ou, só as Dungeons e as Ilhas, da Exploração (tarefas L97 e L137).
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
			if abre.get("ramo", "") != ("exploracao" if DA_EXPLORACAO.has(ramo) else Caminhos.TRONCO) or not Caminhos.ramo_a_vista(ramo, Caminhos.com_o_tronco([abre["id"]])):
				ruins.append(ramo + " não diz o que a abre")
	for n: Dictionary in _nos():
		if vistos.count(n["id"]) != 1:
			ruins.append(n["id"] + " em %d abas" % vistos.count(n["id"]))
	var certo := [ruins.is_empty(), nomes == ["Principal", "Luta", "Exploração", "Ilhas", "Casa", "Terra", "Tecnologia", "Dungeons"], Caminhos.abre_com("casa")["id"] == "pedra", Caminhos.abre_com(Caminhos.TRONCO).is_empty()]
	# quanto já foi não conta o que não acaba: senão a aba nunca fecharia a conta
	certo.append(Caminhos.quantos("casa", []) == Vector2i(0, 8) and Caminhos.quantos("casa", ["mesa", "obra", "pedra"]) == Vector2i(1, 8))
	return _certo(certo, [ruins, nomes])

func test_nenhum_ramo_tranca_outro() -> bool:
	var ruins := []
	for n: Dictionary in _nos():
		for id: String in n["pede"]:
			if not Caminhos.no(id)["ramo"] in [Caminhos.TRONCO, n["ramo"]] and not DA_EXPLORACAO.get(n["ramo"], [""])[-1] == id:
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
			for n: Dictionary in Caminhos.do_ramo(Caminhos.TRONCO) + Caminhos.do_ramo(ramo) + DA_EXPLORACAO.get(ramo, []).map(Caminhos.no):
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
	for ramo: String in ["luta", "exploracao", "casa", "terra", "automacao", "dungeons"]:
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
