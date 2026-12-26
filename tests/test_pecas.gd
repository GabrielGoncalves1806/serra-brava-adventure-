extends RefCounted
# A casa de peças prontas (L21): encaixe de 4 em 4, sólido por célula, apoio em peça.

const Y := 40  # onde se pisa
const Q := Vector3i(60, Y, 60)  # a quina da primeira fundação; o miolo dela começa um pra dentro

# Campo plano, ou com o chão descendo 1 bloco a cada `degrau` em x.
func _montar(degrau := 0) -> Construcao:
	var m := Mundo.new()
	for x in range(48, 90):
		for z in range(48, 90):
			var topo := Y - 1 - (maxi(0, x - 60) / degrau if degrau > 0 else 0)
			for y in range(Y - 14, topo + 1):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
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

func _ve(nome: String, certo: bool) -> bool:
	if not certo:
		print("   não: ", nome)
	return certo

# Coloca só se puder.
func _por(id: StringName, p: Vector3i, dir := 0) -> bool:
	var problema := Jogo.construcao.pode_colocar(id, p, dir)
	if problema != "":
		print("   ", id, " em ", p, ": ", problema)
		return false
	Jogo.construcao.colocar(id, p, dir)
	return true

# As quatro paredes de um cômodo na quina q; a da frente (+z) é `frente`.
func _comodo(q: Vector3i, frente := &"parede_porta") -> bool:
	return _por(&"parede", q + Vector3i(1, 0, 0)) and _por(frente, q + Vector3i(1, 0, 4)) \
		and _por(&"parede", q + Vector3i(0, 0, 1), 1) and _por(&"parede_janela", q + Vector3i(4, 0, 1), 1)

func _anda(de: Vector3, rumo: Vector3, segundos: float) -> Vector3:
	var c := CorpoVoxel.new()
	c.mundo = Jogo.mundo
	c.position = de
	for i in int(segundos * 60):
		c.mover(rumo, 1.0 / 60.0)
	var parou := c.position
	c.free()
	return parou

func test_fundacao_e_parede() -> bool:
	var c := _montar()
	var m := Jogo.mundo
	var certo := _ve("parede no chão puro não vai", c.pode_colocar(&"parede", Q + Vector3i(1, 0, 0)) != "")
	certo = _por(&"fundacao", Q + Vector3i(1, 0, 1)) and certo
	for x in 5:
		for z in 5:
			certo = _ve("fundação cheia em %d,%d" % [x, z], m.barra(Q + Vector3i(x, 0, z))) and certo
	certo = _ve("nada além dela", m.ocupados.size() == 25) and certo
	certo = _ve("baú apoia nela", c.pode_colocar(&"bau", Q + Vector3i(2, 1, 2)) == "") and certo
	certo = _ve("parede fora da borda não vai", c.pode_colocar(&"parede", Q + Vector3i(1, 1, 2)) != "") and certo
	certo = _ve("parede torta não vai", c.pode_colocar(&"parede", Q + Vector3i(2, 1, 0)) != "") and certo
	certo = _comodo(Q + Vector3i.UP) and certo
	for x in 5:
		for z in 5:
			var borda: bool = x in [0, 4] or z in [0, 4]
			for y in [1, 2, 3]:
				certo = _ve("parede em volta, vazio no meio %d,%d,%d" % [x, y, z], m.barra(Q + Vector3i(x, y, z)) == borda) and certo
	certo = _ve("duas no mesmo lugar não", c.pode_colocar(&"parede", Q + Vector3i(1, 1, 0)) != "") and certo
	_limpar()
	return certo

# O pilar é de quem encosta: só some com a última.
func test_pilar_dividido() -> bool:
	var c := _montar()
	var certo := _por(&"fundacao", Q + Vector3i(1, 0, 1)) and _comodo(Q + Vector3i.UP)
	var pilar := Q + Vector3i(0, 2, 0)
	c.quebrar(Q + Vector3i(2, 1, 0))
	certo = _ve("quebrou uma, o pilar fica", Jogo.mundo.barra(pilar) and not Jogo.mundo.barra(Q + Vector3i(2, 2, 0))) and certo
	certo = _ve("a madeira voltou inteira", Jogo.drops.lista().size() == 1 and Jogo.drops.lista()[0].id == &"madeira" and Jogo.drops.lista()[0].n == 3) and certo
	c.quebrar(Q + Vector3i(0, 1, 2))
	certo = _ve("quebrou a outra, o pilar some", not Jogo.mundo.barra(pilar)) and certo
	certo = _ve("e dá pra pôr de novo", c.pode_colocar(&"parede", Q + Vector3i(1, 1, 0)) == "") and certo
	_limpar()
	return certo

func test_porta_passa_e_parede_nao() -> bool:
	var c := _montar()
	var certo := _por(&"fundacao", Q + Vector3i(1, 0, 1)) and _comodo(Q + Vector3i.UP)
	var porta := c.em(Q + Vector3i(2, 1, 4))
	var dentro := Vector3(Q) + Vector3(2.5, 1, 2.5)
	certo = _ve("fechada não passa", _anda(dentro, Vector3(0, 0, 4), 1.5).z < Q.z + 4) and certo
	certo = _ve("diz abrir", porta.texto_acao() == "Abrir a porta") and certo
	porta.interagir()
	certo = _ve("aberta passa", _anda(dentro, Vector3(0, 0, 4), 1.5).z > Q.z + 5.5) and certo
	certo = _ve("e volta pra dentro", _anda(Vector3(Q) + Vector3(2.5, 0, 7), Vector3(0, 0, -4), 1.5).z < Q.z + 4) and certo
	certo = _ve("do lado do vão não passa", _anda(dentro + Vector3(1, 0, 0), Vector3(0, 0, 4), 1.5).z < Q.z + 4) and certo
	certo = _ve("parede não passa", _anda(dentro, Vector3(0, 0, -4), 1.5).z > Q.z + 1) and certo
	certo = _ve("janela não passa", _anda(dentro, Vector3(4, 0, 0), 1.5).x < Q.x + 4) and certo
	porta.interagir()
	certo = _ve("fechou de novo", _anda(dentro, Vector3(0, 0, 4), 1.5).z < Q.z + 4) and certo
	_limpar()
	return certo

func test_segundo_andar_e_escada() -> bool:
	var c := _montar()
	var m := Jogo.mundo
	var certo := _por(&"fundacao", Q + Vector3i(1, 0, 1)) and _por(&"fundacao", Q + Vector3i(5, 0, 1))
	certo = _ve("piso no ar não vai", c.pode_colocar(&"piso", Q + Vector3i(1, 4, 1)) != "") and certo
	certo = _comodo(Q + Vector3i.UP) and certo
	certo = _por(&"piso_escada", Q + Vector3i(1, 4, 1)) and certo
	certo = _por(&"piso", Q + Vector3i(5, 4, 1)) and certo  # encostado no outro
	certo = _comodo(Q + Vector3i(4, 5, 0), &"parede") and certo
	certo = _por(&"telhado", Q + Vector3i(5, 8, 1)) and certo
	# a escada sobe ao longo do z, na primeira fila do miolo
	var pe := _anda(Vector3(Q) + Vector3(3.5, 1, 1.5), Vector3(-3, 0, 0), 1.0)
	var em_cima := _anda(_anda(pe, Vector3(0, 0, 3), 0.95), Vector3(3, 0, 0), 0.6)
	certo = _ve("subiu pro segundo andar: %s" % em_cima, is_equal_approx(em_cima.y, Q.y + 5.0)) and certo
	c.quebrar(Q + Vector3i(4, 2, 2))  # a parede debaixo da de cima
	certo = _ve("a de cima ficou", m.barra(Q + Vector3i(4, 6, 2)) and c.em(Q + Vector3i(6, 4, 2)) != null) and certo
	_limpar()
	return certo

func test_fundacao_em_morro() -> bool:
	var c := _montar(2)  # desce 1 a cada 2: 2 blocos ao longo dela
	var m := Jogo.mundo
	var certo := _por(&"fundacao", Q + Vector3i(1, 0, 1))
	for x in 5:
		var y := Y - 1
		while not m.solido(Vector3i(Q.x + x, y, Q.z)):
			certo = _ve("vão cheio em %d,%d" % [x, y], m.barra(Vector3i(Q.x + x, y, Q.z)) and m.barra(Vector3i(Q.x + x, y, Q.z + 2))) and certo
			y -= 1
	certo = _ve("achou o chão mais alto", c.encaixe(&"fundacao", Vector3i(62, Y, 62), 0, Vector3(62, Y, 55))["p"].y == Y) and certo
	_limpar()
	c = _montar(1)
	certo = _ve("barranco de mais não", c.pode_colocar(&"fundacao", Vector3i(68, Y, 61)) != "") and certo
	_limpar()
	return certo

# O telhado se acerta pelo conjunto: um módulo tem 2 de alto, dois por dois têm 4, e em L cada braço tem a sua cumeeira.
func test_telhado_se_acerta() -> bool:
	var um := Telhado.aguas({Vector2i(0, 0): 0})
	var certo := _ve("um: duas águas", um.size() == 1 and Telhado.altura(um, Vector2(2, 2)) == 2.0 and Telhado.altura(um, Vector2(0, 2)) == 2.0)
	certo = _ve("girou, a cumeeira vai pro z", Telhado.altura(Telhado.aguas({Vector2i(0, 0): 1}), Vector2(0, 2)) == 0.0) and certo
	var dois := Telhado.aguas({Vector2i(0, 0): 1, Vector2i(1, 0): 1})
	certo = _ve("dois: a cumeeira segue o comprido", Telhado.altura(dois, Vector2(1, 2)) == 2.0 and Telhado.altura(dois, Vector2(4, 0)) == 0.0) and certo
	var quatro := Telhado.aguas({Vector2i(0, 0): 0, Vector2i(1, 0): 0, Vector2i(0, 1): 0, Vector2i(1, 1): 0})
	certo = _ve("quatro: um telhado só", quatro.size() == 1 and Telhado.altura(quatro, Vector2(4, 4)) == 4.0) and certo
	var ele := Telhado.aguas({Vector2i(0, 0): 0, Vector2i(1, 0): 0, Vector2i(0, 1): 0})
	certo = _ve("L: duas cumeeiras", ele.size() == 2 and Telhado.altura(ele, Vector2(7, 2)) == 2.0 and Telhado.altura(ele, Vector2(2, 7)) == 2.0) and certo
	var c := _montar()
	certo = _por(&"fundacao", Q + Vector3i(1, 0, 1)) and _comodo(Q + Vector3i.UP) and _por(&"telhado", Q + Vector3i(1, 4, 1)) and certo
	certo = _ve("tapa o céu", Jogo.mundo.coberto(Vector3(Q) + Vector3(2.5, 1, 2.5)) and not Jogo.mundo.coberto(Vector3(Q) + Vector3(-3, 1, 2))) and certo
	certo = _ve("empena fechada", Jogo.mundo.barra(Q + Vector3i(0, 5, 2)) and Jogo.mundo.barra(Q + Vector3i(0, 4, 2)) and not Jogo.mundo.barra(Q + Vector3i(2, 4, 2))) and certo
	certo = _ve("sobe em degraus", _anda(Vector3(Q) + Vector3(2.5, 4, 0.5), Vector3(0, 0, 2), 1.0).y == Q.y + 6.0) and certo
	c.quebrar(Q + Vector3i(2, 5, 2))
	certo = _ve("quebrou, abriu", not Jogo.mundo.coberto(Vector3(Q) + Vector3(2.5, 1, 2.5))) and certo
	_limpar()
	return certo

func test_vai_e_volta_no_save() -> bool:
	var c := _montar(3)
	var certo := _por(&"fundacao", Q + Vector3i(1, 0, 1)) and _por(&"fundacao", Q + Vector3i(5, 0, 1)) and _comodo(Q + Vector3i.UP)
	certo = _por(&"telhado", Q + Vector3i(1, 4, 1)) and _por(&"telhado", Q + Vector3i(5, 4, 1)) and _por(&"bau", Q + Vector3i(2, 1, 2)) and certo
	c.em(Q + Vector3i(2, 1, 4)).interagir()
	var foto := func() -> Dictionary:
		var duro := {}
		for p: Vector3i in Jogo.mundo.ocupados:
			duro[p] = [Jogo.mundo.ocupados[p].tipo, Jogo.mundo.barra(p)]
		return duro
	var antes: Dictionary = foto.call()
	var guardado: Variant = JSON.parse_string(JSON.stringify(c.salvar()))
	c.carregar({})
	certo = _ve("esvaziou", Jogo.mundo.ocupados.is_empty()) and certo
	c.carregar(guardado)
	certo = _ve("voltou igual, com a porta aberta", foto.call() == antes and not Jogo.mundo.barra(Q + Vector3i(2, 1, 4))) and certo
	_limpar()
	return certo

func _olha(id: StringName, de: Vector3, pra: Vector3, ate := 9.0) -> Dictionary:
	return Encaixe.achar(id, 0, {"origem": de, "dir": (pra - de).normalized(), "ate": ate}, de, Jogo.construcao)

# Sem mira de precisão: olhou mais ou menos pro lado, a vaga é a certa.
func test_a_vaga_vem_ate_a_mira() -> bool:
	var c := _montar()
	var olho := Vector3(Q) + Vector3(2.5, 2.62, 2.5)
	var certo := _ve("sem fundação não tem vaga", _olha(&"parede", olho, olho + Vector3(0, -0.3, -1)).is_empty())
	certo = _por(&"fundacao", Q + Vector3i(1, 0, 1)) and certo
	for lado: Array in [[Vector3(0, 0, -1), Vector3i(1, 1, 0), 0], [Vector3(0, 0, 1), Vector3i(1, 1, 4), 0], [Vector3(-1, 0, 0), Vector3i(0, 1, 1), 1], [Vector3(1, 0, 0), Vector3i(4, 1, 1), 1]]:
		for desvio: Vector3 in [Vector3.ZERO, Vector3(0.35, 0, 0.35), Vector3(-0.35, 0, -0.35), Vector3(0, -0.8, 0), Vector3(0, 0.5, 0)]:
			var v := _olha(&"parede", olho, olho + lado[0] + desvio, 1.9 if desvio.y < -0.5 else 9.0)
			certo = _ve("parede pro lado %s desvio %s: %s" % [lado[0], desvio, v], v.get("p") == Q + lado[1] and v.get("dir") == lado[2]) and certo
	# a segunda fundação gruda na primeira, mesmo mirando meio torto
	var v := _olha(&"fundacao", Vector3(Q) + Vector3(2.5, 2.6, 2.5), Vector3(Q) + Vector3(6, 0, 3.1), 4.2)
	certo = _ve("fundação gruda: %s" % v, v.get("p") == Q + Vector3i(5, 0, 1)) and certo
	certo = _ve("telhado só com parede", _olha(&"telhado", olho, olho + Vector3(0.1, 1, 0)).is_empty()) and certo
	certo = _comodo(Q + Vector3i.UP) and certo
	v = _olha(&"telhado", olho, olho + Vector3(0.2, 1, 0.1))
	certo = _ve("telhado em cima: %s" % v, v.get("p") == Q + Vector3i(1, 4, 1)) and certo
	_limpar()
	return certo

# Quem apoia em peça cai junto quando ela some; bloco solto não atrapalha a conta de antes.
func test_tocha_na_parede_e_coisa_no_chao() -> bool:
	var c := _montar()
	var certo := _por(&"fundacao", Q + Vector3i(1, 0, 1)) and _comodo(Q + Vector3i.UP)
	certo = _por(&"tocha", Q + Vector3i(2, 2, 1), 4 + Construcao.LADOS.find(Vector3i.FORWARD)) and certo
	certo = _por(&"bau", Q + Vector3i(2, 1, 2)) and certo
	certo = _ve("chão com baú em cima não quebra", c.em(Q + Vector3i(1, 0, 1)).golpear(&"machado4") != "") and certo
	c.quebrar(Q + Vector3i(2, 1, 0))
	certo = _ve("tocha caiu com a parede", c.em(Q + Vector3i(2, 2, 1)) == null) and certo
	var d := Drop.new()
	Jogo.drops.add_child(d)
	d.configurar(&"pedra", 1, 9.0)
	d.position = Vector3(Q) + Vector3(1.5, 1.4, 3.5)
	for i in 60:
		d._cair(1.0 / 60.0)
	certo = _ve("item largado fica no chão da casa: %f" % d.position.y, is_equal_approx(d.position.y, Q.y + 1.0)) and certo
	_limpar()
	return certo
