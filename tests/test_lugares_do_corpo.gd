extends RefCounted
# Cada acessório no seu lugar do corpo (tarefa O25), e a partida de quando cabia qualquer um em qualquer dos três.

const LUZES := [&"lampiao", &"lanterna_do_rei"]
const DO_CINTO := [&"ima_de_cobre", &"coracao_de_pedra", &"pe_de_coelho"]
const DELES := {
	&"bota_de_mola": [Inventario.BOTA], &"nadadeira": [Inventario.BOTA], &"capa_de_morcego": [Inventario.COSTAS], &"mochila_de_viajante": [Inventario.COSTAS], &"colar_de_presas": [Inventario.PESCOCO], &"chapeu_de_pena": [Inventario.CABECA],
	&"luva_de_arqueiro": [Inventario.LUVA], &"garra_de_escalada": [Inventario.LUVA], &"ima_de_cobre": Inventario.CINTO, &"coracao_de_pedra": Inventario.CINTO, &"pe_de_coelho": Inventario.CINTO}

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("falhou o item ", lista.find(false), " de ", lista, " ", extra)
	return not lista.has(false)

func _soma(inv: Inventario) -> Dictionary:
	var tudo := {}
	for s: Variant in inv.slots + [inv.preso]:
		if s != null:
			tudo[s["id"]] = tudo.get(s["id"], 0) + s["n"]
	return tudo

func _ida_e_volta(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))

# O que a versão de antes lia de `corpo`: sete lugares, na ordem, o que tiver.
func _como_antes(corpo: Array) -> Array:
	return range(7).map(func(i: int) -> StringName: return &"" if i >= corpo.size() or corpo[i] == null else StringName(corpo[i][0]))

func test_cada_um_so_entra_no_seu() -> bool:
	var inv := Inventario.do_jogador()
	var certo := [inv.slots.size() == 45, Inventario.ACESSORIOS.size() == 9]
	for id: String in Dados.itens:
		if Dados.item(StringName(id)).has("acessorio"):
			certo.append(DELES.has(StringName(id)))  # acessório novo tem que ter lugar
	for i in Inventario.ACESSORIOS + [Inventario.CALCA]:
		var entram := Dados.itens.keys().filter(func(id: String) -> bool: return Inventario.limite(i, StringName(id)) > 0)
		var quer := DELES.keys().filter(func(id: StringName) -> bool: return i in DELES[id]).map(func(id: StringName) -> String: return String(id))
		if i in Inventario.CINTO:
			quer.append_array(["lampiao", "lanterna_do_rei"])
		if i in [Inventario.CABECA, Inventario.CALCA]:  # e a peça da armadura
			quer.append_array(Armadura.CONJUNTOS.map(func(q: String) -> String: return ("capacete_" if i == Inventario.CABECA else "calca_") + q))
		entram.sort()
		quer.sort()
		if entram != quer:
			print("no lugar ", i, " entram ", entram, " e deviam ", quer)
		certo.append(entram == quer)
	for id: StringName in DELES:
		certo.append(Inventario.limite(Inventario.SEGUNDA, id) == 0 and Inventario.limite(Inventario.ARMADURA, id) == 0 and Inventario.limite(Inventario.CASACO, id) == 0)
	return _certo(certo)

func test_shift_veste_no_lugar_certo_e_troca_o_que_estava() -> bool:
	var certo := []
	for id: StringName in DELES:
		var inv := Inventario.do_jogador()
		inv.slots[9] = {"id": id, "n": 1}
		inv.trocar_de_fileira(9)
		certo.append(inv.no(DELES[id][0]) == id and inv.slots[9] == null and inv.usa(id))
		inv.trocar_de_fileira(DELES[id][0])
		certo.append(inv.contar(id) == 1 and not inv.usa(id))
	var inv := Inventario.do_jogador()
	inv.slots[Inventario.BOTA] = {"id": &"bota_de_mola", "n": 1}
	inv.slots[9] = {"id": &"nadadeira", "n": 1}
	inv.trocar_de_fileira(9)  # com outra no pé: trocam
	certo.append(inv.no(Inventario.BOTA) == &"nadadeira" and inv.no(9) == &"bota_de_mola")
	inv.slots[10] = {"id": &"nadadeira", "n": 1}
	inv.trocar_de_fileira(10)  # igual à que ela veste: vai pra barra, como qualquer item
	certo.append(inv.no(Inventario.BOTA) == &"nadadeira" and inv.no(0) == &"nadadeira")
	# o cinto enche na ordem, e a segunda luz não entra
	for id: StringName in [&"ima_de_cobre", &"lampiao", &"lanterna_do_rei", &"pe_de_coelho"]:
		inv.slots[12] = {"id": id, "n": 1}
		inv.trocar_de_fileira(12)
		inv.slots[12] = null
	certo.append(Inventario.CINTO.map(func(i: int) -> StringName: return inv.no(i)) == [&"ima_de_cobre", &"lampiao", &"pe_de_coelho"])
	certo.append(inv.luz_da_cintura() == &"lampiao" and inv.contar(&"lanterna_do_rei") == 1)
	return _certo(certo)

func test_o_que_aparece_no_corpo() -> bool:
	var inv := Inventario.do_jogador()
	inv.slots[Inventario.CINTO[2]] = {"id": &"lampiao", "n": 1}
	inv.slots[Inventario.CINTO[0]] = {"id": &"ima_de_cobre", "n": 1}
	inv.slots[Inventario.CABECA] = {"id": &"chapeu_de_pena", "n": 1}
	inv.slots[Inventario.LUVA] = {"id": &"garra_de_escalada", "n": 1}
	var veste := inv.veste()
	var acessorios := veste.keys().filter(func(l: String) -> bool: return l.begins_with("acessorio")).map(func(l: String) -> StringName: return veste[l])
	acessorios.sort()
	var quer := [&"chapeu_de_pena", &"garra_de_escalada", &"ima_de_cobre"]
	quer.sort()
	return _certo([veste.get("cintura") == &"lampiao", acessorios == quer, veste.size() == 4, inv.na_mao() == &"garra_de_escalada"], veste)

# Todos os trios que a versão de antes deixava vestir, com repetido e tudo, com lampião e sem, com a mochila vazia e cheia.
func test_partida_de_antes_com_tres_quaisquer() -> bool:
	var certo := []
	var ids := DELES.keys()
	for a in ids.size():
		for b in ids.size():
			for c in ids.size():
				for cheia: bool in [false, true]:
					var trio := [ids[a], ids[b], ids[c]]
					var inv := Inventario.do_jogador()
					var lista := range(24).map(func(_i: int) -> Variant: return ["terra", 99] if cheia else null)
					inv.carregar(lista, [["terra", 99], ["terra", 99]] if cheia else [])
					var sairam := inv.carregar_corpo(_ida_e_volta([["casaco", 1], ["tocha", 4], ["lampiao", 1] if (a + b) % 2 == 0 else null, ["armadura_couro", 1]] + trio.map(func(id: StringName) -> Array: return [String(id), 1])))
					var soma := _soma(inv)
					var bom: bool = inv.no(Inventario.CASACO) == &"casaco" and inv.slots[Inventario.SEGUNDA] == {"id": &"tocha", "n": 4} and inv.no(Inventario.ARMADURA) == &"armadura_couro" and (inv.luz_da_cintura() == &"lampiao") == ((a + b) % 2 == 0)
					var fora := 0  # quem não ficou num lugar seu
					for id: StringName in trio:
						bom = bom and soma.get(id, 0) == trio.count(id)
					for id: StringName in DELES:
						var no_seu: int = DELES[id].filter(func(i: int) -> bool: return inv.no(i) == id).size()
						bom = bom and no_seu <= 1
						if trio.has(id):
							fora += trio.count(id) - no_seu
							var disputam := trio.any(func(outro: StringName) -> bool: return outro != id and DELES[outro] == DELES[id] and DELES[id].size() == 1)
							var cinto_cheio: bool = id in DO_CINTO and (a + b) % 2 == 0 and DO_CINTO.all(func(outro: StringName) -> bool: return trio.has(outro))  # os três e a luz: são quatro
							bom = bom and (no_seu == 1 or disputam or cinto_cheio)
					bom = bom and sairam.size() == (0 if cheia else fora) and (not cheia or soma[&"terra"] == 99 * 26)
					# e gravar e abrir de novo não mexe em mais nada
					var outra := Inventario.do_jogador()
					outra.carregar(_ida_e_volta(inv.salvar()), _ida_e_volta(inv.salvar_barra()))
					bom = bom and outra.carregar_corpo(_ida_e_volta(inv.salvar_lugares())).is_empty() and outra.slots == inv.slots
					if not bom:
						print(trio, " com a mochila ", "cheia" if cheia else "vazia", ": ", inv.slots.slice(26), ", saíram ", sairam)
						return false
	return _certo(certo)

# O que ficou sem lugar por causa da mochila cheia vai pra ela quando abre com espaço.
func test_o_hospede_sai_quando_da() -> bool:
	var inv := Inventario.do_jogador()
	inv.carregar(range(24).map(func(_i: int) -> Array: return ["terra", 99]), [["terra", 99], ["terra", 99]])
	inv.carregar_corpo([null, null, null, null, ["bota_de_mola", 1], ["nadadeira", 1], null])
	var certo := [inv.no(Inventario.BOTA) == &"bota_de_mola", _soma(inv).get(&"nadadeira") == 1, inv.contar(&"nadadeira") == 0]
	var lista := inv.salvar()
	lista[10] = null
	var outra := Inventario.do_jogador()
	outra.carregar(lista, inv.salvar_barra())
	certo.append(outra.carregar_corpo(inv.salvar_lugares()) == ([&"nadadeira"] as Array[StringName]) and outra.contar(&"nadadeira") == 1 and _soma(outra)[&"bota_de_mola"] == 1)
	return _certo(certo)

# A versão de antes (027674a) abre: a luz na cintura, que lá só recebe luz, e acessório só nos três de acessório.
func test_a_versao_de_antes_ainda_entende() -> bool:
	var certo := []
	var inv := Inventario.do_jogador()
	for par: Array in [[Inventario.CASACO, &"casaco"], [Inventario.SEGUNDA, &"escudo_ferro"], [Inventario.ARMADURA, &"armadura_ferro"], [Inventario.CINTO[0], &"pe_de_coelho"], [Inventario.CINTO[1], &"ima_de_cobre"], [Inventario.CINTO[2], &"lanterna_do_rei"],
			[Inventario.BOTA, &"nadadeira"], [Inventario.COSTAS, &"capa_de_morcego"], [Inventario.PESCOCO, &"colar_de_presas"], [Inventario.CABECA, &"chapeu_de_pena"], [Inventario.LUVA, &"garra_de_escalada"]]:
		inv.slots[par[0]] = {"id": par[1], "n": 1}
	var corpo: Array = _ida_e_volta(inv.salvar_corpo())
	certo.append(_como_antes(corpo) == [&"casaco", &"escudo_ferro", &"lanterna_do_rei", &"armadura_ferro", &"nadadeira", &"capa_de_morcego", &"colar_de_presas"] and corpo.size() == 7)
	# só coisa do cinto, da cabeça e da mão: aparecem lá nos três
	for i: int in [Inventario.CINTO[2], Inventario.BOTA, Inventario.COSTAS, Inventario.PESCOCO, Inventario.CINTO[1]]:
		inv.slots[i] = null
	corpo = _ida_e_volta(inv.salvar_corpo())
	var tres := _como_antes(corpo).slice(4)
	tres.sort()
	var quer := [&"chapeu_de_pena", &"garra_de_escalada", &"pe_de_coelho"]
	quer.sort()
	certo.append(_como_antes(corpo)[2] == &"" and tres == quer)
	# sem nada além do que já existia, a lista é a de sempre
	inv = Inventario.do_jogador()
	inv.slots[Inventario.CASACO] = {"id": &"casaco", "n": 1}
	inv.slots[Inventario.CINTURA] = {"id": &"lampiao", "n": 1}
	certo.append(inv.salvar_corpo() == [["casaco", 1], null, ["lampiao", 1]] and inv.salvar_lugares() == inv.salvar_corpo())
	return _certo(certo, corpo)

func test_no_jogo_grava_abre_ilumina_e_desmaia() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	var j := p.jogador
	for k in 3:
		await Engine.get_main_loop().process_frame
	j.inventario.slots[Inventario.CINTO[0]] = {"id": &"coracao_de_pedra", "n": 1}
	Eventos.inventario_mudou.emit()
	var certo := [not j.lampiao.tem(), not j.boneco.cinto.visible]  # o que não é luz não acende
	for par: Array in [[Inventario.CINTO[2], &"lampiao"], [Inventario.CABECA, &"chapeu_de_pena"], [Inventario.LUVA, &"garra_de_escalada"], [Inventario.BOTA, &"nadadeira"]]:
		j.inventario.slots[par[0]] = {"id": par[1], "n": 1}
	j.inventario.slots[4] = {"id": &"madeira", "n": 10}
	Eventos.inventario_mudou.emit()
	for k in 3:
		await Engine.get_main_loop().process_frame
	certo.append_array([j.lampiao.tem(), j.boneco.cinto.visible, j.boneco.enfeites.a_vista().size() == 4, j.lampiao.alumia])
	var antes := j.inventario.slots.duplicate(true)
	var d: Dictionary = _ida_e_volta(j.salvar())
	certo.append(d.has("lugares") and _como_antes(d["corpo"])[2] == &"lampiao")
	j.inventario.carregar([])
	j.carregar(d)
	certo.append(j.inventario.slots == antes)
	d.erase("lugares")  # jogou na versão de antes, que só grava o que conhece: volta sem o que não coube lá, e sem embaralhar
	j.carregar(d)
	certo.append(j.inventario.luz_da_cintura() == &"lampiao" and j.inventario.no(Inventario.BOTA) == &"nadadeira" and j.inventario.contar(&"nadadeira") == 0)
	j.inventario.slots = antes.duplicate(true)
	j.renascer()
	certo.append(j.inventario.no(Inventario.CABECA) == &"chapeu_de_pena" and j.inventario.no(Inventario.CINTO[2]) == &"lampiao" and Jogo.caidos.lista[0]._boneco.enfeites.a_vista().size() == 4)
	p.free()
	Jogo.pausar(false)
	return _certo(certo)
