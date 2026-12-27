extends RefCounted
# A sala dos espelhos (tarefa L134): nos dois traçados, em toda ilha e virada pra qualquer lado, nasce por resolver, tem jeito, e a luz no gelo por três segundos solta a chave.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var t := Dungeon.new()
var f: FarolDaGeleira

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(semente: int, giro := 0, salvo := {}) -> void:
	t.montar(semente, giro, salvo, "gelada")
	f = t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is FarolDaGeleira)[0]

# Resolve como gente: olha onde a luz para, e gira aquele espelho até ela seguir pra outro, ou pro gelo. Devolve quantos toques deu; -1 = não tem jeito.
static func resolver(farol: FarolDaGeleira) -> int:
	var toques := 0
	for passo in 8:
		var agora := farol.caminho()
		if agora["chega"]:
			return toques
		var achou := false
		for k in range(1, agora["pontos"].size()):   # do primeiro espelho em diante, o que ainda não leva a outro
			var e: EspelhoDeGelo = farol._espelhos.get(agora["pontos"][k])
			if e == null:
				break
			var leva: bool = k + 1 < agora["pontos"].size() and farol._espelhos.has(agora["pontos"][k + 1]) and not agora["pontos"].slice(0, k + 1).has(agora["pontos"][k + 1])
			if leva:
				continue
			for vez in 4:
				e.interagir()
				toques += 1
				var novo := farol.caminho()
				if novo["chega"] or novo["pontos"].size() > k + 1 and farol._espelhos.has(novo["pontos"][k + 1]) and not novo["pontos"].slice(0, k + 1).has(novo["pontos"][k + 1]):
					achou = true
					break
			break
		if not achou:
			return -1
	return -1

func test_sempre_tem_jeito_e_nunca_nasce_feito() -> bool:
	var certo := []
	var tracos := {}
	for s in 16:
		_montar(s * 13 + 1, s % 4)
		tracos[t.d.planta.salas[f.sala].desenho] = true
		certo.append_array([f._pra != Vector3i.ZERO, f._alvo != null, f._espelhos.size() >= 3, not f.caminho()["chega"]])
		# em cada espelho se encosta a pé
		var chao := Trilha.chao(t.mundo, t.d.no_mundo(t.d.planta.portas[t.d.planta.portas.find_custom(func(p: Planta.Vao) -> bool: return p.ate == f.sala)].onde), 80, 4000)
		for c: Vector3i in f._espelhos:
			certo.append(t.do_lado(chao, c) != null)
		var toques := resolver(f)
		certo.append_array([toques > 0, toques <= 16, f.caminho()["chega"]])
		if certo.has(false):
			push_error("ilha %d, giro %d, %s: %d toques, %s" % [s * 13 + 1, s % 4, t.d.planta.salas[f.sala].desenho, toques, f.caminho()])
			t.limpar()
			return false
		t.limpar()
	return _deu([tracos.size() == 2], str(tracos))

func test_a_luz_solta_a_chave_e_sem_ela_esfria() -> bool:
	_montar(5)
	var sala := f.sala
	var gelo := f._alvo
	resolver(f)
	var certo := []
	for k in 60:
		f.passar(Dungeon.DT)
	certo.append_array([gelo.calor > 0.25, gelo.calor < 0.45, gelo.golpear(&"espada_ferro").contains("farol")])
	(f._espelhos.values()[0] as EspelhoDeGelo).interagir()   # tirou a luz: esfria
	for k in 120:
		f.passar(Dungeon.DT)
	certo.append_array([gelo.calor == 0.0, not t.d.estado.feitas.has(sala)])
	resolver(f)
	for k in 190:
		f.passar(Dungeon.DT)
	certo.append_array([t.d.estado.feitas.has(sala), t.d.vivas.salas[sala].chave != null, not t.d.vivas.moveis.any(func(m: MovelDeMasmorra) -> bool: return m is GeloDaChave)])
	certo.append(f._espelhos.values().all(func(e: EspelhoDeGelo) -> bool: return e.texto_acao() == ""))
	var salvo := t.salvo()
	t.limpar()
	_montar(5, 0, salvo)
	for k in 30:
		f.passar(Dungeon.DT)
	certo.append(not t.d.vivas.moveis.any(func(m: MovelDeMasmorra) -> bool: return m is GeloDaChave))
	t.limpar()
	return _deu(certo)

# Cada volta do espelho manda a luz pra um lado, e as costas seguram.
func test_o_espelho_dobra_a_luz() -> bool:
	var e := EspelhoDeGelo.new()
	var certo := []
	for v in 4:
		e.volta = v
		var saem := Trilha.LADOS.map(func(d: Vector3i) -> Vector3i: return e.reflete(d))
		certo.append(saem.count(Vector3i.ZERO) == 2)
		for k in 4:
			var d: Vector3i = Trilha.LADOS[k]
			if saem[k] != Vector3i.ZERO:
				certo.append_array([absi(saem[k].x) + absi(saem[k].z) == 1, saem[k] != d, saem[k] != -d, e.reflete(-saem[k]) == -d])
	e.free()
	return _deu(certo)
