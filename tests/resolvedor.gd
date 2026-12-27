extends RefCounted
# Joga uma planta de dungeon sem saber como ela foi feita: anda pelas portas que consegue abrir, só com as chaves que já achou, em todas as ordens que existem.

# {presa: numa ordem qualquer a pessoa fica sem ter o que abrir, estados: quantas situações diferentes existem, chega: salas que dá pra pisar com tudo aberto}
static func jogar(p: Planta) -> Dictionary:
	var vistos := {}
	var fila: Array = [{}]  # as portas de chave já abertas, em cada situação
	var presa := false
	var chega := 0
	while not fila.is_empty():
		var abertas: Dictionary = fila.pop_back()
		var nome := str(_em_ordem(abertas.keys()))
		if vistos.has(nome):
			continue
		vistos[nome] = true
		var pisa := onde_pisa(p, abertas)
		chega = maxi(chega, pisa.size())
		var na_mao := 0
		for k: int in abertas:
			na_mao -= p.portas[k].custa
		var mestra := false
		for s: int in pisa:
			na_mao += 1 if p.salas[s].guarda == "chave" else 0
			mestra = mestra or p.salas[s].guarda == "mestra"
		if na_mao < 0:
			presa = true  # abriu porta sem ter chave: a conta deste teste está errada
		var pode := false
		for k in p.portas.size():
			if na_mao >= p.portas[k].custa and p.portas[k].liga == Planta.Liga.CHAVE and not abertas.has(k) and (pisa.has(p.portas[k].de) or pisa.has(p.portas[k].ate)):
				pode = true
				var mais := abertas.duplicate()
				mais[k] = true
				fila.append(mais)
		if not pode and not mestra:
			presa = true
	return {"presa": presa, "estados": vistos.size(), "chega": chega}

static func _em_ordem(lista: Array) -> Array:
	lista.sort()
	return lista

# Até onde se vai da entrada. O atalho só se abre por dentro, e a porta grande fica pro fim.
static func onde_pisa(p: Planta, abertas: Dictionary) -> Dictionary:
	var pisa := {Planta.ENTRADA: true}
	var andou := true
	while andou:
		andou = false
		for k in p.portas.size():
			var porta := p.portas[k]
			for par: Array in [[porta.de, porta.ate], [porta.ate, porta.de]]:
				if not pisa.has(par[0]) or pisa.has(par[1]):
					continue
				if porta.liga == Planta.Liga.ABERTA or porta.liga == Planta.Liga.CHAVE and abertas.has(k) or porta.liga == Planta.Liga.ATALHO and par[0] == porta.de:
					pisa[par[1]] = true
					andou = true
	return pisa
