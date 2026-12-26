extends RefCounted
# A régua do dano (tarefa L50): quantos golpes cada arma leva em cada bicho, e quantas pancadas a pessoa aguenta. Conta com a sequência de verdade.

const ESPADAS: Array[StringName] = [&"espada_cobre", &"espada_bronze", &"espada_ferro"]
const COMUNS := ["javali", "lobo", "goblin"]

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
	for caso: Array in [["lobo", &"lanca"], ["javali", &"lanca"], ["lobo", &"espada_cobre"], ["javali", &"espada_cobre"], ["goblin", &"espada_cobre"], ["goblin", &"espada_bronze"]]:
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
			if aguenta < (3 if dele.has("chefe") else 10):
				print(especie, " (", g["jeito"], ") derruba em ", aguenta)
				certo = false
	# a chifrada avisa mais que o bote: tem que doer mais
	return certo and Animal.ESPECIES["javali"]["golpe"]["dano"] > Animal.ESPECIES["lobo"]["golpe"]["dano"]

func test_a_mochila_diz_quanto_a_arma_tira() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var certo := true
	for caso: Array in [[&"espada_cobre", "Dano em bicho: 4"], [&"machado4", "Dano em bicho: 3,5"], [&"pedra", ""], [&"escudo_ferro", ""]]:
		p.mochila._descrever(caso[0])
		var texto: String = p.mochila._dica.text
		if (caso[1] != "" and not texto.contains(caso[1])) or (caso[1] == "" and texto.contains("Dano")):
			print(caso[0], ": ", texto)
			certo = false
	p.free()
	return certo
