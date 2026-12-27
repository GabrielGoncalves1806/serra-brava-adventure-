extends RefCounted
# A árvore oca com gente dentro (tarefa W39): quem mora em cada sala, a aranha que espera no teto, a porta que acende um fecho por chave, e o motivo pra voltar.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Robo := preload("res://tests/robo_de_dungeon.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _peca(d: Masmorra, k: int) -> String:
	var nome: String = d.planta.salas[k].desenho
	return Dados.salas()[Dados.salas().find_custom(func(s: Dictionary) -> bool: return s["nome"] == nome)].get("peca", "")

# Cada peça com o bando dela, e o que nasce é o que a planta diz.
func test_cada_sala_tem_o_seu_bando() -> bool:
	var certo := []
	for semente: int in [3, 74, 145]:
		var d := t.montar(semente, 0, {}, "arvore_oca")
		var bandos: Dictionary = d.dados()["bandos"]
		var vistas := 0
		for k in d.planta.salas.size():
			var peca := _peca(d, k)
			if d.planta.salas[k].tipo == "luta" and bandos.has(peca):
				vistas += 1
				certo.append(bandos[peca].any(func(b: Dictionary) -> bool:
					return b.size() == d.planta.salas[k].inimigos.size() and b.keys().all(func(e: String) -> bool: return int(b[e]) == d.planta.salas[k].inimigos.get(e, 0))))
		certo.append(vistas == 3)
		t.limpar()
	return _deu(certo)

# A do teto espera lá em cima, desce em quem passa embaixo, e a sala tem saída pra quem só anda.
func test_a_aranha_do_teto_desce() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var certo := []
	var no_teto := 0
	for k in d.planta.salas.size():
		if d.planta.salas[k].tipo != "luta" or not d.planta.salas[k].inimigos.has("aranha"):
			continue
		t.ir(t.dentro(k))
		t.olhar()
		t.olhar()
		for a: Animal in d.vivas.salas[k].bichos.duplicate():
			if not a is Aranha or not (a as Aranha).escondida():
				continue
			no_teto += 1
			for outro: Animal in d.vivas.salas[k].bichos.duplicate():   # com outra em cima da pessoa, ela espera a vez
				if outro != a:
					outro.atencao.fase = Atencao.Fase.CALMO
					outro.corpo.position += Vector3.DOWN * 30.0
			certo.append(a.corpo.position.y > (a as Aranha).pe.y + 2.0)
			t.j._pular_pra((a as Aranha).pe)
			var s := 0.0
			while (a as Aranha)._alto != Aranha.Alto.NAO and s < 12.0:
				a._physics_process(Dungeon.DT)
				t.j.status.vida = 100.0
				s += Dungeon.DT
			certo.append(s < 8.0)
			a.apanhar(99.0, t.j.corpo.position)   # no chão ela apanha como as outras
			certo.append(a.vida <= 0)
	t.limpar()
	return _deu(certo + [no_teto >= 2], "no teto %d" % no_teto)

# Um fecho aceso por chave na mão, nem um a mais; aberta, todos.
func test_a_porta_dos_tres_fechos() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var porta: PortaDeMasmorra = d.vivas.portas.values().filter(func(p: PortaDeMasmorra) -> bool: return p.vao.custa == 3)[0]
	var certo := [porta._fechos.size() == 3, porta.fechos_acesos() == 0]
	var guardas := range(d.planta.salas.size()).filter(func(k: int) -> bool: return d.planta.salas[k].guarda == "chave")
	for k in 3:
		d.estado.pegos[guardas[k]] = true
		porta._process(0.1)
		certo.append(porta._fechos.filter(func(f: MeshInstance3D) -> bool: return f.visible).size() == k + 1)
	d.estado.abrir(porta.numero, porta.vao.de)
	certo.append_array([d.estado.chaves() == 0, porta.fechos_acesos() == 3])
	t.limpar()
	return _deu(certo)

# O que ela solta basta pra chamar de novo, e o raro dela não sai de baú nenhum.
func test_a_isca_chama_a_rainha() -> bool:
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["saida"] == "isca_da_rainha")[0]
	var arvore: Dictionary = Dados.masmorra("arvore_oca")
	return _deu([arvore["altar"]["invocador"] == "isca_da_rainha", int(arvore["chefe"]["solta"]["seda_da_rainha"]) >= int(receita["custo"]["seda_da_rainha"]), arvore["de_volta"].has("seda_da_rainha"),
		arvore["altar"]["raro"].has("fio_da_rainha"), not FileAccess.get_file_as_string("res://data/saque.json").contains("fio_da_rainha"), Dados.saque("arvore_oca")["unico"].all(func(l: Array) -> bool: return l[0] == "arco_da_rainha")])

# Com o teto e os bandos novos, o robô ainda joga até a porta grande.
func test_o_robo_joga_com_os_bandos_novos() -> bool:
	for semente: int in [11, 82]:
		var d := t.montar(semente, 0, {}, "arvore_oca")
		var parou: String = Robo.new(t).jogar(1)
		var certo := [parou == "", d.estado.tem_mestra()]
		t.limpar()
		if not _deu(certo, "semente %d: %s" % [semente, parou]):
			return false
	return true

# A raiz que forra a sala só se desenha pra quem está nela ou numa vizinha (tarefa W43), e volta quando se volta.
func test_o_forro_de_longe_nao_se_desenha() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var certo := []
	for volta in 2:
		for k in d.planta.salas.size():
			t.j._pular_pra(d.meio_da_sala(k))
			for v in 6:
				d.vivas.olhar()
			var perto := [k] + d.planta.a_vista(k) + d.planta.portas_de(k).map(func(n: int) -> int: return d.planta.portas[n].outra(k))
			certo.append(perto.all(func(q: int) -> bool: return d.vivas._forradas[q].visible))
			certo.append(d.vivas._forradas.keys().all(func(q: int) -> bool: return d.vivas._forradas[q].visible == perto.has(q)))
	t.limpar()
	return _deu(certo)

# A árvore de cima é o que mais pesa nela, e das salas de baixo não se vê (tarefa W42): só se desenha pra quem está lá fora, no tronco ou no caminho entre as salas.
func test_a_arvore_de_cima_some_pra_quem_esta_no_fundo() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var e: EntradaDaArvore = d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is EntradaDaArvore)[0]
	var certo := [e.visible]   # quem acabou de descer está no tronco
	for k in d.planta.salas.size():
		t.j._pular_pra(d.meio_da_sala(k))
		d.vivas.olhar()
		certo.append(e.visible == (k == Planta.ENTRADA))
	t.j._pular_pra(Trilha.meio(d.porta_de_fora()))
	d.vivas.olhar()
	certo.append(e.visible)
	# dois jogando: basta um lá fora
	var outro := Jogador.new()
	outro.montar(t.mundo)
	Jogo.pessoas.append(outro)
	outro._pular_pra(d.meio_da_sala(Planta.CENTRO))
	d.vivas.olhar()
	certo.append(e.visible)
	Jogo.pessoas.erase(outro)
	outro.free()
	t.limpar()
	return _deu(certo)
