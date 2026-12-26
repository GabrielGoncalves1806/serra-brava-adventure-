extends RefCounted
# O chefe da dungeon (tarefa W13): golpe só tira vida com o olho dele aberto, e o olho só abre quando o ataque dele acaba.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const DT := Dungeon.DT

var t := Dungeon.new()
var chefe: Ogro
var acertos: Array = []

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# Na sala dele, com a porta grande aberta e a pessoa a `longe` m.
func _entrar(longe := 2.4) -> void:
	var d := t.montar(3)
	var grande: int = d.planta.portas_de(Planta.CHEFE)[0]
	d.estado.abertas[grande] = true
	t.ir(t.dentro(Planta.CENTRO))
	chefe = d.vivas.salas[Planta.CHEFE].bichos[0]
	t.j._pular_pra(chefe.corpo.position + Vector3(longe, 0, 0))
	t.olhar()
	acertos.clear()
	if not Eventos.acertou.is_connected(_contar):
		Eventos.acertou.connect(_contar)

func _sair() -> void:
	Eventos.acertou.disconnect(_contar)
	t.limpar()

func _contar(_bicho: Animal, dano: float, _forca: float, _cansado: bool) -> void:
	acertos.append(dano)

func _bater(arma := &"espada_bronze") -> void:
	t.j.inventario.slots[0] = {"id": arma, "n": 1}
	t.j.selecionar(0)
	t.j.estamina = 14.0
	t.j.acoes.golpear({"bloco": Vector3i(chefe.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": chefe}, t.j)

func _passo() -> void:
	t.j.status.vida = 100.0
	Jogo.tempo += DT
	chefe._physics_process(DT)

func test_fechado_nada_tira_vida() -> bool:
	_entrar()
	var cheia := chefe.vida
	var certo := [chefe.ponto != null, not chefe.ponto.aberto, cheia == chefe.vida_cheia(), chefe.dados()["chefe"] != ""]
	var fechado := 0
	var fases := {}
	for i in 1500:
		_passo()
		if not chefe.ponto.aberto and i % 5 == 0:
			fechado += 1
			fases[chefe.ataque.fase] = true
			_bater(&"espada_ferro")
			chefe.apanhar(50.0, t.j.corpo.position)  # quem não passa pela mão: flecha, outro bicho
	certo.append_array([fechado > 60, chefe.vida == cheia, acertos.is_empty(), fases.has(Ataque.Fase.AVISA) and fases.has(Ataque.Fase.BATE)])
	_sair()
	return _deu(certo)

# O ciclo: avisa, bate, e só então o olho abre; enquanto está aberto ele não anda nem bate.
func test_abre_quando_o_ataque_acaba() -> bool:
	_entrar()
	var certo := []
	var era := false
	var antes := Ataque.Fase.NADA
	var abriu := 0
	var dura := 0.0
	var onde := Vector3.ZERO
	for i in 3600:
		var fase := chefe.ataque.fase
		_passo()
		if chefe.ponto.aberto and not era:
			abriu += 1
			dura = 0.0
			onde = chefe.corpo.position
			certo.append(antes == Ataque.Fase.BATE or fase == Ataque.Fase.BATE)
		if chefe.ponto.aberto:
			dura += DT
			certo.append(chefe.ataque.fase == Ataque.Fase.DESCANSA and chefe.corpo.position.distance_to(onde) < 0.05)
		elif era:
			certo.append(absf(dura - chefe.dados()["ponto"]["dura"]) < 0.1)
		if antes == Ataque.Fase.BATE and chefe.ataque.fase == Ataque.Fase.DESCANSA:
			certo.append(chefe.ponto.aberto)
		antes = chefe.ataque.fase
		era = chefe.ponto.aberto
	certo.append(abriu >= 6)
	_sair()
	return _deu([not certo.has(false)], "abriu %d vezes" % abriu)

func _esperar(aberto: bool) -> bool:
	for i in 1500:
		_passo()
		if chefe.ponto.aberto == aberto:
			return true
	return false

func test_aberto_ele_apanha_e_da_tempo() -> bool:
	_entrar()
	var certo := [_esperar(true)]
	var antes := chefe.vida
	_bater()
	var dano: float = Dados.item(&"espada_bronze")["dano"]
	certo.append_array([acertos == [dano], is_equal_approx(chefe.vida, antes - dano), _esperar(false)])
	_bater()
	certo.append(acertos.size() == 1 and is_equal_approx(chefe.vida, antes - dano))
	var janela: float = chefe.dados()["ponto"]["dura"] * chefe.dados()["ponto"]["furia"] - 0.5
	for id: String in Dados.itens:  # três golpes de qualquer espada, com meio segundo pra chegar perto, até na segunda fase
		if Acoes.so_luta(StringName(id)):
			var cada := 1.0 / Golpe.por_segundo(StringName(id))
			var cabem := 1 + floori((janela - cada * Golpe.PASSA) / cada)
			# a lenta dá menos golpes, mas não pode tirar menos do que três da de bronze
			certo.append(janela > 3.0 * float(Dados.item(id).get("ritmo", 0.42)) or Dados.item(id).has("sequencia") and cabem * Acoes.dano_em_bicho(StringName(id)) * Golpe.FORTE >= 3.0 * dano)
	_sair()
	return _deu(certo)

func test_segunda_fase_na_metade() -> bool:
	_entrar()
	var certo := [not chefe.furia, _esperar(true)]
	chefe.apanhar(chefe.vida_cheia() * 0.55, t.j.corpo.position)
	certo.append_array([chefe.furia, chefe.vida > 0, _esperar(false)])
	var golpes := {}
	var abriu := 0
	var era := false
	for i in 3600:
		_passo()
		if chefe.ataque.ativo():
			golpes[chefe.golpe_atual] = true
		if chefe.ponto.aberto and not era:
			abriu += 1
			certo.append(is_equal_approx(chefe.ponto.dura(), chefe.dados()["ponto"]["dura"] * chefe.dados()["ponto"]["furia"]))
		era = chefe.ponto.aberto
	certo.append_array([abriu >= 6, golpes.has("investida"), golpes.size() == 3])
	_sair()
	return _deu(certo)

# O chefe caiu: a dungeon se solta, o baú dele aparece, e ele não volta sozinho.
func test_vencer_solta_a_dungeon() -> bool:
	_entrar()
	var d := t.d
	var certo := [d.vivas.salas[Planta.CHEFE].presa, d.estado.selada(), d.vivas.runas != null, _esperar(true)]
	var arcas := func() -> int: return d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.tipo == "arca" and m.sala == Planta.CHEFE).size()
	certo.append(arcas.call() == 0)
	chefe.apanhar(9999.0, t.j.corpo.position)
	t.olhar()
	certo.append_array([d.estado.vitorias == 1, not d.estado.selada(), not d.vivas.salas[Planta.CHEFE].presa, d.vivas.runas == null, arcas.call() == 1])
	certo.append(d.vivas.portas.values().all(func(p: PortaDeMasmorra) -> bool: return not p.fechada()))
	t.ir(t.dentro(Planta.ENTRADA))
	t.ir(t.dentro(Planta.CHEFE))
	certo.append_array([d.vivas.salas[Planta.CHEFE].bichos.is_empty(), not d.vivas.salas[Planta.CHEFE].presa, d.estado.vitorias == 1])
	_sair()
	return _deu(certo)

# O da serra não muda: apanha em qualquer hora, e a linha dele não leva nada do da dungeon.
func test_o_ogro_da_serra_continua_igual() -> bool:
	t.montar(3)
	var o: Ogro = Jogo.fauna.criar("ogro", Vector3(120, Dungeon.CHAO, 60))
	var certo := [o.ponto == null, o.vida == 580.0, not o.dados().has("ponto"), o.dados()["furia"].size() == 4, o.dados()["golpes"]["porretada"]["dano"] == 34.0]
	o.apanhar(10.0, Vector3(118, Dungeon.CHAO, 60))
	certo.append(o.vida == 570.0)
	t.limpar()
	return _deu(certo)
