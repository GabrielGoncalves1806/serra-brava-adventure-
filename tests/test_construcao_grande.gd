extends RefCounted
# Construção que ocupa várias células (tarefa A2): entra inteira ou não entra, e sai inteira.

const Y := Mundo.NIVEL_AGUA + 1  # onde se pisa na margem

# Chão plano com um rio de 3 de largura no meio, correndo pra +x.
func _montar(rumo := Vector2i.RIGHT) -> Construcao:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			var molhado := absi((z if rumo.x != 0 else x) - 65) <= 1
			m.blocos[Mundo.indice(Vector3i(x, Y - 2, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = rumo
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	return Jogo.construcao

func _limpar() -> void:
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()

func _ocupadas(p: Vector3i, t: Vector3i) -> int:
	var n := 0
	for x in t.x:
		for y in t.y:
			for z in t.z:
				n += 1 if Jogo.mundo.ocupados.has(p + Vector3i(x, y, z)) else 0
	return n

func test_ocupa_tudo_e_sai_inteira() -> bool:
	var c := _montar()
	var p := Vector3i(60, Y, 55)
	var certo := c.pode_colocar(&"serraria", p) == ""
	c.colocar(&"serraria", p, 0)
	certo = certo and Jogo.mundo.ocupados.size() == 8 and _ocupadas(p, Vector3i(2, 2, 2)) == 8
	certo = certo and c.em(p + Vector3i(1, 1, 1)) == c.em(p) and c.em(p) != null and Jogo.mundo.barra(p + Vector3i(1, 0, 1))
	certo = certo and c.em(p).position.is_equal_approx(Vector3(61, Y, 56))  # no meio das quatro
	certo = certo and c.pode_colocar(&"fogueira", p + Vector3i(1, 0, 1)) != "" and c.pode_colocar(&"serraria", p + Vector3i(1, 0, 1)) != ""
	c.quebrar(p + Vector3i(1, 1, 1))
	certo = certo and Jogo.mundo.ocupados.is_empty() and c.em(p) == null and Jogo.drops.lista().size() == 1 and Jogo.drops.lista()[0].id == &"serraria"
	_limpar()
	return certo

func test_so_entra_se_couber_inteira() -> bool:
	var c := _montar()
	var p := Vector3i(60, Y, 55)
	Jogo.mundo.blocos[Mundo.indice(p + Vector3i(1, -1, 1))] = Mundo.Bloco.AR
	var certo := c.pode_colocar(&"serraria", p) != ""  # um canto sem chão
	Jogo.mundo.blocos[Mundo.indice(p + Vector3i(1, -1, 1))] = Mundo.Bloco.TERRA
	Jogo.mundo.blocos[Mundo.indice(p + Vector3i(0, 1, 1))] = Mundo.Bloco.TERRA
	certo = certo and c.pode_colocar(&"serraria", p) != ""  # teto baixo
	Jogo.mundo.blocos[Mundo.indice(p + Vector3i(0, 1, 1))] = Mundo.Bloco.AR
	certo = certo and c.pode_colocar(&"serraria", p) == "" and c.pode_colocar(&"serraria", Vector3i(79, Y, 55)) != ""
	_limpar()
	return certo

# Quem coloca não fica preso dentro: ela cresce pro outro lado.
func test_cresce_pra_longe_de_quem_coloca() -> bool:
	var c := _montar()
	var mirada := Vector3i(60, Y, 55)
	var certo := true
	for caso: Array in [
		[Vector3(57, Y, 52), Vector3i(60, Y, 55)], [Vector3(64, Y, 52), Vector3i(59, Y, 55)],
		[Vector3(57, Y, 59), Vector3i(60, Y, 54)], [Vector3(64, Y, 59), Vector3i(59, Y, 54)],
	]:
		var e := c.encaixe(&"serraria", mirada, 0, caso[0])
		certo = certo and e["p"] == caso[1] and e["dir"] == 0
	# de 1 célula fica exatamente onde mirou, com o giro escolhido
	var f := c.encaixe(&"fogueira", mirada, 3, Vector3(64, Y, 59))
	certo = certo and f["p"] == mirada and f["dir"] == 3
	_limpar()
	return certo

func test_salva_e_volta_igual() -> bool:
	var c := _montar()
	c.colocar(&"serraria", Vector3i(60, Y, 55), 1)
	var roda := c.encaixe(&"roda_agua", Vector3i(60, Y - 1, 65), 0, Vector3(60, Y, 60))
	c.colocar(&"roda_agua", roda["p"], roda["dir"])
	var antes := Jogo.mundo.ocupados.keys()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	c.carregar(salvo)
	var depois := Jogo.mundo.ocupados.keys()
	antes.sort()
	depois.sort()
	var certo := antes == depois and antes.size() == 17 and c.em(Vector3i(61, Y, 56)).giro == 1
	_limpar()
	return certo

func test_roda_so_na_correnteza() -> bool:
	var certo := true
	for rumo: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var c := _montar(rumo)
		var meio := Vector3i(65, Y - 1, 65)
		var e := c.encaixe(&"roda_agua", meio, 0, Vector3(60, Y, 60))
		var t := Vector3i(3, 3, 1) if rumo.x != 0 else Vector3i(1, 3, 3)
		var problema := c.pode_colocar(&"roda_agua", e["p"], e["dir"])
		c.colocar(&"roda_agua", e["p"], e["dir"])
		# a roda fica no sentido da água, com a mirada no meio, e o lado +x dela aponta pra onde a água vai
		var vai := Basis(Vector3.UP, e["dir"] * PI / 2.0) * Vector3.RIGHT
		if problema != "" or _ocupadas(meio - Vector3i(t.x / 2, 0, t.z / 2), t) != 9 or vai.dot(Vector3(rumo.x, 0, rumo.y)) < 0.99:
			print("rumo ", rumo, ": '", problema, "' ", e, " aponta pra ", vai)
			certo = false
		_limpar()
	var c := _montar()
	var seco := c.encaixe(&"roda_agua", Vector3i(65, Y, 55), 0, Vector3(60, Y, 60))
	certo = certo and c.pode_colocar(&"roda_agua", seco["p"], seco["dir"]) != ""
	# mirando no barranco, um bloco acima da água, desce até ela
	var barranco := c.encaixe(&"roda_agua", Vector3i(65, Y, 65), 0, Vector3(60, Y, 60))
	certo = certo and barranco["p"].y == Y - 1 and c.pode_colocar(&"roda_agua", barranco["p"], barranco["dir"]) == ""
	# água parada não gira nada
	Jogo.mundo.rio.clear()
	var parada := c.encaixe(&"roda_agua", Vector3i(65, Y - 1, 65), 0, Vector3(60, Y, 60))
	certo = certo and c.pode_colocar(&"roda_agua", parada["p"], parada["dir"]) != ""
	_limpar()
	return certo

# Pelo clique, como no jogo: gasta um item só quando entra.
func test_pelo_clique() -> bool:
	_montar()
	var j := Jogador.new()
	j.montar(Jogo.mundo)
	Jogo.jogador = j
	j._pular_pra(Vector3(60.5, Y, 58.5))
	j.inventario.adicionar(&"serraria", 2)
	var alvo := {"bloco": Vector3i(60, Y - 1, 56), "normal": Vector3i.UP, "objeto": null}
	j.alvo = alvo
	var certo := j.acoes.colocar(alvo, j) == "" and j.inventario.contar(&"serraria") == 1
	certo = certo and Jogo.construcao.em(Vector3i(60, Y, 55)) != null and Jogo.construcao.em(Vector3i(60, Y, 57)) == null
	certo = certo and j.acoes.colocar(alvo, j) != "" and j.inventario.contar(&"serraria") == 1
	Jogo.jogador = null
	j.free()
	_limpar()
	return certo
