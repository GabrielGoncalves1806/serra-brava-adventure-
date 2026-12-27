extends RefCounted
# A geleira do dragão (tarefas L129, L130 e L136): a planta com a forma do mapa aprovado, as chaves na ordem, e a ponte por cima do poço, de onde se vê a chave mestra e não se cai.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const QUAL := "gelada"
# O que se alcança com 0, 1 e 2 portas de chave abertas, contando que a primeira é a do salão.
const DE_CADA_CHAVE := [["entrada", "corredor", "salão", "lago", "pata do salão"], ["costelas", "espelhos"], ["descida", "poço", "antessala", "pata da descida"]]

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _nomes() -> Array:
	return Dados.planta(QUAL)["salas"].map(func(s: Dictionary) -> String: return s["nome"])

# As salas que se pisa com estas portas de chave abertas, sem a mestra. O atalho só se abre por dentro.
func _pisa(p: Planta, abertas: Array) -> Array:
	var pisa := [Planta.ENTRADA]
	for vez in p.salas.size():
		for k in p.portas.size():
			var v := p.portas[k]
			for par: Array in [[v.de, v.ate], [v.ate, v.de]]:
				if pisa.has(par[0]) and not pisa.has(par[1]) and (v.liga == Planta.Liga.ABERTA or abertas.has(k) or v.liga == Planta.Liga.ATALHO and par[0] == v.de):
					pisa.append(par[1])
	return pisa

func test_nenhuma_chave_pula_um_pedaco() -> bool:
	var p := Planta.gerar(QUAL, 5)
	var nomes := _nomes()
	var chaves := range(p.portas.size()).filter(func(k: int) -> bool: return p.portas[k].liga == Planta.Liga.CHAVE)
	var certo := [chaves.size() == 2, p.salas.size() == 12]
	var espera := []
	for n in 3:
		espera += DE_CADA_CHAVE[n]
		var pisa := _pisa(p, chaves.slice(0, n)).map(func(k: int) -> String: return nomes[k])
		certo.append(pisa.size() == espera.size() and espera.all(func(q: String) -> bool: return pisa.has(q)))
		# e a chave da próxima porta está no que já se pisa: uma na parte do salão, uma na das costelas, a mestra no poço
		var guardam := _pisa(p, chaves.slice(0, n)).filter(func(k: int) -> bool: return p.salas[k].guarda != "")
		certo.append(guardam.size() == n + 1)
	# com a chave errada na mão não se passa por outro lado
	certo.append(_pisa(p, [chaves[1]]).size() == DE_CADA_CHAVE[0].size())
	return _deu(certo)

# Onde o corpo cabe, de pé, sem pisar.
func _livre(c: Vector3i) -> bool:
	return not t.mundo.barra(c) and not t.mundo.barra(c + Vector3i.UP)

# Do corredor inteiro, andando ou no meio de um pulo, pros oito lados: em lugar nenhum se passa pra cima do poço.
func test_da_ponte_ninguem_cai() -> bool:
	var certo := []
	for giro in 4:
		var d := t.montar(5, giro, {}, QUAL)
		var corredor := _nomes().find("corredor")
		var poco := _nomes().find("poço")
		var de := t.dentro(corredor)
		var visto := {de: true}
		var fila: Array[Vector3i] = [de]
		var caiu := 0
		var na_ponte := 0
		while not fila.is_empty():
			var c: Vector3i = fila.pop_back()
			for x in range(-1, 2):
				for z in range(-1, 2):
					for y in [de.y, de.y + 1]:
						var n := Vector3i(c.x + x, y, c.z + z)
						if visto.has(n) or not _livre(n) or d.sala_em(Trilha.meio(n)) not in [corredor, poco]:
							continue
						visto[n] = true
						fila.append(n)
						if y == de.y:
							caiu += int(not t.mundo.barra(n + Vector3i.DOWN))
							na_ponte += int(d.sala_em(Trilha.meio(n) + Vector3.DOWN * 5.0) == poco)
		certo.append_array([caiu == 0, na_ponte >= 12, visto.size() > 200])
		t.limpar()
	return _deu(certo)

# De verdade, com o corpo: do meio da ponte ele corre e pula pros dezesseis lados.
func test_o_robo_que_se_joga() -> bool:
	var d := t.montar(5, 1, {}, QUAL)
	var poco := _nomes().find("poço")
	var corredor := _nomes().find("corredor")
	var ponte: Array[Vector3i] = []
	var chao := Trilha.chao(t.mundo, t.dentro(corredor), 400, 4000)
	for c: Vector3i in chao:
		if d.sala_em(Trilha.meio(c)) == corredor and d.sala_em(Trilha.meio(c) + Vector3.DOWN * 5.0) == poco:
			ponte.append(c)
	var certo := [ponte.size() >= 12]
	var corpo := t.j.corpo
	for k in 48:
		var de := Trilha.meio(ponte[k * ponte.size() / 48])
		t.j._pular_pra(de)
		var pra := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 16.0) * 6.0
		for passo in 90:
			corpo.pular()
			corpo.mover(pra, Dungeon.DT)
		certo.append(corpo.position.y > de.y - 0.6)
	t.limpar()
	return _deu([not certo.has(false)], "%d de %d caíram" % [certo.count(false), certo.size()])

# Da ponte já se vê a chave mestra lá embaixo.
func test_da_ponte_se_ve_a_mestra() -> bool:
	var d := t.montar(5, 0, {}, QUAL)
	var poco := _nomes().find("poço")
	var corredor := _nomes().find("corredor")
	var chave: Vector3i = d.pecas.filter(func(p: Dictionary) -> bool: return p["sala"] == poco and p["o_que"] == "C")[0]["onde"]
	var veem := 0
	var ponte := 0
	for c: Vector3i in Trilha.chao(t.mundo, t.dentro(corredor), 400, 4000):
		if d.sala_em(Trilha.meio(c)) != corredor or d.sala_em(Trilha.meio(c) + Vector3.DOWN * 5.0) != poco:
			continue
		ponte += 1
		var olho := Trilha.meio(c) + Vector3.UP * 1.6
		var alvo := Trilha.meio(chave) + Vector3.UP * 0.6
		var limpo := true
		for n in 200:
			var q := Vector3i(olho.lerp(alvo, n / 200.0).floor())
			var id := t.mundo.bloco(q)
			limpo = limpo and (id == Mundo.Bloco.AR or id == Formas.PARAPEITO)
		veem += int(limpo)
	t.limpar()
	return _deu([veem >= 3], "de %d lugares da ponte, %d veem" % [ponte, veem])

# Gelo por fora, brasa por dentro (L130): quanto mais fundo, mais quente. E no meio do ninho o chão é limpo, senão a brasa se confunde com a marca do golpe.
func test_gelo_em_cima_e_brasa_embaixo() -> bool:
	var certo := []
	for vez in 2:
		var p := Planta.gerar(QUAL, 5, vez)
		var a := Alvenaria.new(p, 20)
		var nomes := _nomes()
		for k in p.salas.size():
			var forma := ChaoDaSala.de(p.salas[k].desenho, p.salas[k].giro)
			var conta := {}
			var no_meio := 0
			for x in forma.tam.x:
				for z in forma.tam.z:
					if forma.chao(x, z) == ChaoDaSala.FORA or forma.linhas[z][x] == "^":
						continue
					var id: int = a.blocos[p.salas[k].onde + Vector3i(x, forma.chao(x, z) - 1, z)]
					conta[id] = conta.get(id, 0) + 1
					if id == Mundo.Bloco.BRASA and Vector2(x - forma.tam.x / 2, z - forma.tam.z / 2).length() < 9.0:
						no_meio += 1
			var brasa: float = conta.get(Mundo.Bloco.BRASA, 0) / float(forma.area)
			var bom := false
			if nomes[k] in ["ninho", "descida", "poço", "antessala", "pata da descida"]:
				bom = conta.keys().all(func(id: int) -> bool: return id in [Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA]) and brasa < 0.6
				if nomes[k] == "ninho":
					bom = bom and no_meio == 0 and brasa > 0.02
				elif nomes[k] in ["descida", "poço"]:
					bom = bom and brasa > 0.08
			else:   # a ponte é de gelo; o resto do chão, neve
				bom = conta.keys().all(func(id: int) -> bool: return id in [Mundo.Bloco.NEVE, Mundo.Bloco.GELO]) and (conta.has(Mundo.Bloco.GELO) == (nomes[k] == "corredor"))
			if not bom:
				push_error("%s: %s" % [nomes[k], conta])
			certo.append(bom)
	return not certo.has(false)

# Quebrados depois do chefe: o gelo não deixa nada, a rocha deixa pedra. E nenhum dos três é obra de alguém.
func test_o_que_sai_dos_blocos_novos() -> bool:
	var certo := []
	for id: int in [Mundo.Bloco.GELO, Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA, Formas.PARAPEITO]:
		var sai := Acoes.quebra(id)
		certo.append_array([sai.size() == 3, (sai[1] == &"") == (id in [Mundo.Bloco.GELO, Formas.PARAPEITO]), Formas.de_obra(id) == (id == Formas.PARAPEITO)])
	return _deu(certo)

# A mestra está lá embaixo desde a primeira vez que se passa na ponte, e só se pega descendo.
func test_a_mestra_se_ve_desde_o_comeco() -> bool:
	var d := t.montar(5, 0, {}, QUAL)
	var poco := _nomes().find("poço")
	var certo := [d.vivas.salas[poco].chave != null, d.vivas.salas[poco].chave.tipo == "mestra", not d.estado.tem_mestra(), not d.estado.feitas.has(poco)]
	t.ir(t.dentro(_nomes().find("corredor")))
	certo.append(not d.estado.tem_mestra())
	t.limpar()
	return _deu(certo)
