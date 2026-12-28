extends RefCounted
class_name Ficha
# Os números de um item, tirados de onde o jogo tira: golpes da Regua, dano e escudo de data/itens.json, ritmo do Golpe.

const DUREZAS := {"pick": {"pedra": &"pedra", "carvao": &"carvao_pedra", "cobre": &"cobre", "estanho": &"estanho", "ferro": &"ferro", "cristal": &"cristal"}, "axe": {"arvore": &"madeira"}}  # dureza -> desenho
const NOME_DA_DUREZA := {"arvore": "Árvore"}  # as outras se chamam como o que soltam
const ARMAS := ["sword", "spear"]
const CONTRA := {"couro": "Lentidão", "ferro": "Cansaço no escudo", "ogro": "Veneno", "escama": "Fogo"}  # o que cada peça desta armadura diminui

# O que se compara com o quê: "arma", "pick", "axe", "shield", "armor", "capacete", "colete", "calca", "casaco", "luz", "arco", "flecha", "gancho", "prato", "bumerangue", ou "" pra quem não tem número.
static func tipo(id: StringName) -> String:
	var tool: String = Dados.item(id).get("tool", "")
	if tool in ARMAS:
		return "arma"
	if Dados.item(id).has("acessorio"):
		return "acessorio"
	if Pratos.e_prato(id):
		return "prato"
	if Fogo.ALCANCE.has(id):
		return "luz"
	if tool == "bow" or Dados.item(id).has("flecha"):
		return "arco" if tool == "bow" else "flecha"
	if tool == "boomerang":
		return "bumerangue"
	if tool == "rod":
		return "vara"
	if Armadura.peca(id) != "":  # só se compara com a do mesmo lugar
		return Armadura.peca(id)
	return "casaco" if id == &"casaco" else (tool if tool in ["pick", "axe", "shield", "armor", "gancho"] else "")

# O degrau dela entre as do mesmo tipo; 0 = não tem degrau (lança, enxada, material).
static func nivel(id: StringName) -> int:
	var item := Dados.item(id)
	return int(item["tier"]) if item.get("tool", "") in ["pick", "axe", "sword", "shield", "armor"] else 0

# [{nome, texto, valor, menor, icone}]: menor = quanto menos, melhor. valor INF = não dá. so_diz = não se compara.
static func numeros(id: StringName) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var item := Dados.item(id)
	match tipo(id):
		"arma":
			lista.append(_um("Dano", Acoes.dano_em_bicho(id) * (Golpe.FORTE if item.get("sequencia", []) == ["CIMA"] else 1.0)))
			if item.has("guarda_aberta"):
				lista.append(_um("Guarda aberta", Acoes.dano_em_bicho(id) * item["guarda_aberta"]))
			if item.has("esquenta"):
				lista.append(_um("Em brasa", Acoes.dano_em_bicho(id) * item["esquenta"]))
			lista.append(_um("Ritmo", snappedf(Golpe.por_segundo(id), 0.1), " golpes/s"))
			lista.append(_um("Alcance", Acoes.alcance_em_bicho(id), " m"))
		"arco":
			lista.append(_um("Ritmo", snappedf(1.0 / (Arco.PUXA_S + Arco.ENTRE_S), 0.1), " tiros/s"))
			lista.append(_um("Voa reto", roundf(Flechas.reto(1.0)), " m"))
			lista.append(_um("Meio puxado", roundf(Flechas.reto(0.5)), " m"))
			if item.has("enrola"):
				lista.append(_um("Prende o bicho", item["enrola"], " s"))
		"gancho":
			lista.append(_um("Alcance", Puxao.ALCANCE, " m"))
			lista.append(_um("Fôlego", Puxao.CUSTO))
		"bumerangue":
			lista.append(_um("Dano", item["dano"]))
			lista.append(_um("Vai até", Bumerangue.ALCANCE, " m"))
		"vara":
			lista.append(_um("Linha", Pesca.ALCANCE, " m"))
		"flecha":
			lista.append(_um("Dano", Flechas.dano(id, 1.0)))
			lista.append(_um("Volta", roundf((1.0 - Flechas.QUEBRA) * 10.0), " em 10"))
		"pick", "axe":
			for dureza: String in DUREZAS[item["tool"]]:
				var n := Regua.golpes(dureza, id)
				var desenho: StringName = DUREZAS[item["tool"]][dureza]
				lista.append({"nome": NOME_DA_DUREZA.get(dureza, Dados.nome(desenho)), "valor": float(n) if n > 0 else INF, "texto": str(n) if n > 0 else "não", "menor": true, "icone": desenho})
			lista.append(_um("Dano em bicho", Acoes.dano_em_bicho(id)))
		"shield":
			lista.append(_um("Segura", item["segura"] * 100.0, "%"))
			lista.append(_um("Aguenta", seguidas(id), " mordidas"))
		"armor":
			lista.append(_um("Segura", item["defende"] * 100.0, "%"))
			lista.append(_um("Do lobo", aguenta(id, Animal.ESPECIES["lobo"]["golpe"]), " mordidas"))
			lista.append(_um("Do ogro", aguenta(id, Animal.ESPECIES["ogro"]["golpes"]["porretada"]), " porretadas"))
		"capacete", "colete", "calca":
			lista.append(_um("Segura", item["defende"] * 100.0, "%"))
			lista.append(_um("As três", Armadura.do_conjunto(item["conjunto"]) * 100.0, "%").merged({"so_diz": true}))
			lista.append({"nome": CONTRA[item["conjunto"]], "valor": 1.0, "texto": "1/6 menos" if item["conjunto"] == "ferro" else "1/3 menos", "menor": false})
		"casaco":
			lista.append({"nome": "Frio", "valor": 1.0, "texto": "segura todo", "menor": false})
			lista.append({"nome": "Golpe", "valor": 0.0, "texto": "não segura", "menor": false})
		"prato":
			lista.append({"nome": Pratos.PRATOS[String(id)]["ficha"][0], "valor": 1.0, "texto": Pratos.PRATOS[String(id)]["ficha"][1], "menor": false})
			lista.append(_um("Dura", Pratos.dura(id) / 60.0, " min"))
		"acessorio":
			lista.append_array(_do_acessorio(id))
		"luz":
			lista.append(_um("Luz na mão", Fogo.ALCANCE[id], " m"))
			if Inventario.lugar_de(id) == Inventario.CINTURA:
				lista.append(_um("Na cintura", Fogo.na_cintura_vai(id), " m"))
	return lista

static func _do_acessorio(id: StringName) -> Array[Dictionary]:
	var folego := Jogo.jogador.estamina_max if Jogo.jogador != null else 14.0
	match id:
		&"ima_de_cobre":
			return [_um("Puxa de", Drop.RAIO_DO_IMA, " m")]
		&"bota_de_mola":
			return [_um("Pula", snappedf(Acessorios.PULO_DE_MOLA ** 2 / (2.0 * CorpoVoxel.GRAVIDADE), 0.1), " m")]
		&"capa_de_morcego":
			return [_um("Desce a", Acessorios.PLANA, " m/s"), _um("Vai", roundf((Acessorios.VAI_LONGE - 1.0) * 100.0), "% mais longe")]
		&"garra_de_escalada":
			return [_um("Sobe", roundf(folego / Acessorios.CANSA_SUBINDO * Acessorios.SOBE), " m por fôlego")]
		&"nadadeira":
			return [_um("Nado", Acessorios.NADA, " vezes"), _um("Cansa", roundf((1.0 - Acessorios.CANSA_NADANDO) * 100.0), "% menos")]
		&"coracao_de_pedra":
			return [_um("Segura", Acessorios.CORACAO_SEGURA * 100.0, "%"), {"nome": "Andar", "valor": -1.0, "texto": "%d%% mais lento" % roundi((1.0 - Acessorios.CORACAO_PESA) * 100.0), "menor": false}]
		&"luva_de_arqueiro":
			return [_um("Puxa em", snappedf(Arco.PUXA_S * Acessorios.LUVA, 0.01), " s")]
		&"colar_de_presas":
			return [_um("No ferido", roundf((Acessorios.PRESAS - 1.0) * 100.0), "% de dano a mais")]
		&"pe_de_coelho":
			return [_um("Drop raro", Acessorios.SORTE, " vezes mais")]
		&"chapeu_de_pena":
			return [_um("Corre", roundf((Acessorios.CORRE - 1.0) * 100.0), "% mais"), _um("Cansa", roundf((1.0 - Acessorios.CANSA_CORRENDO) * 100.0), "% menos")]
	return []

static func _um(nome: String, valor: float, unidade := "") -> Dictionary:
	return {"nome": nome, "valor": valor, "texto": por_extenso(valor) + unidade, "menor": false}

static func por_extenso(v: float) -> String:
	return ("%.2f" % v).rstrip("0").trim_suffix(".").replace(".", ",")

# Quantas mordidas de lobo este escudo segura, uma atrás da outra, com o fôlego cheio.
static func seguidas(id: StringName) -> int:
	var folego := Jogo.jogador.estamina_max if Jogo.jogador != null else 14.0
	return floori(folego / (Animal.ESPECIES["lobo"]["golpe"]["dano"] * Dados.item(id)["cansa"]))

# Quantos golpes destes derrubam quem está com a vida cheia e com esta armadura.
static func aguenta(id: StringName, golpe: Dictionary) -> int:
	return ceili(snappedf(100.0 / (golpe["dano"] * (1.0 - Dados.item(id).get("defende", 0.0))), 0.001))

# O que a pessoa usa no lugar deste: o da mão (ou do braço, ou do corpo), se for do mesmo tipo; senão, o melhor que ela carrega. &"" = nada, ou é este mesmo.
static func em_uso(id: StringName, quem: Jogador) -> StringName:
	var qual := tipo(id)
	if qual in ["", "acessorio", "prato"] or quem == null:  # um não faz o que o outro faz
		return &""
	var usa := &""
	for candidato: StringName in [quem.inventario.no(Inventario.CABECA), quem.inventario.no(Inventario.ARMADURA), quem.inventario.no(Inventario.CALCA), quem.mao(), quem.segunda()]:
		if usa == &"" and tipo(candidato) == qual:
			usa = candidato
	if usa == &"":
		for s: Variant in quem.inventario.slots:
			if s != null and tipo(s["id"]) == qual and (usa == &"" or _forca(s["id"]) > _forca(usa)):
				usa = s["id"]
	return usa if usa != id else &""

static func _forca(id: StringName) -> float:
	return Dados.item(id).get("dano", 0.0) + Dados.item(id).get("flecha", 0.0) + Dados.item(id).get("segura", 0.0) + Dados.item(id).get("defende", 0.0) + Fogo.ALCANCE.get(id, 0.0)

# 1 = melhor que o outro, -1 = pior, 0 = igual ou não dá pra comparar.
static func compara(n: Dictionary, outro: StringName) -> int:
	for o: Dictionary in numeros(outro) if outro != &"" and not n.has("so_diz") else []:
		if o["nome"] == n["nome"] and not is_equal_approx(o["valor"], n["valor"]) and o["valor"] != n["valor"]:
			return 1 if (n["valor"] < o["valor"]) == n["menor"] else -1
	return 0

# O que a comida faz, e como se come.
static func _da_comida(id: StringName) -> String:
	var cura: int = Status.COMIDA[String(id)].get("vida", 0)
	var faz := "Crua, faz mal: asse antes" if cura < 0 else "Cura %d%s, outro só em %d s" % [cura, " e tira o veneno" if Status.COMIDA[String(id)].has("tira") else " na hora", Status.COMIDA[String(id)]["espera"]] if cura > 0 else "Enche a fome"
	return faz + (". Na mão, toque pra usar" if Toque.usando else Teclas.dizer(". Na mão, {quebrar}"))

# A mesma, em até 48 letras, pra ficha do dedo: a `curta` do arquivo, ou a primeira frase.
static func curta(id: StringName) -> String:
	return Dados.item(id).get("curta", serve(id).get_slice(". ", 0))

# Pra que serve, numa frase: a da receita, ou a do que ele é.
static func serve(id: StringName) -> String:
	var item := Dados.item(id)
	if Maquina.queima(id) > 0:
		return "Queima na fornalha e no gerador" + ("" if id == &"madeira" else ", por %d madeiras" % int(Maquina.queima(id)))
	if item.has("food"):
		return _da_comida(id)
	if item.has("serve"):
		return item["serve"]
	if item.has("seed"):
		return "Plante num canteiro"
	for r: Dictionary in Dados.receitas():
		if r["saida"] == String(id) and r["desc"] != "":
			return r["desc"]
	return ""
