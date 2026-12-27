extends RefCounted
# Regras da caça (tarefa N3). Simula sem tela, num mundo plano de terra com um lago.

var fauna: Fauna

func _montar(onde_jogador := Vector3(64.5, 34, 64.5)) -> Fauna:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			var lago := Vector2(x - 90, z - 64).length() < 10
			m.blocos[Mundo.indice(Vector3i(x, 31, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, 32, z))] = Mundo.Bloco.AGUA if lago else Mundo.Bloco.TERRA
			if not lago:
				m.blocos[Mundo.indice(Vector3i(x, 33, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	Jogo.jogador = Jogador.new()
	Jogo.jogador.montar(m)
	Jogo.jogador.corpo.position = onde_jogador
	fauna = Fauna.new()
	fauna.sorte.seed = 7
	fauna.montar(m)
	return fauna

func _limpar() -> void:
	fauna.free()
	Jogo.jogador.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _passar(a: Animal, segundos: float) -> void:
	for i in int(segundos * 30):
		Jogo.tempo += 1 / 30.0
		a._physics_process(1 / 30.0)

func _longe(a: Animal) -> float:
	var d := a.corpo.position - Jogo.jogador.corpo.position
	return Vector2(d.x, d.z).length()

func test_coelho_e_cervo_fogem_de_perto_e_de_longe_nao() -> bool:
	var certo := true
	for especie: String in ["coelho", "cervo"]:
		_montar()
		var perto := fauna.criar(especie, Vector3(69.5, 34, 64.5))
		var longe := fauna.criar(especie, Vector3(64.5, 34, 84.5))
		longe._physics_process(0.03)
		_passar(perto, 1.5)
		if _longe(perto) < 8.0 or longe.estado == Animal.Estado.FOGE:
			print(especie, " fugiu até ", _longe(perto), ", o de longe está ", longe.estado)
			certo = false
		_limpar()
	return certo

func test_susto_passa_pro_bando() -> bool:
	_montar()
	var a := fauna.criar("cervo", Vector3(69.5, 34, 64.5))
	var b := fauna.criar("cervo", Vector3(72.5, 34, 64.5))
	a.bando = 5
	b.bando = 5
	a._physics_process(0.03)
	var certo := a.estado == Animal.Estado.FOGE and b.estado == Animal.Estado.FOGE
	_limpar()
	return certo

# De longe fica na dele; encostar demais já é outra história (test_atencao).
func test_javali_so_ataca_se_apanhar() -> bool:
	_montar()
	var j := fauna.criar("javali", Vector3(75.5, 34, 64.5))
	_passar(j, 6.0)
	var em_paz: bool = Jogo.jogador.status.vida == 100.0
	j.corpo.position = Vector3(66.5, 34, 64.5)
	j.apanhar(1.0, Jogo.jogador.corpo.position)
	_passar(j, 4.0)
	var vida: float = Jogo.jogador.status.vida
	var certo := em_paz and vida <= 93.0 and vida >= 72.0
	if not certo:
		print("em paz: ", em_paz, ", vida depois de provocar: ", vida)
	_limpar()
	return certo

func test_dano_e_alcance_por_arma() -> bool:
	var certo := true
	for caso: Array in [[&"", 1.0, 2.3], [&"lanca", 5.0, 3.1], [&"machado1", 2.5, 2.3], [&"picareta4", 3.0, 2.3], [&"fruta", 1.0, 2.3]]:
		if not is_equal_approx(Acoes.dano_em_bicho(caso[0]), caso[1]) or not is_equal_approx(Acoes.alcance_em_bicho(caso[0]), caso[2]):
			print(caso, " veio ", Acoes.dano_em_bicho(caso[0]), " e ", Acoes.alcance_em_bicho(caso[0]))
			certo = false
	return certo

func test_morto_solta_carne_e_sai_da_lista() -> bool:
	var certo := true
	for caso: Array in [["coelho", 1, 1], ["cervo", 1, 2], ["javali", 4, 1]]:  # espécie, golpes de lança, carne
		_montar()
		var a := fauna.criar(caso[0], Vector3(66.5, 34, 64.5))
		var golpes := 0
		while fauna.bichos.has(a) and golpes < 10:
			a.apanhar(Acoes.dano_em_bicho(&"lanca"), Vector3.ZERO)
			golpes += 1
		var carne := 0
		for d in Jogo.drops.lista():
			carne += d.n if d.id == &"carne" else 0
		if golpes != caso[1] or carne != caso[2]:
			print(caso, " levou ", golpes, " e soltou ", carne)
			certo = false
		_limpar()
	return certo

# 10 minutos de vida solta: ninguém some no vazio, vira NaN, entra na água ou passa do limite.
func test_dez_minutos_sem_enlouquecer() -> bool:
	return _dez_minutos(7) and _dez_minutos(8)  # com a sorte 8, um empurrava o outro pra dentro do lago (tarefa J2)

func _dez_minutos(sorte: int) -> bool:
	_montar()
	fauna.sorte.seed = sorte
	var certo := true
	var maximo := 0
	for i in 6000:
		Jogo.tempo += 0.1
		Jogo.jogador.status.vida = 100.0
		fauna._physics_process(0.1)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(0.1)
			var p := a.corpo.position
			if not p.is_finite() or p.y < 33.5 or p.y > 40 or Jogo.mundo.bloco(Vector3i(floori(p.x), 32, floori(p.z))) == Mundo.Bloco.AGUA:
				print(a.especie, " foi parar em ", p, " aos ", i / 10.0, " s")
				certo = false
		var lobos := fauna.bichos.filter(func(a: Animal) -> bool: return a is Lobo).size()
		maximo = maxi(maximo, fauna.bichos.size() - lobos)
		certo = certo and lobos <= 6
		if not certo:
			break
	if maximo < 4 or maximo > 10:
		print("máximo de animais, sem contar lobo: ", maximo)
		certo = false
	_limpar()
	return certo
