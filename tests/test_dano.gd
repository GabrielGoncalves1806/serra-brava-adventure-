extends RefCounted
# A régua do dano (tarefa L50): quantos golpes cada arma leva em cada bicho, e quantas pancadas a pessoa aguenta. Conta com a sequência de verdade.

const ESPADAS: Array[StringName] = [&"espada_cobre", &"espada_bronze", &"espada_ferro"]
const COMUNS := ["javali", "lobo", "goblin", "aranha", "sapo", "slime"]

func _golpes(arma: StringName, bicho: String) -> int:
	var lista: Array = Golpe.SEQUENCIA.get(Dados.item(arma).get("tool", ""), [Golpe.Jeito.PANCADA])
	var vida: float = Dados.const_("animais_vida")[bicho]
	var n := 0
	while vida > 0 and n < 999:
		vida -= Acoes.dano_em_bicho(arma) * (Golpe.FORTE if lista[n % lista.size()] == Golpe.Jeito.CIMA else 1.0)
		n += 1
	return n

func test_cada_espada_nova_mata_com_menos_golpes() -> bool:
	var certo := true
	for bicho: String in COMUNS + ["ogro"]:
		var veio := ESPADAS.map(func(e: StringName) -> int: return _golpes(e, bicho))
		if veio[0] <= veio[1] or veio[1] <= veio[2]:
			print(bicho, " cai em ", veio, " com cobre, bronze e ferro")
			certo = false
	return certo

func test_inimigo_comum_cai_em_3_a_6_com_a_arma_da_hora() -> bool:
	var certo := true
	for caso: Array in [["lobo", &"lanca"], ["javali", &"lanca"], ["lobo", &"espada_cobre"], ["javali", &"espada_cobre"], ["goblin", &"espada_cobre"], ["goblin", &"espada_bronze"],
		["aranha", &"lanca"], ["aranha", &"espada_cobre"], ["aranha", &"espada_bronze"], ["sapo", &"lanca"], ["sapo", &"espada_cobre"], ["sapo", &"espada_bronze"], ["slime", &"lanca"], ["slime", &"espada_cobre"]]:
		var n := _golpes(caso[1], caso[0])
		if n < 3 or n > 6:
			print(caso, " em ", n)
			certo = false
	return certo and COMUNS.all(func(b: String) -> bool: return _golpes(&"espada_ferro", b) >= 2)

# Ferramenta quebra o galho: sempre pior que a espada mais fraca, e nunca pior que a anterior dela. Machado bate mais que picareta.
func test_ferramenta_nao_empata_com_espada() -> bool:
	var certo := true
	for bicho: String in COMUNS:
		for tipo: String in ["machado", "picareta"]:
			var veio := range(1, 5).map(func(t: int) -> int: return _golpes(StringName(tipo + str(t)), bicho))
			for i in 4:
				if veio[i] <= _golpes(&"espada_cobre", bicho) or i > 0 and veio[i] > veio[i - 1]:
					print(tipo, " em ", bicho, ": ", veio)
					certo = false
			certo = certo and veio[3] < veio[0]
	for t in range(1, 5):
		certo = certo and Acoes.dano_em_bicho(StringName("machado%d" % t)) > Acoes.dano_em_bicho(StringName("picareta%d" % t))
	return certo

# Morcego é fraco e vem em trio: 3, 2 e 1 golpes de espada. O golem foge da régua: nele quem machuca é a picareta, cada uma mais que a anterior.
func test_morcego_e_golem_tem_regua_propria() -> bool:
	var certo := ESPADAS.map(func(e: StringName) -> int: return _golpes(e, "morcego")) == [3, 2, 1] and _golpes(&"lanca", "morcego") == 2
	var casca: Dictionary = Animal.ESPECIES["golem"]["casca"]
	var vida: float = Dados.const_("animais_vida")["golem"]
	var pic := range(1, 5).map(func(t: int) -> int: return ceili(vida / (Acoes.dano_em_bicho(StringName("picareta%d" % t)) * casca["pick"])))
	var espada: float = vida / (Acoes.dano_em_bicho(&"espada_ferro") * casca["resto"] * 1.17)
	if pic[0] > 36 or pic[3] < 20 or pic[0] <= pic[1] or pic[1] <= pic[2] or pic[2] <= pic[3] or espada < pic[0] * 4:
		print("golem cai em ", pic, " de picareta, e em ", espada, " da espada de ferro")
		certo = false
	return certo

# Sem espada, a primeira noite não pode ficar mais dura: o machado primitivo derruba um lobo em 6, como sempre.
func test_primeira_noite_com_o_que_se_tem() -> bool:
	return _golpes(&"machado1", "lobo") <= 6 and _golpes(&"lanca", "lobo") <= 3 and _golpes(&"", "coelho") <= 2 and _golpes(&"", "cervo") <= 3

func test_quantas_pancadas_a_pessoa_aguenta() -> bool:
	var certo := true
	for especie: String in Animal.ESPECIES:
		var dele: Dictionary = Animal.ESPECIES[especie]
		var golpes: Array = dele["golpes"].values() if dele.has("golpes") else [dele["golpe"]] if dele.has("golpe") else []
		for g: Dictionary in golpes:
			var aguenta := ceili(100.0 / g["dano"])
			if aguenta < (3 if dele.has("chefe") else 5 if especie == "golem" else 10):
				print(especie, " (", g["jeito"], ") derruba em ", aguenta)
				certo = false
	# a chifrada avisa mais que o bote: tem que doer mais
	return certo and Animal.ESPECIES["javali"]["golpe"]["dano"] > Animal.ESPECIES["lobo"]["golpe"]["dano"]

# A coluna da defesa (tarefa L103): cada armadura faz aguentar pelo menos uma pancada a mais de todo golpe, do lobo ao ogro, e sobra espaço em cima.
func test_cada_armadura_aguenta_mais_que_a_anterior() -> bool:
	var certo := true
	var golpes := {}
	for especie: String in Animal.ESPECIES:
		var dele: Dictionary = Animal.ESPECIES[especie]
		for g: Dictionary in dele["golpes"].values() if dele.has("golpes") else [dele["golpe"]] if dele.has("golpe") else []:
			golpes["%s %s" % [especie, g["jeito"]]] = g["dano"]
	for qual: String in golpes:
		var aguenta := []
		for id: StringName in [&"", &"armadura_couro", &"armadura_ferro", &"armadura_ogro", &"armadura_escama"]:
			aguenta.append(ceili(snappedf(100.0 / (golpes[qual] * (1.0 - Dados.item(id).get("defende", 0.0))), 0.001)))
		for i in 4:
			certo = certo and aguenta[i + 1] > aguenta[i]
		if not certo:
			print(qual, " derruba em ", aguenta, " sem nada, de couro, de ferro, de ogro e de escama")
			return false
		# o ogro continua perigoso pra quem veste a melhor
		if qual == "ogro porretada":
			certo = certo and aguenta == [3, 4, 5, 6, 8]
	return certo and Dados.item(&"armadura_escama")["defende"] <= 0.62
