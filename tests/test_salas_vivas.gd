extends RefCounted
# Portas, chaves, alavancas e a sala que tranca (tarefa W12), jogadas no mundo: só se vai aonde dá pra andar, e só se abre com o que já se pegou.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Vivo := preload("res://tests/robo_de_dungeon.gd")
const JOGADAS := 12

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# Entra pela porta da frente e só para na sala do chefe. A cada semente, abre as portas numa ordem.
func test_o_robo_chega_no_chefe() -> bool:
	for k in JOGADAS:
		t.montar(k * 29 + 3, k % 4)
		var fim := Vivo.new(t).jogar(k)
		t.limpar()
		if fim != "":
			push_error("semente %d: %s" % [k * 29 + 3, fim])
			return false
	return true

func test_a_chave_se_gasta_e_so_vale_o_que_se_tem() -> bool:
	var d := t.montar(3)
	var e := d.estado
	var guardas := range(d.planta.salas.size()).filter(func(s: int) -> bool: return d.planta.salas[s].guarda == "chave")
	var mestra := d.planta.salas.find_custom(func(s: Planta.Sala) -> bool: return s.guarda == "mestra")
	var de := func(liga: int) -> Array: return range(d.planta.portas.size()).filter(func(p: int) -> bool: return d.planta.portas[p].liga == liga)
	var trancadas: Array = de.call(Planta.Liga.CHAVE)
	var grande: int = de.call(Planta.Liga.MESTRA)[0]
	var atalho: int = de.call(Planta.Liga.ATALHO)[0]
	var certo := [e.chaves() == 0, e.abrir(trancadas[0], 0) != "", not e.aberta(trancadas[0]), e.abrir(grande, 0) != ""]
	e.pegos[guardas[0]] = true
	certo.append_array([e.chaves() == 1, e.abrir(grande, 0) != "", e.abrir(trancadas[0], 0) == "", e.aberta(trancadas[0]), e.chaves() == 0, e.abrir(trancadas[1], 0) != ""])
	certo.append_array([e.abrir(atalho, d.planta.portas[atalho].ate) != "", not e.aberta(atalho), e.abrir(atalho, d.planta.portas[atalho].de) == "", e.aberta(atalho)])
	e.pegos[mestra] = true
	certo.append_array([e.chaves() == 0, e.abrir(grande, 0) == "", e.aberta(grande), not e.aberta(trancadas[1])])
	e.vitorias = 1
	certo.append(e.aberta(trancadas[1]))
	t.limpar()
	return _deu(certo)

func _sala_de_luta(d: Masmorra) -> int:
	return range(d.planta.salas.size()).filter(func(s: int) -> bool: return d.planta.salas[s].tipo == "luta")[0]

# A grade desce quando se entra e só sobe quando todos caem. Quem some de lá (desmaiou) deixa a sala como estava antes.
func test_a_sala_que_tranca() -> bool:
	var d := t.montar(3)
	var k := _sala_de_luta(d)
	for p in d.vivas.portas.values():  # todas destrancadas: aqui só interessa a grade
		d.estado.abertas[p.numero] = true
	var viva: SalasVivas.Viva = d.vivas.salas[k]
	var dela := d.planta.portas_de(k)
	var vizinha := d.planta.portas[dela[0]].outra(k)
	t.ir(t.dentro(vizinha))
	var bando := viva.bichos.size()
	var certo := [bando >= 2, not viva.presa, t.salas_de(t.chao()).has(k)]
	var os_mesmos := viva.bichos.duplicate()
	t.ir(d.vivas.portas[dela[0]].celula)  # passando pela porta, ninguém some nem nasce de novo
	certo.append(viva.bichos == os_mesmos and not viva.presa)
	t.ir(t.dentro(k))
	certo.append_array([viva.presa, dela.all(func(p: int) -> bool: return d.vivas.portas[p].fechada()), t.salas_de(t.chao()).size() == 1])
	certo.append(viva.bichos.all(func(a: Animal) -> bool: return not a is Goblin or (a as Goblin).trancado))
	var porta: PortaDeMasmorra = d.vivas.portas[dela[0]]
	certo.append_array([t.mundo.barra(porta.celula), t.mundo.firme(porta.celula + Vector3i.UP), porta.texto_acao() == ""])
	porta.interagir(t.j)
	certo.append(porta.fechada())
	viva.bichos[0].apanhar(9999.0, t.j.corpo.position)
	certo.append(viva.bichos.size() == bando - 1)  # na hora: logo depois ele sai da memória
	t.olhar()
	certo.append_array([viva.presa, viva.bichos.size() == bando - 1])
	t.ir(t.dentro(Planta.ENTRADA))  # desmaiou
	certo.append_array([not viva.presa, not d.estado.feitas.has(k), viva.bichos.size() in [0, bando - 1]])
	certo.append(viva.bichos.all(func(a: Animal) -> bool: return not a is Goblin or not (a as Goblin).trancado))
	t.ir(t.dentro(k))
	certo.append(viva.presa)
	t.matar(k)
	certo.append_array([not viva.presa, d.estado.feitas.has(k), t.salas_de(t.chao()).size() > 1])
	t.ir(t.dentro(Planta.ENTRADA))
	t.ir(t.dentro(k))
	certo.append_array([not viva.presa, viva.bichos.is_empty()])
	t.limpar()
	return _deu(certo)

# No recuo da porta, do lado de dentro, ainda se está na sala: a grade não sobe, e o chefe do altar não vai embora com o invocador.
func test_o_recuo_da_porta_ainda_e_a_sala() -> bool:
	var d := t.montar(3)
	var k := _sala_de_luta(d)
	for p in d.vivas.portas.values():
		d.estado.abertas[p.numero] = true
	t.ir(t.dentro(k))
	var porta: PortaDeMasmorra = d.vivas.portas[d.planta.portas_de(k)[0]]
	var pra_dentro := Lote.girar(Vector3i(porta.vao.lado.x, 0, porta.vao.lado.y), d.giro) * (-1 if porta.vao.de == k else 1)
	t.ir(porta.celula + pra_dentro)
	var certo := [d.sala_em(t.j.corpo.position + Vector3.UP * 0.5) == -1, d.vivas.salas[k].presa, porta.presa]
	t.ir(porta.celula - pra_dentro)  # do lado de fora dela, não
	certo.append(not d.vivas.salas[k].presa)
	d.estado.vitorias = 1
	d.estado.feitas[Planta.CHEFE] = true
	d.vivas.refazer()
	t.ir(t.dentro(Planta.CHEFE))
	d.estado.chamado = true
	d.estado.feitas.erase(Planta.CHEFE)
	t.olhar()
	t.olhar()
	var grande: PortaDeMasmorra = d.vivas.portas[d.planta.portas_de(Planta.CHEFE)[0]]
	t.ir(grande.celula + Lote.girar(Vector3i(0, 0, -1), d.giro))
	certo.append_array([d.vivas.salas[Planta.CHEFE].presa, d.estado.chamado])
	t.limpar()
	return _deu(certo)

func test_a_grade_nao_desce_em_cima_de_ninguem() -> bool:
	var d := t.montar(3)
	var k := _sala_de_luta(d)
	var porta: PortaDeMasmorra = d.vivas.portas[d.planta.portas_de(k)[0]]
	for p in d.vivas.portas.values():
		d.estado.abertas[p.numero] = true
	var amigo := Pessoa.new()
	amigo.montar(t.mundo)
	amigo.corpo.position = Trilha.meio(porta.celula)
	Jogo.pessoas.append(amigo)
	t.ir(t.dentro(k))
	var viva: SalasVivas.Viva = d.vivas.salas[k]
	var certo := [not viva.presa, not porta.fechada(), d.vivas.portas.values().all(func(p: PortaDeMasmorra) -> bool: return not p.presa)]
	amigo.corpo.position = Trilha.meio(t.dentro(k))
	t.olhar()
	certo.append_array([viva.presa, porta.fechada()])
	Jogo.pessoas.erase(amigo)
	amigo.free()
	t.limpar()
	return _deu(certo)

# Nem em cima do ombro (tarefa L144): o centro já saiu do vão, mas o corpo ainda encosta nele. Descendo assim, a pessoa subia por dentro da rocha até a rua. Vale pra todo vão com grade das três dungeons, dos dois lados, e pra bicho.
func test_a_grade_nao_desce_em_cima_do_ombro() -> bool:
	for qual: String in ["mina", "arvore_oca", "gelada"]:
		var d := t.montar(3, 1, {}, qual)
		var certo := []
		var goblin := Jogo.fauna.criar("goblin", Trilha.meio(d.no_mundo(d.planta.acorda())))
		for porta: PortaDeMasmorra in d.vivas.portas.values():
			if porta._grade == null:
				continue
			d.estado.abertas[porta.numero] = true
			porta.prender(false)   # a da entrada da mina já começa descida
			var pra := Vector3(Lote.girar(Vector3i(porta.vao.lado.x, 0, porta.vao.lado.y), d.giro))
			for lado: Vector3 in [pra, -pra]:
				for quem: Node3D in [t.j, goblin]:
					var de_casa: Vector3 = quem.corpo.position
					var meio: float = 0.5 + quem.corpo.largura / 2.0
					quem.corpo.position = Trilha.meio(porta.celula) + lado * (meio - 0.003)
					var alto: float = quem.corpo.position.y
					if quem.corpo._colide_em(quem.corpo.position):   # degrau ou teia colada no vão: ali ninguém para
						quem.corpo.position = de_casa
						continue
					certo.append(not porta.prender(true) and not porta.presa)
					quem.corpo._desprender()
					certo.append(quem.corpo.position.y == alto)
					quem.corpo.position = Trilha.meio(porta.celula) + lado * (meio + 0.01)
					certo.append(porta.prender(true))
					quem.corpo._desprender()
					certo.append(quem.corpo.position.y == alto)
					porta.prender(false)
					quem.corpo.position = de_casa
		var quantas := certo.size()
		t.limpar()
		if quantas < 8 or certo.has(false):
			return _deu([quantas >= 8, not certo.has(false)], "%s: %d de %d erradas" % [qual, certo.count(false), quantas])
	return true

# Com a grade erguida e a pessoa do lado de fora, eles vêm até a porta e param. Nem empurrados saem.
func test_ninguem_sai_da_sala_dele() -> bool:
	var d := t.montar(3)
	var k := _sala_de_luta(d)
	for p in d.vivas.portas.values():
		d.estado.abertas[p.numero] = true
	var porta: PortaDeMasmorra = d.vivas.portas[d.planta.portas_de(k)[0]]
	t.ir(porta.celula)
	var m := d.miolo(k)
	var andou := false
	# a pessoa sai pra sala do lado, na reta da porta, e eles já estão na beira do vão: a três passos dela, sem nada no meio
	var pra_fora := Lote.girar(Vector3i(porta.vao.lado.x, 0, porta.vao.lado.y), d.giro) * (1 if porta.vao.de == k else -1)
	t.j._pular_pra(Trilha.meio(porta.celula + pra_fora * 4))
	for a: Animal in d.vivas.salas[k].bichos:
		a.corpo.position = Trilha.meio(porta.celula - pra_fora * 2)
		a.atencao.ultimo = t.j.corpo.position
		a.atencao.enfurecer()
	var certo := [not d.vivas.salas[k].bichos.is_empty(), Atencao.ve_daqui(t.mundo, Trilha.meio(porta.celula - pra_fora * 2) + Vector3.UP, t.j.corpo.position + Vector3.UP)]
	for passo in 300:
		for a: Animal in d.vivas.salas[k].bichos:
			var antes := a.corpo.position
			if passo % 60 == 30:
				a.apanhar(0.01, a.corpo.position - Vector3(pra_fora), 3.0)  # empurrado pra fora
			a._physics_process(Dungeon.DT)
			andou = andou or antes.distance_to(a.corpo.position) > 0.01
			if not m.grow(0.01).has_point(a.corpo.position + Vector3.UP * 0.1):
				certo.append(false)
	certo.append(andou)
	t.limpar()
	return _deu(certo)

# O baú dá o que tem uma vez só, não é construção de ninguém, e nada disso se quebra nem se leva.
func test_o_que_e_da_dungeon_fica_nela() -> bool:
	var certo := []
	for semente in range(1, 60):
		var p := Planta.gerar("prova", semente)
		if not p.salas.any(func(s: Planta.Sala) -> bool: return s.tipo == "tesouro"):
			continue
		var d := t.montar(semente)
		var baus := d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.tipo == "arca")
		var arca: MovelDeMasmorra = baus[0]
		certo.append_array([baus.size() == 1, Jogo.construcao.todas().is_empty(), Jogo.drops.lista().is_empty(), arca.texto_acao() != ""])
		arca.interagir(t.j)
		var caiu := Jogo.drops.lista().size()
		certo.append_array([caiu > 0, arca.texto_acao() == "", d.estado.pegos.has(arca.sala)])
		arca.interagir(t.j)
		arca.golpear(&"picareta4", t.j)
		certo.append_array([Jogo.drops.lista().size() == caiu, t.mundo.ocupados.get(arca.celula) == arca])
		t.limpar()
		break
	return certo.size() > 0 and _deu(certo)

# Salva no meio de tudo e abre: porta aberta continua aberta, chave gasta continua gasta, sala vencida continua vencida.
func test_vai_e_volta_no_save() -> bool:
	var d := t.montar(3)
	Vivo.new(t).jogar(1, 9)
	var antes := JSON.stringify(d.estado.salvar())
	var fechadas := func(m: Masmorra) -> Array: return m.vivas.portas.keys().filter(func(p: int) -> bool: return m.vivas.portas[p].fechada())
	var moveis := func(m: Masmorra) -> Array: return m.vivas.moveis.map(func(x: MovelDeMasmorra) -> Array: return [x.tipo, x.celula, x.tipo != "braseiro" and x.usado()])
	var portas := str(fechadas.call(d))
	var tem := str(moveis.call(d))
	var salvo: Dictionary = t.salvo()
	t.limpar()
	d = t.montar(3, 0, salvo)
	var certo := [d.estado.abertas.size() > 0, d.estado.feitas.size() > 0, JSON.stringify(d.estado.salvar()) == antes, str(fechadas.call(d)) == portas]
	certo.append(str(moveis.call(d)) == tem)
	certo.append(Vivo.new(t).jogar(2) == "")
	t.limpar()
	return _deu(certo)

# De longe só se desenham a torre e a sala da entrada; chegando, tudo. Quem está em cima dela, no chão de fora, também não vê o que está embaixo.
func test_de_longe_so_a_boca_se_desenha() -> bool:
	var d := t.montar(5, 1, {}, "mina")
	var vivas := d.vivas
	var some := func() -> Array: return vivas.get_children().filter(func(no: Node3D) -> bool: return not no.visible)
	var tudo: Array = vivas.moveis + vivas.portas.values()
	var certo := [some.call().is_empty(), tudo.size() > 40]
	var porta := d.porta_de_fora()
	for longe: Vector3i in [Vector3i(70, 0, 70), Vector3i(-3, 0, -12)]:  # longe, e em cima das salas
		t.ir(Vector3i(porta.x + longe.x, Dungeon.CHAO, porta.z + longe.z))
		var fora: Array = some.call()
		var boca := d.miolo(Planta.ENTRADA).grow(2.0)
		certo.append_array([fora.size() > tudo.size() / 2, tudo.all(func(m: Node3D) -> bool: return m.visible == (m is EntradaDaMina or m.position.y > porta.y - 3 or boca.has_point(m.position)))])
	t.ir(t.dentro(Planta.ENTRADA))
	certo.append(some.call().is_empty())
	t.limpar()
	return _deu(certo)

# Derrubou todo mundo sem entrar, pela porta: a sala está vencida, a chave aparece, e ninguém nasce de novo pra render coisa pra sempre.
func test_vencer_de_fora_vale() -> bool:
	var d := t.montar(3)
	var k: int = range(d.planta.salas.size()).filter(func(s: int) -> bool: return d.planta.salas[s].tipo == "luta" and d.planta.salas[s].guarda != "")[0]
	for p in d.vivas.portas.values():
		d.estado.abertas[p.numero] = true
	var viva: SalasVivas.Viva = d.vivas.salas[k]
	t.ir(d.vivas.portas[d.planta.portas_de(k)[0]].celula)
	var certo := [viva.bichos.size() >= 2, not viva.presa]
	t.matar(k)
	certo.append_array([d.estado.feitas.has(k), viva.bichos.is_empty(), viva.chave != null])
	for vez in 5:
		t.olhar()
	certo.append(viva.bichos.is_empty())
	t.ir(t.dentro(k))
	certo.append(not viva.presa)
	t.limpar()
	return _deu(certo)
