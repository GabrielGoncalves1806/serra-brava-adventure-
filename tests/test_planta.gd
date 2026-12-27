extends RefCounted
# Toda dungeon sorteada na grade se termina (tarefa W10): em centenas de sementes, com as chaves gastas em qualquer ordem. As desenhadas à mão estão em test_planta_desenhada.

const Resolvedor := preload("res://tests/resolvedor.gd")
const SEMENTES := 700

func _todas(quantas := SEMENTES) -> Array:
	var lista := []
	for id: String in Dados.masmorras():
		if not Dados.masmorra(id).has("largo"):  # a escrita à mão e a que cresce têm os testes delas
			continue
		for s in quantas:
			lista.append([id, s * 37 + 1, Planta.gerar(id, s * 37 + 1)])
	return lista

func test_da_pra_terminar_em_qualquer_ordem() -> bool:
	var escolheu := 0
	for t: Array in _todas():
		if t[2] == null:
			push_error("%s, semente %d: não achou planta" % [t[0], t[1]])
			return false
		var deu := Resolvedor.jogar(t[2])
		if deu["presa"] or deu["chega"] != t[2].salas.size() - 1:
			push_error("%s, semente %d: %s" % [t[0], t[1], deu])
			return false
		escolheu += 1 if deu["estados"] > t[2].portas.filter(func(p: Planta.Vao) -> bool: return p.liga == Planta.Liga.CHAVE).size() + 1 else 0
	return escolheu > SEMENTES / 5  # e em muitas há mesmo uma ordem pra escolher

func test_uma_chave_pra_cada_porta_e_so_uma_mestra() -> bool:
	for t: Array in _todas():
		var p: Planta = t[2]
		var guarda := p.salas.map(func(s: Planta.Sala) -> String: return s.guarda)
		var ligas := p.portas.map(func(d: Planta.Vao) -> int: return d.liga)
		if guarda.count("chave") != int(Dados.masmorra(t[0])["chaves"]) or guarda.count("chave") != ligas.count(Planta.Liga.CHAVE):
			return false
		if guarda.count("mestra") != 1 or ligas.count(Planta.Liga.MESTRA) != 1:
			return false
		var do_chefe := p.portas_de(Planta.CHEFE)
		if do_chefe.size() != 1 or p.portas[do_chefe[0]].liga != Planta.Liga.MESTRA or p.portas[do_chefe[0]].de != Planta.CENTRO:
			return false
		if p.passos(Planta.ENTRADA, Planta.CENTRO) != 1:  # a porta grande à vista desde cedo
			return false
	return true

# Sala em cima de sala, ou porta que dá na parede, seria um buraco que o resolvedor não vê.
func test_as_salas_se_encostam_e_nao_se_cobrem() -> bool:
	for t: Array in _todas():
		var p: Planta = t[2]
		var dona := {}
		for k in p.salas.size():
			for x in p.salas[k].lado:
				for z in p.salas[k].lado:
					var casa := p.salas[k].casa + Vector2i(x, z)
					if dona.has(casa) or casa == p.escada or casa == p.escada + Vector2i(0, 1):
						return false
					dona[casa] = k
		for d in p.portas:
			var de := Vector2i(((d.meio - d.lado) / 2.0).floor())
			var ate := Vector2i(((d.meio + d.lado) / 2.0).floor())
			if dona.get(de) != d.de or dona.get(ate) != d.ate or absi(d.lado.x) + absi(d.lado.y) != 1:
				return false
		if dona.get(p.escada + Vector2i(0, -1)) != Planta.ENTRADA:
			return false
		var largo := int(Dados.masmorra(t[0])["largo"])
		var xis := dona.keys().map(func(c: Vector2i) -> int: return c.x)
		if xis.max() - xis.min() >= largo:
			return false
	return true

# Quem foi longe buscar a mestra volta por um atalho, que não deixa ninguém entrar por fora.
func test_a_mestra_fica_longe_e_tem_atalho_de_volta() -> bool:
	for t: Array in _todas():
		var p: Planta = t[2]
		var mestra := p.salas.find_custom(func(s: Planta.Sala) -> bool: return s.guarda == "mestra")
		var atalhos := p.portas.filter(func(d: Planta.Vao) -> bool: return d.liga == Planta.Liga.ATALHO)
		var longe := p.passos(mestra, Planta.CENTRO)
		if atalhos.size() != 1 or longe < int(Dados.masmorra(t[0])["longe"]):
			return false
		var a: Planta.Vao = atalhos[0]
		if p.salas[a.de].galho != p.salas[mestra].galho or p.salas[a.ate].galho != 0 or a.ate == Planta.CHEFE:
			return false
		if p.passos(mestra, a.de) + 1 + p.passos(a.ate, Planta.CENTRO) > longe - 2:
			return false
	return true

func test_cada_sala_tem_o_seu_recheio() -> bool:
	var tipos := {}
	for t: Array in _todas(200):
		var receita: Dictionary = Dados.masmorra(t[0])
		for s: Planta.Sala in t[2].salas:
			tipos[s.tipo] = true
			var d: Array = Dados.salas().filter(func(x: Dictionary) -> bool: return x["nome"] == s.desenho)
			if d.size() != 1 or d[0]["tipo"] != s.tipo:
				return false
			if s.guarda != "" and not s.tipo in receita["guarda"][s.guarda]:
				return false
			if (s.tipo == "luta") == s.inimigos.is_empty() or (s.tipo == "tesouro") != (s.bau >= 0):
				return false
	return tipos.keys().size() == 7

# As letras da grade: todo desenho é quadrado, deixa livre o meio de cada lado, onde pode ter porta, e tem o que o tipo dele pede.
func test_o_desenho_das_salas() -> bool:
	for d: Dictionary in Dados.salas():
		if d.get("solta", false):  # de forma livre: quem confere é confere_planta.gd
			continue
		var linhas: Array = d["desenho"]
		var n := linhas.size()
		if not n in [11, 25] or linhas.any(func(l: String) -> bool: return l.length() != n):
			push_error(d["nome"])
			return false
		var portas := [5] if n == 11 else [5, 19, 12]
		for m: int in portas:
			for k in range(-1, 2):
				if linhas[0][m + k] != "." or linhas[n - 1][m + k] != "." or linhas[m + k][0] != "." or linhas[m + k][n - 1] != ".":
					push_error(d["nome"])
					return false
		var tudo := "".join(PackedStringArray(linhas))
		var pede: String = {"luta": "iC", "enigma": "C", "tesouro": "B", "chefe": "XL"}.get(d["tipo"], "")
		for letra in pede:
			if not tudo.contains(letra):
				push_error("%s: falta %s" % [d["nome"], letra])
				return false
		if d["tipo"] == "enigma" and not ["A", "a", "K"].any(func(l: String) -> bool: return tudo.contains(l)):
			push_error("%s: enigma sem nada pra mexer" % d["nome"])
			return false
		if tudo.count("T") > (2 if n == 11 else 4) or tudo.count("C") > 1 or tudo.count("B") > 1 or d["tipo"] == "luta" and tudo.count("i") < 3:
			push_error(d["nome"])
			return false
	return true

func test_mesma_semente_mesma_planta() -> bool:
	var vistas := {}
	for t: Array in _todas(200):
		var de_novo := Planta.gerar(t[0], t[1])
		if str(de_novo.salvar()) != str(t[2].salvar()):
			return false
		vistas[str(de_novo.salvar())] = true
		if str(Planta.gerar(t[0], t[1], 1).salvar()) == str(de_novo.salvar()):
			return false
	return vistas.size() > 150

func test_vai_e_volta_no_save() -> bool:
	for t: Array in _todas(200):
		var volta := Planta.ler(JSON.parse_string(JSON.stringify(t[2].salvar())))
		if str(volta.salvar()) != str(t[2].salvar()) or volta._casas != t[2]._casas:
			return false
	return true
