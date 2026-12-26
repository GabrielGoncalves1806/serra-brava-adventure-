extends RefCounted
# Onde moram os morcegos e o golem (tarefa L124): nas salas que os goblins deixaram, longe da boca, fora da vista, e sem virar enxame. Ilha de verdade.

const DT := 0.1
const ILHAS := [12345, 777, 4242]

var p: Principal
var t: Tocas

func _montar(semente := 12345) -> void:
	Jogo.semente = semente
	Jogo.tempo = 5.0
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	t = Jogo.tocas
	t.set_physics_process(false)
	p.objetos.terminar()
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	_passar(0.6)

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _passar(segundos: float) -> void:
	for i in int(segundos / DT):
		Jogo.tempo += DT
		t._physics_process(DT)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _vivos(especie: String) -> Array:
	return Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == especie)

# Um ponto do mesmo andar, a uns 20 m da sala e sem ver ninguém dela.
func _ao_lado(lugar: Vector3) -> Vector3:
	var melhor := Vector3.INF
	var falta := INF
	for c in Terreno.da(Jogo.semente).cavernas.pisos:
		var q := Trilha.meio(c)
		if absf(q.y - lugar.y) > 1.5 or Jogo.mundo.barra(c) or Atencao.ve_daqui(Jogo.mundo, q + Vector3.UP * 1.6, lugar + Vector3.UP):
			continue
		var d := absf(Fauna._distancia(q, lugar) - 20.0)
		if d < falta:
			falta = d
			melhor = q
	return melhor

func _um(especie: String) -> Breu.Ninho:
	return t.breu.lista.filter(func(n: Breu.Ninho) -> bool: return n.especie == especie)[0]

# Em toda ilha tem dos dois, nunca numa sala de goblin, e o raso perto da boca é de paz. Goblin nenhum mudou de sala por causa deles.
func test_moram_onde_sobrou_e_a_entrada_e_de_paz() -> bool:
	var certo := []
	for semente: int in ILHAS:
		_montar(semente)
		var bocas: Array = Terreno.da(semente).cavernas.bocas
		for especie: String in Breu.JUNTOS:
			certo.append(t.breu.lista.any(func(n: Breu.Ninho) -> bool: return n.especie == especie))
		for n in t.breu.lista:
			certo.append(not t.lista.any(func(x: Tocas.Toca) -> bool: return x.lugar == n.lugar))
			certo.append(n.especie != "golem" or n.lugar.y < 19.0)
			certo.append(n.lugar.y < 19.0 or not bocas.any(func(b: Dictionary) -> bool: return Fauna._distancia(Vector3(b["pos"]), n.lugar) < Breu.LONGE_DA_BOCA[0]))
		_limpar()
	_montar()
	var antes := t.breu.lista.map(func(n: Breu.Ninho) -> Array: return [n.especie, n.lugar, n.minerio])
	_limpar()
	_montar()
	certo.append(antes == t.breu.lista.map(func(n: Breu.Ninho) -> Array: return [n.especie, n.lugar, n.minerio]))
	_limpar()
	return _certo(certo)

# Em toda sala deles: o trio pendurado em pedra, dormindo; o golem no chão, de costas pra parede. E a conta de vivos nunca passa do limite.
func test_nascem_no_lugar_certo_e_cabem_no_limite() -> bool:
	var certo := true
	for semente: int in ILHAS:
		_montar(semente)
		var nasceram := 0
		for n in t.breu.lista:
			Jogo.jogador._pular_pra(_ao_lado(n.lugar))
			_passar(4.0)
			nasceram += int(n.bichos.size() == n.quantos)
			certo = certo and _vivos("goblin").size() + _vivos("morcego").size() + _vivos("golem").size() <= Tocas.MAXIMO and _vivos("golem").size() <= 1 and _vivos("morcego").size() <= 3
			for a in n.bichos:
				var c := Vector3i((a.corpo.position + Vector3.UP * 0.1).floor())
				var bom: bool
				if a is Morcego:
					bom = (a as Morcego).pendurado and Jogo.mundo.barra(Vector3i((a.corpo.position + Vector3.UP * (a.corpo.altura + 0.1)).floor())) and not a.corpo._colide_em(a.corpo.position)
				else:
					var tras := Vector3i((a.corpo.position - a._frente() * 1.0 + Vector3.UP * 0.5).floor())
					bom = (a as Golem).encolhido() and Jogo.mundo.barra(c + Vector3i.DOWN) and Jogo.mundo.barra(tras) and not a.corpo._colide_em(a.corpo.position) and (a as Golem).minerio == n.minerio
				if not bom:
					print("ilha ", semente, ", ", n.especie, " em ", a.corpo.position, ", sala ", n.lugar)
					certo = false
		if nasceram < t.breu.lista.size() - 1:
			print("ilha ", semente, ": só ", nasceram, " de ", t.breu.lista.size(), " salas encheram")
			certo = false
		_limpar()
	return certo

func test_luz_na_sala_impede_e_de_longe_somem() -> bool:
	var certo := []
	for especie: String in Breu.JUNTOS:
		_montar()
		var n := _um(especie)
		var lado := _ao_lado(n.lugar)
		Jogo.jogador._pular_pra(lado)
		var c := Vector3i(t._livre_perto(n.lugar).floor())
		Jogo.construcao.colocar(&"tocha", c, 0)
		_passar(4.0)
		certo.append(n.bichos.is_empty())
		Jogo.construcao.em(c).destruido.emit(Jogo.construcao.em(c))
		_passar(4.0)
		certo.append(n.bichos.size() == n.quantos)
		Jogo.jogador._pular_pra(Jogo.mundo.comeco())
		_passar(2.0)
		certo.append(n.bichos.is_empty() and n.vivos == n.quantos)
		_limpar()
	return _certo(certo)

# Passou uma dungeon por ali: a sala é dela.
func test_nada_nasce_em_lugar_selado() -> bool:
	var certo := []
	for especie: String in Breu.JUNTOS:
		_montar()
		var n := _um(especie)
		var antes := Jogo.mundo.selo
		var dela := AABB(n.lugar - Vector3.ONE * 5.0, Vector3.ONE * 10.0)
		Jogo.mundo.selo = func(c: Vector3i) -> bool: return dela.has_point(Vector3(c))
		Jogo.jogador._pular_pra(_ao_lado(n.lugar))
		_passar(4.0)
		certo.append(n.bichos.is_empty())
		Jogo.mundo.selo = antes
		_passar(4.0)
		certo.append(n.bichos.size() == n.quantos)
		_limpar()
	return _certo(certo)

func test_quem_caiu_demora_e_o_save_lembra() -> bool:
	_montar()
	var n := _um("golem")
	var lugar := n.lugar
	Jogo.jogador._pular_pra(_ao_lado(lugar))
	_passar(4.0)
	n.bichos[0].apanhar(999.0, lugar)
	_passar(4.0)
	var certo := [n.bichos.is_empty() and n.vivos == 0]
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(t.salvar()))
	t.carregar({"faltando": []})  # partida de antes deles
	_passar(4.0)
	certo.append(n.bichos.size() == 1)
	t.carregar(guardado)
	_passar(4.0)
	certo.append(n.bichos.is_empty() and n.vivos == 0)
	Jogo.tempo += float(Dados.const_("dia_segundos")) * (Tocas.DIAS + 0.1)
	_passar(4.0)
	certo.append(n.bichos.size() == 1)
	_limpar()
	return _certo(certo)

# Partida em que ninguém caiu grava igual à de antes deles.
func test_nao_muda_o_save_de_quem_nao_encontrou_nenhum() -> bool:
	_montar()
	var certo := [t.salvar() == {"faltando": []}]
	_limpar()
	return _certo(certo)
