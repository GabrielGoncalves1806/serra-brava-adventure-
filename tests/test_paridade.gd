extends RefCounted
# Joga a árvore de receitas do zero, no papel: cada receita só com o que já foi liberado e já dá pra conseguir.

# minério -> picareta mínima (os mesmos números de ObjetoMundo.TIPOS)
const MINERIOS := {"cobre": "picareta2", "estanho": "picareta2", "ferro": "picareta3"}
const DE_GRACA := ["graveto", "cipo", "pedra", "madeira", "terra", "fruta", "carne", "semente_cenoura", "semente_batata", "semente_milho"]
const ESTACAO_DE := {"fire": "fogueira", "furn": "fornalha", "workshop": "oficina"}

func test_picareta_minima_e_a_do_jogo() -> bool:
	var certo := true
	for m: String in MINERIOS:
		var tier: int = ObjetoMundo.TIPOS["veio_" + m]["tier"]
		certo = certo and Dados.item(StringName(MINERIOS[m]))["tier"] == tier
	return certo

func test_do_zero_ao_fim_sem_travar() -> bool:
	Jogo.concluidos = []
	var pr := Progressao.new()
	Engine.get_main_loop().root.add_child(pr)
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
		var liberadas := Craft.visiveis(Jogo.concluidos, &"")
		for r: Dictionary in Dados.receitas():
			var saida: String = r["saida"]
			var estacao: String = r["estacao"]
			if tem.has(saida) or not liberadas.has(r["id"]) or estacao == "saw":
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
	var certo := true
	for o: Dictionary in Dados.objetivos():
		if not o.get("em_breve", false) and not Jogo.concluidos.has(o["id"]):
			print("travou em ", o["id"], " (", o["name"], "); ordem: ", ordem)
			certo = false
	# sobra só o que depende de máquina (M7)
	for r: Dictionary in Dados.receitas():
		var espera: bool = r["estacao"] == "saw" or r["requer_objetivo"] in ["obj_08", "obj_09"]
		if tem.has(r["saida"]) == espera and r["id"] != "tabua_1":
			print(r["id"], ": conseguiu=", tem.has(r["saida"]), ", esperado=", not espera)
			certo = false
	pr.free()
	Jogo.concluidos = []
	return certo
