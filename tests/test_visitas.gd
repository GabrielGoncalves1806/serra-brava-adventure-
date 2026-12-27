extends RefCounted
# Quem aparece em volta de quem joga (tarefa H13). Ilha de verdade, com a partida inteira montada.

var p: Principal
var v: Visitas

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(semente: int) -> void:
	Jogo.semente = semente
	Jogo.tempo = 60.0
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	p.objetos.terminar()
	for no: Node in [Jogo.fauna, Jogo.tocas, Jogo.covil]:
		no.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	v = Jogo.fauna.visitas

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _vivos(especie: String) -> Array:
	return Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return Visitas.familia(a) == especie)

func _passar(s: float) -> void:
	for i in int(s / 0.25):
		v.passo(0.25)

# Quem abre a partida perto do começo da ilha encontra slime em menos de meio minuto, no campo, fora da vista e fora da porta.
func test_o_slime_aparece_logo_perto_de_quem_joga() -> bool:
	var certo := []
	for semente: int in [12345, 777, 31]:
		_montar(semente)
		var eu := Jogo.jogador.corpo.position
		var quando := -1.0
		for i in 120:
			if not _vivos("slime").is_empty():
				quando = i * 0.25
				break
			_passar(0.25)
		certo.append(quando >= 0.0 and quando <= 25.0)
		_passar(300.0)
		certo.append(_vivos("slime").size() == Ilhas.mora("slime", eu))
		for a: Slime in _vivos("slime"):
			var longe := Fauna._distancia(a.casa, eu)
			certo.append(longe >= Visitas.QUEM["slime"]["longe"][0] - 1.0 and longe <= Visitas.QUEM["slime"]["longe"][1] + 1.0 and Jogo.mundo.bioma(a.casa) in Visitas.QUEM["slime"]["biomas"])
		certo.append(Jogo.fauna.soltos() == 0)   # não tira o lugar da caça
		_limpar()
	return _deu(certo)

func test_nao_nasce_na_porta_de_casa_nem_embaixo_da_terra() -> bool:
	_montar(12345)
	var como: Dictionary = Visitas.QUEM["slime"]
	var eu := Jogo.jogador.corpo.position
	var onde: Vector3 = Jogo.fauna.lugar(eu, 14.0, 32.0, 8.0, 14.0, 5.0, v._serve.bind(como))
	var certo := [v._serve(onde, como)]
	Jogo.construcao.colocar(&"canteiro", Vector3i((onde + Vector3(3, 0, 0)).floor()), 0)
	certo.append(not v._serve(onde, como))
	Jogo.jogador.corpo.position.y = 6.0
	_passar(20.0)
	certo.append(_vivos("slime").is_empty())
	_limpar()
	return _deu(certo)

# Vencido, demora: o campo não vira fila de slime.
func test_vencido_demora_a_vir_outro() -> bool:
	_montar(12345)
	_passar(200.0)
	var certo := [_vivos("slime").size() == 2]
	for a: Animal in _vivos("slime"):
		a.apanhar(999.0, a.corpo.position + Vector3.BACK, 1.0, false)
	_passar(Visitas.QUEM["slime"]["cada"][0] - 1.0)
	certo.append(_vivos("slime").is_empty())
	_limpar()
	return _deu(certo)
