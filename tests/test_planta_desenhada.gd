extends RefCounted
# A planta escrita à mão (tarefa W31): sala de qualquer forma, porta em qualquer lugar, rampa, e uma sala por cima da outra. E a mina, que é da grade, igual ao que era.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Resolvedor := preload("res://tests/resolvedor.gd")
const Confere := preload("res://tests/confere_planta.gd")
const SEMENTES: Array[int] = [1, 7, 42, 777, 12345]
# A soma de todos os blocos e peças, tirada antes de a planta desenhada existir (8eabceb).
const ERA := {"prova": [76099753034723, 68140913141597, 72293844746556, 67916881916333, 67904804529064], "mina": [83607442287475, 82969061642330, 92061356852246, 82975313115391, 87310306672266]}
const ERA_O_SAVE := {"prova": 3796307420, "mina": 2252348956}

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _soma(a: Alvenaria) -> int:
	var soma := 0
	for p: Vector3i in a.blocos:
		soma = (soma + hash([p, a.blocos[p]])) & 0xFFFFFFFFFFFF
	for q: Dictionary in a.pecas:
		soma = (soma + hash([q["o_que"], q["onde"], q["sala"]]) * 7) & 0xFFFFFFFFFFFF
	return soma

func test_a_mina_sai_igual_bloco_por_bloco() -> bool:
	var certo := []
	for id: String in ERA:
		for k in SEMENTES.size():
			certo.append(_soma(Alvenaria.new(Planta.gerar(id, SEMENTES[k]), 20)) == ERA[id][k])
		certo.append(hash(JSON.stringify(Planta.gerar(id, 42).salvar())) == ERA_O_SAVE[id])
	# desenho solto do mesmo tamanho que os da grade não entra no sorteio dela
	var salas: Array = Dados.salas_arr
	var linhas := []
	for z in 11:
		linhas.append("...i..C....")
	Dados.salas_arr = salas + [{"nome": "x solta", "tipo": "luta", "solta": true, "desenho": linhas}, {"nome": "x solta da mina", "tipo": "luta", "solta": true, "tema": "mina", "desenho": linhas}]
	for id: String in ERA:
		certo.append(_soma(Alvenaria.new(Planta.gerar(id, 42), 20)) == ERA[id][2])
	Dados.salas_arr = salas
	return _deu(certo)

# Palco e degrau embaixo de teto reto: o teto fica numa altura só. Na rampa ele acompanha.
func test_o_teto_reto_e_o_da_rampa() -> bool:
	var salas: Array = Dados.salas_arr
	var palco := {"nome": "x palco", "tipo": "passagem", "solta": true, "alto": 14, "desenho": ["...", "...", ".. "], "chao": ["00a", "013", "010"]}
	var rampa := palco.duplicate()
	rampa.merge({"nome": "x palco torto", "rampa": true, "alto": 4}, true)
	Dados.salas_arr = salas + [palco, rampa]
	ChaoDaSala.esquecer()
	var reto := ChaoDaSala.de("x palco")
	var torto := ChaoDaSala.de("x palco torto")
	var certo := [reto.tam == Vector3i(3, 14, 3), reto.chao(2, 0) == 10, reto.chao(2, 1) == 3, reto.chao(2, 2) == ChaoDaSala.FORA, torto.tam == Vector3i(3, 14, 3)]
	for f in reto.faixas:
		certo.append(f.end.y == 14.0)
	for f in torto.faixas:
		certo.append(f.size.y == 4.0)
	Dados.salas_arr = salas
	ChaoDaSala.esquecer()
	return _deu(certo)

func _desenhadas() -> Array:
	return Dados.masmorras().filter(func(id: String) -> bool: return Dados.masmorra(id).has("planta"))

# Porta que dá em parede, sala encostada em sala, linha de tamanho errado: aparece aqui, com o lugar.
func test_toda_planta_desenhada_fecha() -> bool:
	var certo := [not _desenhadas().is_empty()]
	for id: String in _desenhadas():
		var dela := Dados.planta(Dados.masmorra(id)["planta"])
		var nomes: Array = dela["salas"].map(func(q: Dictionary) -> String: return q["nome"])
		var abertas: Array = dela.get("a_vista", []).map(func(par: Array) -> String:   # as que se veem de propósito: ponte e poço
			var k := [nomes.find(par[0]), nomes.find(par[1])]
			return "%d %d" % [k.min(), k.max()])
		for s in SEMENTES:
			for vez in 2:
				var problema := Confere.problema(Planta.gerar(id, s, vez), abertas)
				if problema != "":
					push_error("%s, semente %d, vez %d: %s" % [id, s, vez, problema])
				certo.append(problema == "")
	return not certo.has(false)

func test_da_pra_terminar_em_qualquer_ordem() -> bool:
	var certo := []
	for id: String in _desenhadas():
		for s in 40:
			var p := Planta.gerar(id, s * 37 + 1, s % 2)
			var deu := Resolvedor.jogar(p)
			var chaves := p.salas.filter(func(x: Planta.Sala) -> bool: return x.guarda == "chave").size()
			var pedem := 0
			for v in p.portas:
				pedem += v.custa if v.liga == Planta.Liga.CHAVE else 0
			certo.append_array([not deu["presa"], deu["chega"] == p.salas.size() - 1, chaves == pedem])
	return _deu(certo)

# A porta de duas chaves não abre com uma, diz quanto falta, e gasta as duas.
func test_a_porta_de_dois_fechos() -> bool:
	var p := Planta.gerar("toca", 5)
	var e := EstadoDaMasmorra.new(p)
	var porta := p.portas.find_custom(func(v: Planta.Vao) -> bool: return v.custa == 2)
	var guardam := range(p.salas.size()).filter(func(k: int) -> bool: return p.salas[k].guarda == "chave")
	var certo := [porta >= 0, guardam.size() == 2, e.abrir(porta, Planta.CENTRO) == "Trancada. Faltam 2 chaves"]
	e.pegos[guardam[0]] = true
	certo.append_array([e.abrir(porta, Planta.CENTRO) == "Trancada. Falta uma chave", not e.aberta(porta), e.chaves() == 1])
	e.pegos[guardam[1]] = true
	certo.append_array([e.abrir(porta, Planta.CENTRO) == "", e.aberta(porta), e.chaves() == 0])
	return _deu(certo)

# A forma: cada célula do desenho é da sala, espaço em branco não é, e girada ou espelhada continua a mesma.
func test_o_contorno_segue_o_desenho() -> bool:
	var certo := []
	for nome: String in ["roda de prova", "rampa de prova", "leque de prova"]:
		var d: Dictionary = Dados.salas().filter(func(x: Dictionary) -> bool: return x["nome"] == nome)[0]
		var cheias := 0
		for l: String in d["desenho"]:
			cheias += l.length() - l.count(" ")
		for giro in 8:
			var c := ChaoDaSala.de(nome, giro)
			var conta := {}
			for f in c.faixas:
				for x in range(int(f.position.x), int(f.end.x)):
					for z in range(int(f.position.z), int(f.end.z)):
						conta[Vector2i(x, z)] = conta.get(Vector2i(x, z), 0) + 1
						certo.append(c.linhas[z][x] != " " and c.chao(x, z) == int(f.position.y))
			certo.append_array([conta.size() == cheias, c.area == cheias, conta.values().max() == 1])
		var reto := ChaoDaSala.de(nome, 0)
		var espelho := ChaoDaSala.de(nome, 4)
		for z in reto.tam.z:
			for x in reto.tam.x:
				certo.append(reto.chao(x, z) == espelho.chao(reto.tam.x - 1 - x, z))
	return _deu([not certo.has(false)])

# No mundo, virada pros quatro lados e espelhada: a pé, da rua, com as portas abertas, se chega em toda sala e se encosta em tudo.
func test_da_rua_se_chega_em_toda_sala() -> bool:
	var certo := []
	for giro in 4:
		t.mundo = Dungeon.chato()
		var ms := Masmorras.new()
		ms.montar(t.mundo)
		var d := ms.por(Planta.gerar("toca", 5, giro % 2), {"canto": Vector3i(120, Dungeon.PE, 120), "giro": giro, "desce": Dungeon.CHAO - Dungeon.PE - 1})
		d.estado.vitorias = 1
		var chao := Trilha.chao(t.mundo, d.no_mundo(d.planta.acorda()), 900, 9000)
		var pisa := {}
		for c: Vector3i in chao:
			var s := d.sala_em(Vector3(c) + Vector3.ONE * 0.5)
			pisa[s] = pisa.get(s, 0) + 1
		for k in d.planta.salas.size():
			certo.append(pisa.get(k, 0) > ChaoDaSala.de(d.planta.salas[k].desenho, d.planta.salas[k].giro).area * 0.7)
		certo.append(chao.has(d.porta_de_fora()))
		for p in d.pecas:
			certo.append(Trilha.LADOS.any(func(l: Vector3i) -> bool: return chao.has(p["onde"] + l)) and not t.mundo.solido(p["onde"]) and t.mundo.solido(p["onde"] + Vector3i.DOWN))
		# o porão fica embaixo do salão: cada um é a sua sala, e a pedra do meio é da dungeon
		var porao := d.planta.salas.find_custom(func(s: Planta.Sala) -> bool: return s.guarda == "mestra")
		var em_cima := 0
		for c: Vector3i in chao:
			if d.sala_em(Vector3(c) + Vector3.ONE * 0.5) == Planta.CENTRO and d.sala_em(Vector3(c) + Vector3(0.5, -5.5, 0.5)) == porao:
				em_cima += 1
				certo.append(t.mundo.solido(c + Vector3i.DOWN) and t.mundo.solido(c + Vector3i.DOWN * 2) and d.dela(c + Vector3i.DOWN))
		certo.append(em_cima > 10)
		ms.free()
		t.mundo.free()
		if certo.has(false):
			push_error("giro %d: %s, salas pisadas %s" % [giro, certo, pisa])
			return false
	return true

# O ar de dentro só encontra o de fora no alto da escada, e tudo que encosta nele é da dungeon, com casca de sobra.
func test_a_casca_nao_tem_buraco() -> bool:
	t.mundo = Dungeon.chato()
	var ms := Masmorras.new()
	ms.montar(t.mundo)
	var d := ms.por(Planta.gerar("toca", 5), {"canto": Vector3i(120, Dungeon.PE, 120), "giro": 1, "desce": Dungeon.CHAO - Dungeon.PE - 1})
	var visto := {d.no_mundo(d.planta.acorda()): true}
	var fila: Array = visto.keys()
	var furos := 0
	while not fila.is_empty():
		var c: Vector3i = fila.pop_back()
		if c.y >= Dungeon.CHAO:
			continue
		for l: Vector3i in [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			if not visto.has(c + l) and not t.mundo.solido(c + l):
				visto[c + l] = true
				fila.append(c + l)
			for longe in range(0, Alvenaria.CASCA + 1):
				var q := c + l * longe
				if not d.dela(q) and q.y < Dungeon.CHAO and c.y <= Dungeon.CHAO - Alvenaria.ESCADA - 3:
					furos += 1
	var salas := {}
	for c: Vector3i in visto:
		salas[d.sala_em(Vector3(c) + Vector3.ONE * 0.5)] = true
	var certo := [furos == 0, salas.size() == d.planta.salas.size() + 1]
	# a sala do chefe nunca se quebra, e o resto se solta quando ele cai
	var no_salao := d.no_mundo(Vector3i(6, -1, 6))
	var na_cova := d.no_mundo(Vector3i(6, -1, -12))
	certo.append_array([d.selada(no_salao), d.selada(na_cova)])
	d.estado.vitorias = 1
	certo.append_array([not d.selada(no_salao), d.selada(na_cova)])
	ms.free()
	t.mundo.free()
	return _deu(certo, "furos %d" % furos)

# Ponte e poço: a de cima tem chão mesmo com o ar da de baixo em volta, e quem anda na ponte está na ponte.
func test_a_ponte_por_cima_do_poco() -> bool:
	var salas: Array = Dados.salas_arr
	Dados.salas_arr = salas + [{"nome": "x ponte", "tipo": "passagem", "solta": true, "alto": 5, "desenho": ["...", "...", "...", "...", "...", "...", "..."]},
		{"nome": "x poço", "tipo": "luta", "solta": true, "alto": 11, "desenho": [".........", ".........", "...iC....", ".........", "........."]}]
	ChaoDaSala.esquecer()
	var p := Planta.gerar("toca", 5)
	var n := p.salas.size()
	PlantaDesenhada.por_sala(p, {"tipo": "passagem", "onde": [40, 0, 0], "desenho": "x ponte"})
	PlantaDesenhada.por_sala(p, {"tipo": "luta", "onde": [37, -6, 1], "desenho": "x poço"})
	var a := Alvenaria.new(p, 20)
	var certo := []
	for z in range(1, 6):
		for x in range(37, 46):
			var na_ponte := x >= 40 and x < 43
			certo.append(a.blocos[Vector3i(x, -1, z)] == (Alvenaria.TEMAS[""]["chao"] if na_ponte else Mundo.Bloco.AR))
			certo.append(a.blocos[Vector3i(x, -3, z)] == Mundo.Bloco.AR and a.blocos[Vector3i(x, 2, z)] == Mundo.Bloco.AR)
	t.mundo = Dungeon.chato()
	var d := Masmorra.new()
	d.montar(t.mundo, p, {"canto": Vector3i(100, Dungeon.PE, 100), "giro": 0, "desce": 20})
	certo.append_array([d.sala_em(Vector3(141.5, Dungeon.PE + 0.5, 103.5)) == n, d.sala_em(Vector3(141.5, Dungeon.PE - 5.5, 103.5)) == n + 1, d.sala_em(Vector3(138.5, Dungeon.PE + 0.5, 103.5)) == n + 1])
	certo.append(Confere.problema(p, ["%d %d" % [n, n + 1]]) == "" and Confere.problema(p) != "")
	d.free()
	# com o poço escrito antes da ponte dá na mesma
	var q := Planta.gerar("toca", 5)
	PlantaDesenhada.por_sala(q, {"tipo": "luta", "onde": [37, -6, 1], "desenho": "x poço"})
	PlantaDesenhada.por_sala(q, {"tipo": "passagem", "onde": [40, 0, 0], "desenho": "x ponte"})
	d = Masmorra.new()
	d.montar(t.mundo, q, {"canto": Vector3i(100, Dungeon.PE, 100), "giro": 0, "desce": 20})
	certo.append_array([d.sala_em(Vector3(141.5, Dungeon.PE + 0.5, 103.5)) == n + 1, d.sala_em(Vector3(141.5, Dungeon.PE - 5.5, 103.5)) == n])
	d.free()
	t.mundo.free()
	Dados.salas_arr = salas
	ChaoDaSala.esquecer()
	return _deu(certo)

func test_vai_no_save_e_volta_igual() -> bool:
	var certo := []
	for vez in 2:
		var p := Planta.gerar("toca", 42, vez)
		var q := Planta.ler(JSON.parse_string(JSON.stringify(p.salvar())))
		certo.append_array([_soma(Alvenaria.new(p, 20)) == _soma(Alvenaria.new(q, 20)), JSON.stringify(p.salvar()) == JSON.stringify(q.salvar()), q.id == "toca", q.livre])
	certo.append(_soma(Alvenaria.new(Planta.gerar("toca", 42), 20)) != _soma(Alvenaria.new(Planta.gerar("toca", 42, 1), 20)))
	return _deu(certo)
