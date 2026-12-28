extends RefCounted
# A conta do triturador (tarefa A26): a chance, o sorteio, o que entra e o que sai.

const ORES := {&"cobre": &"cobre_triturado", &"estanho": &"estanho_triturado", &"ferro": &"ferro_triturado"}

func _certo(nome: String, valor: bool, veio: Variant = "") -> bool:
	if not valor:
		print("   ", nome, ": ", veio)
	return valor

func _rede(gera: int, usa: int) -> Rede:
	var r := Rede.new()
	r.gera = gera
	r.usa = usa
	return r

func _novo(semente := 7) -> Triturador:
	var t := Triturador.new()
	t.sorte.seed = semente
	return t

func test_a_chance_vem_do_que_sobra() -> bool:
	var certo := _certo("sem rede", Triturador.chance_com(null) == 0.25)
	for caso: Array in [[4, 4, 0.25], [5, 4, 0.3125], [6, 4, 0.375], [7, 4, 0.4375], [8, 4, 0.5], [20, 4, 0.5], [4, 9, 0.25], [0, 4, 0.25]]:
		certo = _certo("gera %d, usa %d" % [caso[0], caso[1]], is_equal_approx(Triturador.chance_com(_rede(caso[0], caso[1])), caso[2]), Triturador.chance_com(_rede(caso[0], caso[1]))) and certo
	return certo

# Mil minérios em cada ponta: nada some, nada aparece do nada, e o dobro sai na conta escrita (três desvios de folga).
func test_mil_minerios_em_cada_ponta() -> bool:
	var certo := true
	for chance: float in [0.25, 0.5]:
		var t := _novo()
		t.chance = chance
		var entrou := 0
		var saiu := 0
		var dobros := 0
		while entrou < 1000 or not t.entrada.is_empty():
			if entrou < 1000 and t.inserir(&"ferro", 1) == 0:
				entrou += 1
			t.processar(0.25, true)
			if t.terminou:
				dobros += int(t.dobrou)
			saiu += t.tirar(&"ferro_triturado", 99)
		var sai: float = 3.0 * sqrt(1000.0 * chance * (1.0 - chance))
		certo = _certo("soma em %s" % chance, saiu == 1000 + dobros, [saiu, dobros]) and certo
		certo = _certo("dobro em %s" % chance, absf(dobros - 1000.0 * chance) <= sai, dobros) and certo
	return certo

# O que se vê é o sorteio: o ponteiro para dentro da fatia quando sai em dobro, e só aí.
func test_o_ponteiro_para_onde_a_sorte_caiu() -> bool:
	var certo := true
	var t := _novo(3)
	t.chance = 0.4
	var pontos := {}
	for i in 60:
		t.inserir(&"cobre", 1)
		var antes := t.ponteiro()
		var andou := 0.0
		var ultimo := antes
		while not t.terminou:
			t.processar(0.05, true)
			andou += fposmod(t.ponteiro() - ultimo, 1.0)
			ultimo = t.ponteiro()
		certo = _certo("volta %d" % i, (t.ponteiro() < t.chance) == t.dobrou and andou > 2.0, [t.ponteiro(), t.dobrou, andou]) and certo
		pontos[snappedf(t.ponteiro(), 0.1)] = true
		t.tirar(&"cobre_triturado", 9)
		t.processar(0.0, true)
	return _certo("cai em todo canto", pontos.size() >= 8, pontos) and certo

func test_so_entra_minerio_e_o_triturado_nao_volta() -> bool:
	var t := _novo()
	var certo := true
	for id: String in Dados.itens:
		certo = _certo(id, t.aceita(StringName(id)) == ORES.has(StringName(id))) and certo
	certo = _certo("sem nada", "minério" in t.motivo(true).to_lower() and "energia" in t.motivo(false), t.motivo(true)) and certo
	for id: StringName in ORES:
		t = _novo()
		t.chance = 0.0
		t.inserir(id, 1)
		for i in 60:
			t.processar(0.1, true)
		certo = _certo(id, t.conteudo() == {ORES[id]: 1} and t.proximo() == ORES[id], t.conteudo()) and certo
	return certo

func test_funde_como_o_minerio() -> bool:
	var certo := true
	for forno: String in Maquina.FORNALHAS:
		for id: StringName in ORES:
			var feito := []
			for qual: StringName in [id, ORES[id]]:
				var m := Maquina.new(forno)
				m.inserir(qual, 2, &"entra")
				m.inserir(&"carvao", 1, &"fogo")
				var s := 0.0
				while m.saida.is_empty() and s < 20.0:
					m.processar(0.1, true)
					s += 0.1
				feito.append([m.saida.duplicate(), snappedf(s, 0.1)])
			certo = _certo("%s na %s" % [id, forno], feito[0] == feito[1] and feito[0][0] == {StringName("lingote_" + id): 1}, feito) and certo
	return certo

# O número que o save guarda é o de antes das receitas novas: quem fechou no meio de um lingote abre nele.
func test_a_fornalha_de_antes_continua_o_que_fazia() -> bool:
	var certo := true
	var antes := [[{&"lingote_cobre": 2, &"lingote_estanho": 1}, &"bronze"], [{&"estanho": 2}, &"lingote_estanho"], [{&"ferro": 2}, &"lingote_ferro"], [{&"cobre": 2}, &"lingote_cobre"],
		[{&"barro": 1}, &"tijolo_barro"], [{&"pedra": 1}, &"vidro"], [{&"madeira": 2}, &"carvao"]]
	for i in antes.size():
		var m := Maquina.new("fornalha_eletrica")
		m.carregar({"entrada": antes[i][0], "saida": {}, "fazendo": i, "andou": 1.5})
		certo = _certo("abre %d" % i, m.fazendo() == antes[i][1] and is_equal_approx(m.feito(), 0.75) and int(m.salvar()["fazendo"]) == i, [m.fazendo(), m.feito(), m.salvar()]) and certo
	var nova := Maquina.new("fornalha")
	nova.inserir(&"ferro_triturado", 2)
	nova.inserir(&"carvao", 1)
	nova.processar(1.0, true)
	var volta := Maquina.new("fornalha")
	volta.carregar(JSON.parse_string(JSON.stringify(nova.salvar())))
	return _certo("a nova também", volta.feito() == nova.feito() and volta.feito() > 0.2 and volta.fazendo() == &"lingote_ferro", volta.salvar()) and certo

func test_o_save_guarda_a_sorte_de_agora() -> bool:
	var certo := true
	for semente in 12:
		var t := _novo(semente)
		t.chance = 0.5
		t.inserir(&"ferro", 3)
		t.processar(0.6, true)
		var outro := _novo(semente + 100)
		outro.carregar(JSON.parse_string(JSON.stringify(t.salvar())))
		outro.chance = 0.5
		certo = _certo("no mesmo ponto", is_equal_approx(outro.ponteiro(), t.ponteiro()) and outro.entrada == {&"ferro": 3}, [outro.ponteiro(), t.ponteiro()]) and certo
		for m: Triturador in [t, outro]:
			while not m.terminou:
				m.processar(0.1, true)
		certo = _certo("a mesma sorte", t.dobrou == outro.dobrou and t.saida == outro.saida, [t.saida, outro.saida]) and certo
	return certo

func test_cheio_espera_sem_passar_da_conta() -> bool:
	var t := _novo()
	t.chance = 1.0
	t.inserir(&"cobre", 30)
	for i in 3000:
		t.processar(0.1, true)
	var certo := _certo("parou", t.saida == {&"cobre_triturado": Maquina.CABE_PRONTO} and t.entrada == {&"cobre": 10} and "cheia" in t.motivo(true), [t.conteudo(), t.motivo(true)])
	t.tirar(&"cobre_triturado", 1)
	t.processar(5.0, true)
	return _certo("falta lugar pra dois", t.saida[&"cobre_triturado"] == Maquina.CABE_PRONTO - 1, t.saida) and certo

func test_o_preco_e_o_do_dono() -> bool:
	var r: Array = Dados.receitas().filter(func(x: Dictionary) -> bool: return x["saida"] == "triturador")
	return _certo("receita", r.size() == 1 and r[0]["estacao"] == "workshop" and r[0]["custo"] == {"lingote_ferro": 6.0, "engrenagem": 4.0, "motor": 2.0, "coracao_golem": 1.0}, r)
