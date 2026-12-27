extends RefCounted
# Tudo que lia a grade lê também a sala de forma livre (tarefa W32): o robô joga a toca inteira, o bicho não sai da sala dele, o minimapa desenha o contorno, a visão de cima abre o andar certo, e a luz passa da ponte pro poço.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Robo := preload("res://tests/robo_de_dungeon.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _sala(d: Masmorra, nome: String) -> int:
	return d.planta.salas.find_custom(func(s: Planta.Sala) -> bool: return s.desenho == nome)

func test_o_robo_joga_a_toca_inteira() -> bool:
	for k in 8:
		var d := t.montar(k * 11 + 3, k % 4, {}, "toca")
		var parou: String = Robo.new(t).jogar(k)
		var certo := [parou == "", ["leque de prova", "covil de prova", "porão de prova"].all(func(nome: String) -> bool: return d.estado.feitas.has(_sala(d, nome))), d.estado.tem_mestra(), d.estado.chaves() == 0]
		t.limpar()
		if not _deu(certo, "semente %d, giro %d: %s" % [k * 11 + 3, k % 4, parou]):
			return false
	return true

# Largou no meio, salvou e abriu: tudo no lugar, e dá pra terminar.
func test_salvo_no_meio() -> bool:
	var d := t.montar(3, 2, {}, "toca")
	Robo.new(t).jogar(1, 4)
	var estado := JSON.stringify(d.estado.salvar())
	var salvo := t.salvo()
	var aqui := t.j.corpo.position
	t.limpar()
	d = t.montar(3, 2, salvo, "toca")
	var certo := [JSON.stringify(d.estado.salvar()) == estado, d.planta.livre]
	t.j._pular_pra(aqui)
	t.olhar()
	certo.append(Robo.new(t).jogar(2) == "")
	t.limpar()
	return _deu(certo)

# Com a grade erguida, empurrados pra porta com toda força: a caixa em volta da sala entra na vizinha, mas eles não.
func test_ninguem_sai_da_sala_redonda() -> bool:
	var certo := []
	for giro in 4:
		var d := t.montar(5, giro, {}, "toca")
		var k := _sala(d, "covil de prova")
		for p in d.vivas.portas.values():
			d.estado.abertas[p.numero] = true
		t.ir(t.dentro(_sala(d, "leque de prova")))
		var bichos: Array = d.vivas.salas[k].bichos.duplicate()
		certo.append(not bichos.is_empty())
		for v: int in d.planta.portas_de(k):
			var porta := d.planta.portas[v]
			var pra := Vector3(Lote.girar(Vector3i(porta.lado.x, 0, porta.lado.y), giro)) * (1.0 if porta.de == k else -1.0)
			for a: Animal in bichos:
				a.corpo.position = Trilha.meio(d.no_mundo(Alvenaria.centro_do_vao(porta))) - pra * 2.6
				a._de = a.corpo.position
				for passo in 120:
					a._empurrao = 0.2
					a._empurra_de = a.corpo.position - pra * 3.0
					a._physics_process(Dungeon.DT)
					certo.append(d.na_sala(a.corpo.position + Vector3.UP * 0.2, 0.3, k))
		# a porta de baixo da rampa fica no meio da caixa em volta dela: ali só o contorno segura
		var rampa := _sala(d, "rampa de prova")
		var saida: Planta.Vao = d.planta.portas[d.planta.portas.find_custom(func(v: Planta.Vao) -> bool: return v.de == rampa)]
		var pra_la := Vector3(Lote.girar(Vector3i(saida.lado.x, 0, saida.lado.y), giro))
		var preso: Animal = bichos[0]
		preso.cerca = d.miolo(rampa)
		preso.curral = d.na_sala.bind(rampa)
		preso.corpo.position = Trilha.meio(d.no_mundo(Alvenaria.centro_do_vao(saida))) - pra_la * 3.0
		for passo in 120:
			preso._empurrao = 0.2
			preso._empurra_de = preso.corpo.position - pra_la * 3.0
			preso._physics_process(Dungeon.DT)
			certo.append(d.na_sala(preso.corpo.position + Vector3.UP * 0.2, 0.3, rampa))
		preso.cerca = d.miolo(k)
		preso.curral = d.na_sala.bind(k)
		# do lado de fora, mas dentro da caixa da sala: não é com eles
		var miolo := d.miolo(k)
		var canto := Vector3(miolo.position.x + 0.5, miolo.position.y, miolo.position.z + 0.5)
		certo.append_array([miolo.has_point(canto), not bichos[0].na_cerca(canto), bichos[0].na_cerca(d.meio_da_sala(k) + Vector3.UP * 0.1)])
		t.limpar()
	return _deu([not certo.has(false)], "%d de %d" % [certo.count(false), certo.size()])

func test_o_minimapa_tem_o_contorno() -> bool:
	var certo := []
	for giro in 4:
		var d := t.montar(5, giro, {}, "toca")
		var na_tela := PlantaNaTela.new()
		na_tela.size = Vector2(176, 176)
		t.ir(t.dentro(Planta.CENTRO))
		na_tela.olhar(d, t.j)
		for k in d.planta.salas.size():
			var s := d.planta.salas[k]
			var area := 0.0
			for f: AABB in d.faixas(k):
				area += f.size.x * f.size.z
			var pontos := na_tela.beira(k)
			certo.append_array([roundi(area) == ChaoDaSala.de(s.desenho, s.giro).area, pontos.size() % 2 == 0, pontos.size() >= 16])
			for q in pontos:  # todo pedaço do contorno fica na beira da caixa da sala, ou dentro
				certo.append(d.miolo(k).grow(0.01).has_point(Vector3(q.x, d.miolo(k).position.y + 0.1, q.y)))
		certo.append_array([na_tela.perto_de_mim(Planta.CENTRO), na_tela.perto_de_mim(Planta.ENTRADA), not na_tela.perto_de_mim(_sala(d, "porão de prova")), na_tela.perto_de_mim(_sala(d, "rampa de prova"))])
		t.ir(t.dentro(_sala(d, "porão de prova")))
		na_tela.olhar(d, t.j)
		certo.append_array([not na_tela.perto_de_mim(Planta.CENTRO), na_tela.perto_de_mim(_sala(d, "porão de prova"))])
		na_tela.free()
		t.limpar()
	return _deu([not certo.has(false)], "%d de %d" % [certo.count(false), certo.size()])

# De cima se abre o andar em que a pessoa está, e na rampa o corte sobe com ela, sem refazer a cada degrau.
func test_o_corte_de_cima_acompanha_o_andar() -> bool:
	var d := t.montar(5, 1, {}, "toca")
	var chao: float = Dungeon.PE + Masmorras.PAREDE
	var certo := [d.corte_em(Trilha.meio(t.dentro(Planta.CENTRO))) == chao, d.corte_em(Trilha.meio(t.dentro(_sala(d, "porão de prova")))) == chao - 6.0]
	var cortes := {}
	var antes := 0.0
	for x in range(-4, -16, -1):  # descendo a rampa
		var c := d.no_mundo(Vector3i(x, clampi(x + 12, -6, 0) if x < -6 else 0, 6))
		c.y = Dungeon.PE + [0, 0, 0, -1, -2, -3, -4, -5, -6, -6, -6, -6][-4 - x]
		var corte := d.corte_em(Trilha.meio(c))
		certo.append_array([corte >= c.y + Masmorras.PAREDE, corte <= c.y + Masmorras.PAREDE + Masmorra.DEGRAU, corte <= antes or antes == 0.0])
		antes = corte
		cortes[corte] = true
	certo.append(cortes.size() <= 3)
	# no vão entre dois andares iguais, na escada e na rua
	certo.append(d.corte_em(Trilha.meio(d.no_mundo(Alvenaria.centro_do_vao(d.planta.portas[0])))) == chao)
	certo.append(d.corte_em(Trilha.meio(d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, 8, 7)))) == INF)
	certo.append(d.corte_em(Trilha.meio(d.porta_de_fora() + Vector3i(5, 0, 5))) == INF)
	t.limpar()
	return _deu(certo)

# Da ponte se vê o fundo: quem mora lá já está acordado, e a luz de lá já está acesa. Sala com pedra no meio, não.
func test_da_ponte_se_ve_o_poco() -> bool:
	var salas: Array = Dados.salas_arr
	Dados.salas_arr = salas + [{"nome": "x ponte", "tipo": "passagem", "solta": true, "alto": 5, "desenho": ["...", "...", "...", "...", "...", "...", "..."]},
		{"nome": "x poço", "tipo": "luta", "solta": true, "alto": 11, "desenho": ["....T....", ".........", "...iC....", ".........", "........."]}]
	ChaoDaSala.esquecer()
	t.montar(5, 0, {}, "toca")
	var p := Planta.gerar("toca", 5)
	var ponte := p.salas.size()
	PlantaDesenhada.por_sala(p, {"tipo": "passagem", "onde": [40, 0, 0], "desenho": "x ponte"})
	PlantaDesenhada.por_sala(p, {"tipo": "luta", "onde": [37, -6, 1], "desenho": "x poço", "inimigos": {"goblin": 1}})
	var certo := [p.a_vista(ponte) == [ponte + 1], p.a_vista(ponte + 1) == [ponte], p.a_vista(Planta.CENTRO).is_empty()]
	var d := Jogo.masmorras.por(p, {"canto": Vector3i(40, Dungeon.PE, 120), "giro": 0, "desce": Dungeon.CHAO - Dungeon.PE - 1})
	t.j._pular_pra(Trilha.meio(Vector3i(81, Dungeon.PE, 123)))
	d.vivas.olhar()
	certo.append_array([d.sala_em(t.j.corpo.position + Vector3.UP * 0.5) == ponte, d.vivas.salas[ponte + 1].bichos.size() == 1, not d.vivas.salas[ponte + 1].presa])
	var brasa: MovelDeMasmorra = d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == ponte + 1 and m.tipo == "braseiro")[0]
	var de_longe: MovelDeMasmorra = d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == Planta.CENTRO and m.tipo == "braseiro")[0]
	certo.append_array([brasa._fogo._luz.visible, not de_longe._fogo._luz.visible])
	Dados.salas_arr = salas
	t.limpar()
	ChaoDaSala.esquecer()
	return _deu(certo)

func test_desmaiou_acorda_no_lugar_marcado() -> bool:
	var certo := []
	for giro in 4:
		var d := t.montar(5, giro, {}, "toca")
		t.ir(t.dentro(_sala(d, "leque de prova")))
		var onde: Vector3 = Jogo.masmorras.onde_acordar(t.j)["onde"]
		certo.append(onde == Trilha.meio(d.vivas.letra("@", Planta.ENTRADA)[0]))
		certo.append_array([d.sala_em(onde + Vector3.UP * 0.5) == Planta.ENTRADA, not t.mundo.barra(Vector3i(onde.floor())), t.mundo.solido(Vector3i(onde.floor()) + Vector3i.DOWN)])
		t.limpar()
	return _deu(certo)
