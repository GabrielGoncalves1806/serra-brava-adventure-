extends RefCounted
# As doze peças (tarefa L152): onde cada uma entra, quanto segura, quanto custa, e a troca com o Shift.

const HOJE := {"couro": 0.2, "ferro": 0.35, "ogro": 0.5, "escama": 0.62}  # o que a inteira segurava
const LUGAR := {"capacete": Inventario.CABECA, "colete": Inventario.ARMADURA, "calca": Inventario.CALCA}
const CUSTAVA := {"couro": {"pele": 6}, "ferro": {"lingote_ferro": 8}, "ogro": {"couro_ogro": 4}, "escama": {"escama_dragao": 5, "lingote_ferro": 4}}

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _receita(id: StringName) -> Dictionary:
	for r: Dictionary in Dados.receitas():
		if r["saida"] == String(id):
			return r
	return {}

func _veste(inv: Inventario, ids: Array) -> void:
	for i: int in LUGAR.values():
		inv.slots[i] = null
	for id: StringName in ids:
		if id != &"":
			inv.slots[LUGAR[Armadura.peca(id)]] = {"id": id, "n": 1}

func test_cada_uma_so_entra_no_lugar_dela() -> bool:
	var ruins := []
	for qual: String in Armadura.CONJUNTOS:
		for id in Armadura.as_tres(qual):
			var inv := Inventario.do_jogador()
			for i in range(Inventario.CASACO, Inventario.CALCA + 1):
				if (Inventario.limite(i, id) == 1) != (i == LUGAR[Armadura.peca(id)]):
					ruins.append([id, i])
			inv.slots[9] = {"id": id, "n": 1}
			inv.trocar_de_fileira(9)
			if inv.no(LUGAR[Armadura.peca(id)]) != id or inv.slots[9] != null or Inventario.pilha(id) != 1:
				ruins.append(id)
	return _certo([ruins.is_empty()], ruins)

func test_o_conjunto_segura_o_que_a_inteira_segurava() -> bool:
	var certo := []
	var inv := Inventario.do_jogador()
	for qual: String in HOJE:
		_veste(inv, Armadura.as_tres(qual))
		certo.append_array([is_equal_approx(inv.defesa(), HOJE[qual]), inv.conjunto() == qual, inv.pecas_de(qual) == 3, is_equal_approx(Armadura.do_conjunto(qual), HOJE[qual])])
		# o colete vale mais que a calça, e a calça mais que o capacete
		var d := Armadura.as_tres(qual).map(func(id: StringName) -> float: return Dados.item(id)["defende"])
		certo.append(d[1] > d[2] and d[2] > d[0] and d[0] > 0.0)
	return _certo(certo)

func test_nenhuma_mistura_passa_da_de_escama() -> bool:
	var ruins := []
	var inv := Inventario.do_jogador()
	for a: String in Armadura.CONJUNTOS:
		for b: String in Armadura.CONJUNTOS:
			for c: String in Armadura.CONJUNTOS:
				_veste(inv, [StringName("capacete_" + a), StringName("colete_" + b), StringName("calca_" + c)])
				var soma: float = Dados.item("capacete_" + a)["defende"] + Dados.item("colete_" + b)["defende"] + Dados.item("calca_" + c)["defende"]
				if not is_equal_approx(inv.defesa(), soma) or inv.defesa() > 0.6201 or (inv.conjunto() == "") != (a != b or b != c):
					ruins.append([a, b, c, inv.defesa()])
	# nem com a inteira de antes por baixo de peça nova
	inv.slots[Inventario.ARMADURA] = {"id": &"armadura_escama", "n": 1}
	return _certo([ruins.is_empty(), is_equal_approx(inv.defesa(), 0.62), inv.pecas_de("escama") == 3], ruins)

# Só o colete já se sente na mordida do lobo; a peça guardada não segura nada.
func test_uma_peca_ja_se_sente() -> bool:
	var certo := []
	var inv := Inventario.do_jogador()
	var mordida: float = Animal.ESPECIES["lobo"]["golpe"]["dano"]
	for qual: String in Armadura.CONJUNTOS:
		_veste(inv, [StringName("colete_" + qual)])
		certo.append(ceili(100.0 / (mordida * (1.0 - inv.defesa()))) > ceili(100.0 / mordida))
	_veste(inv, [])
	inv.slots[8] = {"id": &"colete_escama", "n": 1}
	return _certo(certo + [inv.defesa() == 0.0, inv.conjunto() == "", inv.veste().is_empty()])

func test_cada_peca_tem_o_seu_preco() -> bool:
	var ruins := []
	for qual: String in CUSTAVA:
		for material: String in CUSTAVA[qual]:
			var soma := 0
			for id in Armadura.as_tres(qual):
				var custa := int(_receita(id).get("custo", {}).get(material, 0))
				soma += custa
				if custa < 1 or custa >= CUSTAVA[qual][material]:  # mais barata que a inteira
					ruins.append([id, material, custa])
			if soma < CUSTAVA[qual][material] or material != "escama_dragao" and soma == CUSTAVA[qual][material]:
				ruins.append([qual, material, soma])
		if not _receita(StringName("armadura_" + qual)).is_empty():
			ruins.append(qual + ": a inteira ainda se faz")
	# as escamas de uma vez só fecham o conjunto; um ogro dá pra duas peças
	var escamas: int = Armadura.as_tres("escama").reduce(func(n: int, id: StringName) -> int: return n + int(_receita(id)["custo"]["escama_dragao"]), 0)
	var de_um_ogro: int = Animal.ESPECIES["ogro"]["solta"]["couro_ogro"]
	var couros := Armadura.as_tres("ogro").map(func(id: StringName) -> int: return int(_receita(id)["custo"]["couro_ogro"]))
	return _certo([ruins.is_empty(), escamas == int(Dados.masmorra("gelada")["altar"]["raro"]["escama_dragao"]), couros[0] + couros[1] <= de_um_ogro, couros[1] + couros[2] > de_um_ogro], ruins)

func test_shift_troca_com_a_que_esta_no_lugar() -> bool:
	var inv := Inventario.do_jogador()
	_veste(inv, Armadura.as_tres("couro"))
	inv.slots[9] = {"id": &"capacete_ferro", "n": 1}
	inv.trocar_de_fileira(9)
	var certo := [inv.no(Inventario.CABECA) == &"capacete_ferro", inv.no(9) == &"capacete_couro", inv.no(Inventario.ARMADURA) == &"colete_couro"]
	inv.slots[10] = {"id": &"chapeu_de_pena", "n": 1}  # o chapéu e o capacete disputam a cabeça
	inv.trocar_de_fileira(10)
	certo.append(inv.no(Inventario.CABECA) == &"chapeu_de_pena" and inv.no(10) == &"capacete_ferro" and inv.usa(&"chapeu_de_pena"))
	inv.trocar_de_fileira(Inventario.CALCA)
	certo.append(inv.slots[Inventario.CALCA] == null and inv.contar(&"calca_couro") == 1)
	return _certo(certo, inv.slots)

# Ter uma não esconde as outras; a que ela já tem, vestida ou guardada, some da lista.
func test_so_a_que_ele_tem_sai_da_oficina() -> bool:
	var inv := Inventario.do_jogador()
	_veste(inv, [&"colete_ogro"])
	inv.slots[8] = {"id": &"calca_couro", "n": 1}
	var ruins := []
	for qual: String in Armadura.CONJUNTOS:
		for id in Armadura.as_tres(qual):
			if Craft.superada(_receita(id), inv) != (id in [&"colete_ogro", &"calca_couro"]):
				ruins.append(id)
	return _certo([ruins.is_empty()], ruins)

func test_vai_e_volta_no_save() -> bool:
	var inv := Inventario.do_jogador()
	_veste(inv, [&"capacete_couro", &"colete_ferro", &"calca_escama"])
	inv.slots[Inventario.BOTA] = {"id": &"bota_de_mola", "n": 1}
	var outro := Inventario.do_jogador()
	outro.carregar(JSON.parse_string(JSON.stringify(inv.salvar())), JSON.parse_string(JSON.stringify(inv.salvar_barra())))
	outro.carregar_corpo(JSON.parse_string(JSON.stringify(inv.salvar_lugares())))
	outro.carregar_bolso(JSON.parse_string(JSON.stringify(inv.salvar_bolso())))
	return _certo([outro.slots == inv.slots, outro.veste() == {"capacete": &"capacete_couro", "armadura": &"colete_ferro", "calca": &"calca_escama", "acessorio1": &"bota_de_mola"}], outro.slots)
