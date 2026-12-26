extends RefCounted
# O altar da sala do chefe (tarefa W14): gasta o invocador, respeita a espera, e não se engana com save no meio.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _dia() -> float:
	return Dados.const_("dia_segundos")

func _receita() -> Dictionary:
	return Dados.masmorra("prova")["altar"]

func _item() -> StringName:
	return StringName(_receita()["invocador"])

func _espera() -> float:
	return float(_receita()["dias"]) * _dia()

func _chefes() -> Array:
	return t.d.vivas.salas[Planta.CHEFE].bichos

func _presa() -> bool:
	return t.d.vivas.salas[Planta.CHEFE].presa

func _na_sala() -> void:
	t.d.estado.abertas[t.d.planta.portas_de(Planta.CHEFE)[0]] = true
	t.ir(t.dentro(Planta.CHEFE))
	t.olhar()

func _vencer() -> void:
	for a: Animal in _chefes().duplicate():
		a.ponto.aberto = true
		a.apanhar(99999.0, t.j.corpo.position)
	t.olhar()

func _raros() -> int:
	return Jogo.drops.lista().filter(func(x: Drop) -> bool: return String(x.id) in _receita()["raro"]).size()

func test_dorme_ate_o_chefe_cair_e_respeita_a_espera() -> bool:
	t.montar(3)
	t.j.inventario.adicionar(_item(), 5)
	_na_sala()
	var altar := t.d.vivas.altar
	var certo := [altar != null, altar.texto_acao() == "", altar.acesas() == 0, not altar.pronto()]
	altar.interagir(t.j)
	certo.append_array([t.j.inventario.contar(_item()) == 5, not t.d.estado.chamado, _chefes().size() == 1])
	Jogo.tempo = 1000.0
	_vencer()
	certo.append_array([t.d.estado.vitorias == 1, not altar.pronto(), altar.texto_acao() != "", altar.acesas() == 0, is_equal_approx(t.d.estado.falta(), _espera())])
	altar.interagir(t.j)
	certo.append_array([t.j.inventario.contar(_item()) == 5, _chefes().is_empty(), not _presa()])
	var luzes := []
	for parte: float in [0.34, 0.67, 0.99, 1.0]:
		Jogo.tempo = 1000.0 + _espera() * parte
		luzes.append(altar.acesas())
	certo.append(luzes == [1, 2, 2, 3])
	Jogo.tempo = 1000.0 + _espera() - 1.0
	altar.interagir(t.j)
	certo.append_array([t.j.inventario.contar(_item()) == 5, not t.d.estado.chamado])
	Jogo.tempo += 1.0
	altar.interagir(t.j)
	certo.append_array([t.j.inventario.contar(_item()) == 4, t.d.estado.chamado, _chefes().size() == 1, _presa()])
	altar.interagir(t.j)
	certo.append_array([t.j.inventario.contar(_item()) == 4, _chefes().size() == 1])
	t.limpar()
	return _deu(certo)

func _pronto_pra_chamar(tem := 3) -> void:
	t.montar(3)
	t.j.inventario.adicionar(_item(), tem)
	_na_sala()
	_vencer()
	Jogo.tempo += _espera()

func test_sem_invocador_nao_vem_ninguem() -> bool:
	_pronto_pra_chamar(0)
	var altar := t.d.vivas.altar
	var certo := [altar.pronto(), altar.texto_acao().contains(Dados.nome(_item()).to_lower())]
	altar.interagir(t.j)
	certo.append_array([_chefes().is_empty(), not t.d.estado.chamado])
	t.limpar()
	return _deu(certo)

func test_vencer_de_novo_conta_uma_vez() -> bool:
	_pronto_pra_chamar()
	var altar := t.d.vivas.altar
	var arcas := func() -> int: return t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.tipo == "arca" and m.sala == Planta.CHEFE).size()
	altar.interagir(t.j)
	var agora := Jogo.tempo
	_vencer()
	t.olhar()
	var certo := [t.d.estado.vitorias == 2, not _presa(), not t.d.estado.chamado, _chefes().is_empty(), arcas.call() == 1]
	certo.append_array([is_equal_approx(t.d.estado.pronto_em, agora + _espera()), not altar.pronto(), not t.d.estado.selada()])
	var quantos := 0
	for n in range(1, 3):
		quantos += 1 if t.d.estado.cai_o_raro(n, Jogo.semente) else 0
	certo.append(_raros() == quantos)
	t.limpar()
	return _deu(certo)

# Desmaiou: ele vai embora, a grade sobe, e só volta com outro invocador. A espera não recomeça.
func test_desmaiar_na_revanche() -> bool:
	_pronto_pra_chamar()
	var altar := t.d.vivas.altar
	altar.interagir(t.j)
	var certo := [_presa(), t.j.inventario.contar(_item()) == 2]
	t.ir(t.dentro(Planta.ENTRADA))
	t.olhar()
	certo.append_array([not _presa(), _chefes().is_empty(), not t.d.estado.chamado, t.d.estado.vitorias == 1])
	t.ir(t.dentro(Planta.CHEFE))
	t.olhar()
	certo.append_array([_chefes().is_empty(), not _presa(), altar.pronto(), t.j.inventario.contar(_item()) == 2])
	altar.interagir(t.j)
	certo.append_array([_chefes().size() == 1, t.j.inventario.contar(_item()) == 1])
	t.limpar()
	return _deu(certo)

# Salvou com o chefe chamado e abriu: ele está lá, inteiro, e o invocador não volta nem se gasta de novo. Vale também salvar antes e depois.
func test_save_no_meio_da_revanche() -> bool:
	_pronto_pra_chamar()
	var semente := Jogo.semente
	var antes := t.salvo()
	t.d.vivas.altar.interagir(t.j)
	_chefes()[0].vida = 10.0
	var no_meio := t.salvo()
	var hora := Jogo.tempo
	var onde := t.j.corpo.position
	_vencer()
	var depois := t.salvo()
	t.limpar()
	var certo := []
	for caso: Array in [[antes, false, 1], [no_meio, true, 1], [depois, false, 2]]:
		t.montar(semente, 0, caso[0])
		Jogo.tempo = hora
		t.j._pular_pra(onde)
		t.olhar()
		t.olhar()
		certo.append_array([t.d.estado.chamado == caso[1], _chefes().size() == int(caso[1]), _presa() == caso[1], t.d.estado.vitorias == caso[2], not t.d.estado.selada()])
		if caso[1]:
			certo.append(_chefes()[0].vida == _chefes()[0].vida_cheia())
			_vencer()
			certo.append_array([t.d.estado.vitorias == 2, is_equal_approx(t.d.estado.falta(), _espera())])
		else:
			certo.append(t.d.vivas.altar.pronto() == (caso[2] == 1))
		t.limpar()
	return _deu(certo)

# A sorte do raro: uma em cinco na primeira, sobe a cada vitória sem ele, e nunca muda pra mesma ilha e a mesma vitória.
func test_a_sorte_do_raro() -> bool:
	var e := EstadoDaMasmorra.new(Planta.gerar("prova", 3))
	var na_primeira := 0
	var na_segunda := 0
	var secas_na_segunda := 0
	var maior_seca := 0
	var certo := []
	for s in range(1, 3001):
		var um := e.cai_o_raro(1, s)
		na_primeira += int(um)
		if not um:
			secas_na_segunda += 1
			na_segunda += int(e.cai_o_raro(2, s))
		if s <= 300:
			var seca := 0
			for n in range(1, 25):
				var caiu := e.cai_o_raro(n, s)
				certo.append(caiu == e.cai_o_raro(n, s))
				seca = 0 if caiu else seca + 1
				maior_seca = maxi(maior_seca, seca)
	var chance: float = _receita()["chance"]
	var sobe: float = _receita()["sobe"]
	var f1 := na_primeira / 3000.0
	var f2 := na_segunda / float(secas_na_segunda)
	return _deu([not certo.has(false), absf(f1 - chance) < 0.03, absf(f2 - chance - sobe) < 0.03, maior_seca <= ceili((1.0 - chance) / sobe)], "%.3f %.3f seca %d" % [f1, f2, maior_seca])
