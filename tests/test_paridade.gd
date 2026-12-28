extends RefCounted
# Joga a árvore de receitas do zero, no papel: cada receita só com o que já foi liberado e já dá pra conseguir.

# minério -> picareta mínima (os mesmos números da Regua)
const MINERIOS := {"turquesa": "picareta2", "cobre": "picareta2", "estanho": "picareta2", "ferro": "picareta3"}
const DE_GRACA := ["peixe", "cristal_mina", "coracao_golem", "seda_da_rainha", "escama_dragao", "gelo_antigo", "carvao_pedra", "graveto", "cipo", "pedra", "madeira", "terra", "barro", "areia", "terra_vermelha", "figo_cacto", "fruta", "carne", "semente_cenoura", "semente_batata", "semente_milho", "cogumelo", "flor_brejo", "pele", "couro_ogro", "cristal", "teia", "gosma", "borboleta", "vagalume"]
const ESTACAO_DE := {"fire": "fogueira", "furn": "fornalha", "workshop": "oficina", "mason": "mesa_pedreiro"}

func test_picareta_minima_e_a_do_jogo() -> bool:
	var certo := true
	for m: String in MINERIOS:
		certo = certo and Dados.item(StringName(MINERIOS[m]))["tier"] == Regua.minimo(ObjetoMundo.TIPOS["veio_" + m]["dureza"])
	return certo

func test_do_zero_ao_fim_sem_travar() -> bool:
	Jogo.concluidos = []
	var pr := Progressao.new()
	Engine.get_main_loop().root.add_child(pr)
	var sabe := Descobertas.new()
	Engine.get_main_loop().root.add_child(sabe)
	var tem := {}
	for id: String in DE_GRACA:
		tem[id] = true
	var ordem := []
	var mudou := true
	while mudou:
		mudou = false
		for m: String in MINERIOS:
			if not tem.has(m) and tem.has(MINERIOS[m]):
				tem[m] = true
				pr.marcar("extraiu:" + m)
				mudou = true
		if tem.has("enxada") and not pr.feito("plantou"):
			pr.marcar("construiu:canteiro")
			pr.marcar("plantou")
			mudou = true
		for cultura: String in ["cenoura", "batata", "milho"]:
			if tem.has("enxada") and tem.has("semente_" + cultura) and not tem.has(cultura):
				tem[cultura] = true
				mudou = true
		sabe._ver(tem.keys(), false)
		var liberadas := Craft.visiveis(Jogo.receitas, &"")
		for r: Dictionary in Dados.receitas():
			var saida: String = r["saida"]
			var estacao: String = r["estacao"]
			if tem.has(saida) or not liberadas.has(r["id"]):
				continue
			if estacao != "" and not tem.has(ESTACAO_DE[estacao]) or r["exige"] != null and not tem.has(r["exige"]):
				continue
			if r["custo"].keys().all(func(id: String) -> bool: return tem.has(id)):
				tem[saida] = true
				ordem.append(saida)
				pr.marcar("fabricou:" + saida)
				if Construcao.conhece(StringName(saida)):
					pr.marcar("construiu:" + saida)
				mudou = true
		# o que as máquinas fazem sozinhas, com o que elas precisam pra ligar
		for m: Array in [["serrou", ["roda_agua", "fio_cobre", "poste", "serraria"]], ["transportou", ["esteira", "bau"]],
				["serrou_sozinha", ["roda_agua", "fio_cobre", "serraria", "esteira"]], ["fundiu_sozinha", ["fornalha", "fio_cobre", "roda_agua"]]]:
			if not pr.feito(m[0]) and m[1].all(func(id: String) -> bool: return tem.has(id)):
				pr.marcar(m[0])
				mudou = true
	var certo := true
	for o: Dictionary in Dados.objetivos():
		for c: String in o["condicoes"]:  # o que é de fabricar, construir e minerar; o resto se faz andando e lutando
			if c.get_slice(":", 0) in ["fabricou", "construiu", "extraiu"] and not c in ["extraiu:cristal", "construiu:canteiro"] and not pr.feito(c):
				print("ninguém cumpre ", c, ", de ", o["id"], "; ordem: ", ordem)
				certo = false
	for r: Dictionary in Dados.receitas():
		if not tem.has(r["saida"]):
			print("ninguém consegue fazer ", r["id"])
			certo = false
	sabe.free()
	pr.free()
	Jogo.concluidos = []
	Jogo.receitas = {}
	return certo

# O minério não volta: a ilha mais pobre, com o do chão da caverna e o da rocha, tem que dar pra uma fábrica inteira, com folga.
const UMA_DE_CADA := {"machado3": 1, "picareta3": 1, "machado4": 1, "picareta4": 1, "oficina": 1, "roda_agua": 1, "serraria": 1,
	"fio_cobre": 6, "poste": 4, "esteira": 10, "bau": 2, "gerador": 1, "bomba": 1, "calha": 8, "kit_eletrico": 2,
	"espada_cobre": 1, "espada_bronze": 1, "espada_ferro": 1, "escudo_madeira": 1, "escudo_ferro": 1, "capacete_ferro": 1, "colete_ferro": 1, "calca_ferro": 1}
const PRO_QUE_VEM := {"cobre": 20, "ferro": 24}  # ainda não existe: dez e doze lingotes, com sobra
const FABRICA_GRANDE := {"serraria": 1, "esteira": 20, "fio_cobre": 10, "triturador": 1}

func _gastar(id: String, n: int, sobra: Dictionary, cru: Dictionary) -> void:
	var receita: Variant = null
	for r: Dictionary in Dados.receitas():
		if r["saida"] == id and receita == null:  # a primeira: o lingote de minério triturado vem depois
			receita = r
	if receita == null:
		cru[id] = cru.get(id, 0) + n
		return
	n -= sobra.get(id, 0)
	sobra[id] = maxi(0, -n)
	if n > 0:
		var vezes := ceili(n / float(receita["qtd"]))
		sobra[id] += vezes * int(receita["qtd"]) - n
		for k: String in receita["custo"]:
			_gastar(k, vezes * int(receita["custo"][k]), sobra, cru)

func test_o_minerio_da_ilha_da_pra_fabrica() -> bool:
	var sobra := {}
	var cru := {}
	for id: String in UMA_DE_CADA:
		_gastar(id, UMA_DE_CADA[id], sobra, cru)
	for m: String in PRO_QUE_VEM:
		cru[m] += PRO_QUE_VEM[m]
	var uma := cru.duplicate()
	for id: String in FABRICA_GRANDE:
		_gastar(id, FABRICA_GRANDE[id], sobra, cru)
	var certo := true
	for semente: int in [1, 2, 3, 777, 12345, 99147, 99999]:
		var tem := {"cobre": 0, "estanho": 0, "ferro": 0}
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			var veio: String = o["tipo"]
			if veio.begins_with("veio_") and veio != "veio_carvao":
				var solta: Dictionary = ObjetoMundo.TIPOS[veio]["solta"]
				tem[solta.keys()[0]] += int(solta.values()[0])
		var blocos := Gerador.gerar(semente)
		for id: int in [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO]:
			tem[String(Acoes.BLOCOS[id][1])] += blocos.count(id) * int(Acoes.BLOCOS[id][2])
		for m: String in tem:
			if uma[m] * 3 > tem[m] * 2 or cru[m] > tem[m]:
				print("semente ", semente, ", ", m, ": tem ", tem[m], ", uma de cada gasta ", uma[m], ", a fábrica grande ", cru[m])
				certo = false
	return certo

# O fogo da fábrica grande: contando cada coisa que passa pela fornalha, o carvão da caverna mais pobre dá e sobra, e a madeira também.
func test_o_carvao_da_pra_fundir_tudo() -> bool:
	var fundidos := {}
	var sobra := {}
	for lista: Dictionary in [UMA_DE_CADA, FABRICA_GRANDE, {"lingote_cobre": 10, "lingote_ferro": 20}]:
		for id: String in lista:
			_contar_fundidos(id, lista[id], sobra, fundidos)
	var vezes: int = fundidos.values().reduce(func(a: int, b: int) -> int: return a + b)
	var por_madeira: float = Maquina.LENHA_S / float(Dados.const_("fundir_segundos")["fornalha"])
	var gasta := ceili(vezes / (por_madeira * Maquina.queima(&"carvao_pedra")))
	var madeira := ceili(vezes / por_madeira)
	var certo := vezes > 80 and madeira < 200  # umas 40 árvores, se for só na lenha
	for semente: int in [1, 2, 3, 777, 12345, 99147, 99999]:
		var tem := Gerador.gerar(semente).count(Mundo.Bloco.CARVAO) * int(Acoes.BLOCOS[Mundo.Bloco.CARVAO][2])
		if tem < gasta * 3:
			print("semente ", semente, ": tem ", tem, " de carvão, gasta ", gasta)
			certo = false
	if not certo:
		print(fundidos, ": ", vezes, " fundidas, ", gasta, " carvões ou ", madeira, " madeiras")
	return certo

func _contar_fundidos(id: String, n: int, sobra: Dictionary, fundidos: Dictionary) -> void:
	for r: Dictionary in Dados.receitas():
		if r["saida"] == id and r["saida"] != "graveto":
			var usa := mini(n, sobra.get(id, 0))
			sobra[id] = sobra.get(id, 0) - usa
			var vezes := ceili((n - usa) / float(r["qtd"]))
			sobra[id] += vezes * int(r["qtd"]) - (n - usa)
			if r["estacao"] == "furn":
				fundidos[id] = fundidos.get(id, 0) + vezes
			for k: String in r["custo"]:
				_contar_fundidos(k, vezes * int(r["custo"][k]), sobra, fundidos)
			return
