extends RefCounted
# A árvore oca por dentro (tarefa W35): teia que tapa o vão, cogumelo em ordem, casulo que vira ponte, o fio que sobe de volta, e a porta que pede as três chaves.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Robo := preload("res://tests/robo_de_dungeon.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _de(d: Masmorra, qual: Variant) -> Array:
	return d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return is_instance_of(m, qual))

func _passar(m: MovelDeMasmorra, segundos: float) -> void:
	for passo in int(segundos / Dungeon.DT):
		if is_instance_valid(m) and not m.is_queued_for_deletion():
			m.call("passar", Dungeon.DT)

func test_o_robo_joga_a_arvore_inteira() -> bool:
	for k in 3:
		var d := t.montar(k * 71 + 3, 0, {}, "arvore_oca")
		var parou: String = Robo.new(t).jogar(k)
		var certo := [parou == "", d.estado.tem_mestra(), d.estado.chaves() == 0, d.estado.pegos.size() >= 4]
		t.limpar()
		if not _deu(certo, "semente %d: %s" % [k * 71 + 3, parou]):
			return false
	return true

# Lâmina em três, fogo de uma vez, e a mão vazia também rasga. Cortada, não volta do save. O fogo corre pra teia do lado.
func test_a_teia_do_vao() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var teias := _de(d, TeiaDoVao)
	var a: TeiaDoVao = teias[0]
	var c: Vector3i = a.celulas()[0]
	var certo := [teias.size() >= 3, t.mundo.barra(c)]
	certo.append_array([a.golpear(&"espada_cobre", t.j) == "", a.golpear(&"espada_cobre", t.j) == "", t.mundo.barra(c), a.golpear(&"espada_cobre", t.j) == "", not t.mundo.barra(c)])
	_passar(a, 1.0)
	certo.append_array([not d.vivas.moveis.has(a), not t.mundo.ocupados.has(c)])
	# o vão de uma sala que tranca continua sendo da grade dela
	var de_briga: Array = teias.filter(func(m: TeiaDoVao) -> bool: return d.vivas.portas.has(m.porta) and m != teias[1] and m != teias[2] and not m.usado())
	for m: TeiaDoVao in de_briga.slice(0, 1):
		m.queimar()
		certo.append_array([t.mundo.ocupados.get(m.celulas()[0]) == d.vivas.portas[m.porta], not t.mundo.barra(m.celulas()[0])])
		_passar(m, 1.0)
		d.vivas.portas[m.porta].presa = true
		certo.append(t.mundo.barra(m.celulas()[0]))
		d.vivas.portas[m.porta].presa = false
	certo.append(not de_briga.is_empty())
	var b: TeiaDoVao = teias[1]
	var golpes := 0
	while t.mundo.barra(b.celulas()[0]) and golpes < 20:
		b.golpear(&"", t.j)
		golpes += 1
	certo.append(golpes == 6)
	var e: TeiaDoVao = teias[2]
	var vizinha := TeiaDoVao.new()
	vizinha.por(d, e.porta)
	vizinha.position = e.position + Vector3(3, 0, 0)
	d.vivas.moveis.append(vizinha)
	d.vivas.add_child(vizinha)
	e.golpear(&"tocha", t.j)
	certo.append_array([e.usado(), not vizinha.usado()])
	_passar(e, 0.4)
	certo.append(vizinha.usado())
	var salvo := t.salvo()
	var quantas := teias.size()
	t.limpar()
	d = t.montar(3, 0, salvo, "arvore_oca")
	certo.append(_de(d, TeiaDoVao).size() == quantas - 4)
	t.limpar()
	return _deu(certo)

# Piscam numa ordem que é sempre a mesma na mesma ilha; na ordem abre, fora dela recomeça.
func test_os_cogumelos_em_ordem() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var todos := _de(d, CogumeloDaOrdem)
	var sala: int = todos[0].sala
	var da_sala := todos.filter(func(m: CogumeloDaOrdem) -> bool: return m.sala == sala)
	var maestro: CogumeloDaOrdem = da_sala[0].chefe()
	var ordem := maestro.ordem()
	var tocar := func(n: int) -> void: da_sala.filter(func(m: CogumeloDaOrdem) -> bool: return m.numero == n)[0].interagir(t.j)
	var certo := [da_sala.size() >= 4, ordem == maestro.ordem()]
	# sem ninguém na sala ninguém pisca; com gente, um de cada vez, na ordem
	_passar(maestro, 3.0)
	certo.append(da_sala.all(func(m: CogumeloDaOrdem) -> bool: return not m.aceso()))
	t.j._pular_pra(Trilha.meio(d.vivas.letra("C", sala)[0]))
	maestro._mostra = -0.01
	var piscaram := []
	for passo in int(da_sala.size() * CogumeloDaOrdem.PISCA_S / Dungeon.DT):
		for m: CogumeloDaOrdem in da_sala:
			m.passar(Dungeon.DT)
		var acesos := da_sala.filter(func(m: CogumeloDaOrdem) -> bool: return m.aceso()).map(func(m: CogumeloDaOrdem) -> int: return m.numero)
		if acesos.size() == 1 and (piscaram.is_empty() or piscaram[-1] != acesos[0]):
			piscaram.append(acesos[0])
	certo.append(piscaram == ordem)
	tocar.call(ordem[0])
	tocar.call(ordem[2])  # errou
	certo.append_array([maestro.certos == 0, not d.estado.feitas.has(sala)])
	for n: int in ordem:
		tocar.call(n)
	certo.append_array([d.estado.feitas.has(sala), da_sala.all(func(m: CogumeloDaOrdem) -> bool: return m.aceso()), d.vivas.salas[sala].chave != null])
	t.limpar()
	return _deu(certo)

# O buraco não se pula e dele se sai por este lado. Fogo, lâmina no nó ou flecha no casulo: ele cai e dá pra atravessar. Fica assim no save.
func test_o_casulo_vira_ponte() -> bool:
	var certo := []
	for jeito in 3:
		var d := t.montar(3, 0, {}, "arvore_oca")
		var ponte: PonteDeCasulo = _de(d, PonteDeCasulo)[0]
		var no: NoDoFio = _de(d, NoDoFio)[0]
		var sala := ponte.sala
		var do_outro_lado: Vector3i = d.vivas.letra("C", sala)[0]
		var perto: Vector3i = no.celula + Trilha.LADOS.filter(func(l: Vector3i) -> bool: return not t.mundo.barra(no.celula + l))[0]
		t.j._pular_pra(Trilha.meio(perto))
		var antes: Dictionary = t.chao()
		certo.append_array([not antes.has(do_outro_lado), antes.has(ponte.celula), not d.estado.feitas.has(sala)])  # desce-se no buraco, e a pé se volta
		t.j._pular_pra(Trilha.meio(ponte.celula))
		certo.append_array([t.chao().has(perto), not t.chao().has(do_outro_lado)])
		match jeito:
			0:
				no.golpear(&"tocha", t.j)
			1:
				for golpe in 4:
					no.golpear(&"espada_cobre", t.j)
			2:
				ponte.flechado(&"flecha")
		_passar(ponte, 2.5)
		t.j._pular_pra(Trilha.meio(perto))
		certo.append_array([ponte.caido(), d.estado.feitas.has(sala), t.chao().has(do_outro_lado), d.vivas.salas[sala].chave != null])
		if jeito == 0:
			var salvo := t.salvo()
			t.limpar()
			d = t.montar(3, 0, salvo, "arvore_oca")
			t.j._pular_pra(Trilha.meio(perto))
			certo.append_array([(_de(d, PonteDeCasulo)[0] as PonteDeCasulo).caido(), t.chao().has(do_outro_lado)])
		t.limpar()
	return _deu(certo)

# O fio só vale depois da briga do poço, e em cima só depois de alguém ter subido. A porta da raiz funda pede as três chaves.
func test_o_fio_e_os_tres_fechos() -> bool:
	var d := t.montar(3, 0, {}, "arvore_oca")
	var fios := _de(d, FioQueSobe)
	var baixo: FioQueSobe = fios.filter(func(f: FioQueSobe) -> bool: return f.de_baixo)[0]
	var cima: FioQueSobe = baixo.outro
	var certo := [fios.size() == 2, d.planta.salas[baixo.sala].guarda == "mestra", cima.sala == Planta.CENTRO, not baixo.vale(), not cima.vale(), cima.texto_acao() == ""]
	cima.interagir(t.j)
	certo.append(d.sala_em(t.j.corpo.position + Vector3.UP * 0.5) == Planta.ENTRADA)
	var porta := d.planta.portas.find_custom(func(v: Planta.Vao) -> bool: return v.custa == 3)
	var guardam := range(d.planta.salas.size()).filter(func(k: int) -> bool: return d.planta.salas[k].guarda == "chave")
	for k: int in guardam:
		certo.append(d.estado.abrir(porta, Planta.CENTRO) != "")
		d.estado.pegos[k] = true
	certo.append(d.estado.abrir(porta, Planta.CENTRO) == "")
	d.estado.feitas[baixo.sala] = true
	t.j._pular_pra(Trilha.meio(baixo.chega()))
	baixo.interagir(t.j)
	certo.append_array([d.sala_em(t.j.corpo.position + Vector3.UP * 0.5) == Planta.CENTRO, not t.mundo.barra(Vector3i(t.j.corpo.position.floor())), cima.vale()])
	cima.interagir(t.j)
	certo.append(d.sala_em(t.j.corpo.position + Vector3.UP * 0.5) == baixo.sala)
	t.limpar()
	return _deu(certo)
