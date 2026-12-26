extends RefCounted
# A dungeon numa ilha de verdade (tarefa W11): acha lugar em rocha inteira e não toca em nada do que é de alguém.

const DE_VERDADE := [12345, 777, 4242]

func _abrir(semente: int) -> Principal:
	Jogo.semente = semente
	Jogo.tempo = 5.0
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	p.objetos.terminar()
	Jogo.fauna.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

# Numa ilha de verdade: acha lugar em rocha inteira. Alguém fez casa, túnel e plantou ali: ela vai pra outro canto, e nada disso muda.
func test_nao_encosta_no_que_e_de_alguem() -> bool:
	for semente: int in DE_VERDADE:
		var p := _abrir(semente)
		var mundo := Jogo.mundo
		var perto := func(l: Dictionary) -> float: return -Vector2(l["canto"].x - Mundo.MEIO, l["canto"].z - Mundo.MEIO).length()
		var certo := [not Jogo.masmorras.is_in_group("persistente")]
		var antes := mundo.blocos.duplicate()
		var achou := Jogo.masmorras.procurar("prova", Rect2i(0, 0, 256, 256), perto)
		certo.append(achou.size() == 2 and mundo.blocos == antes)
		var um: Dictionary = achou[1]
		var seria := Masmorra.new()
		seria.montar(mundo, achou[0], um)
		var dentro := Vector3i(seria.miolo(Planta.ENTRADA).get_center())
		var na_porta := seria.porta_de_fora()
		seria.free()
		# um túnel que passa por onde ela ia ficar, e um baú na porta
		for x in 4:  # ou só um tijolo encravado na rocha, sem buraco nenhum em volta
			if semente != DE_VERDADE[1]:
				mundo.definir_bloco(dentro + Vector3i(x, 0, 0), Mundo.Bloco.AR)
		mundo.definir_bloco(dentro + Vector3i(0, 1, 0), Mundo.Bloco.TIJOLO)
		var bau := na_porta + Vector3i(2, 0, 2)
		bau.y = mundo.altura(bau.x, bau.z)
		Jogo.construcao.achado(&"bau", bau, 0)
		var dele := mundo.diferencas.duplicate()
		antes = mundo.blocos.duplicate()
		var d := Jogo.masmorras.nova("prova", Rect2i(0, 0, 256, 256), perto)
		if d == null:
			_fechar(p)
			return false
		certo.append(d.canto != um["canto"])
		certo.append(mundo.diferencas == dele)
		var fora := 0
		for i in Mundo.CASA:
			if antes[i] != mundo.blocos[i]:
				var c := Mundo.lugar(i)
				fora += 0 if d.dela(c) else 1
		certo.append(fora == 0)
		var longe := true
		for i: int in dele:
			for x: Vector3i in [Vector3i.ZERO, Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
				longe = longe and not d.dela(Mundo.lugar(i) + x * Lote.FOLGA)
		certo.append(longe and Jogo.construcao.em(bau) != null and Fauna._distancia(Vector3(bau), Vector3(d.porta_de_fora())) > 6.0)
		# é caverna de verdade lá dentro, e a rua fica perto dela
		certo.append(mundo.camada(d.miolo(Planta.CENTRO).get_center()) == Mundo.SEM_SOL)
		certo.append(mundo.fundo(Vector3(d.porta_de_fora()) + Vector3(0.5, 0.1, 0.5)) == 0.0)
		d.estado.vitorias = 1  # com as portas abertas
		var entrada := d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, 0, -5))
		certo.append(Trilha.chao(mundo, d.porta_de_fora(), 60, 9000).has(entrada))
		certo.append(Trilha.chao(mundo, entrada, 120, 9000).keys().any(func(c: Vector3i) -> bool: return d.sala_em(Vector3(c) + Vector3.ONE * 0.5) == Planta.CHEFE))
		certo.append(Jogo.masmorras.is_in_group("persistente"))
		var arvores := 0
		for x in range(-1, 2):
			for z in range(-1, 2):
				var c := d.porta_de_fora() + Vector3i(x, 0, z)
				arvores += 1 if mundo.segura_de_longe(Vector3i(c.x, mundo.altura(c.x, c.z), c.z)) or mundo.ocupados.has(c) and mundo.ocupados[c].solido else 0
		certo.append(arvores == 0)
		_fechar(p)
		if certo.has(false):
			push_error("semente %d: %s" % [semente, certo])
			return false
	return true

# Um bloco de alguém, encravado na rocha: nenhuma parte da dungeon chega a menos de FOLGA dele, nem que o lugar fosse o preferido.
func test_a_folga_em_volta_de_cada_bloco() -> bool:
	const Dungeon := preload("res://tests/dungeon_de_teste.gd")
	var m := Dungeon.chato()
	var planta := Planta.gerar("prova", 3)
	var janela := Rect2i(60, 60, 140, 140)
	var qualquer := func(_l: Dictionary) -> float: return 0.0
	var um := Lote.new(m, janela).achar(planta, qualquer)
	var certo := [not um.is_empty()]
	for local: Vector3i in [Vector3i(13, -1, 13), Vector3i(13, 9, 13), Vector3i(13, 3, -6)]:  # no chão do salão, no teto dele, e na sala do chefe
		var p := Lote.girar(local, um["giro"]) + (um["canto"] as Vector3i)
		var l := Lote.new(m, janela)
		l.proibir(p)
		var perto := func(q: Dictionary) -> float: return -Vector3(q["canto"] - um["canto"]).length() - (0.0 if q["giro"] == um["giro"] else 0.5)
		var outro := l.achar(planta, perto)
		var d := Masmorra.new()
		d.montar(m, planta, outro)
		certo.append(outro != um)
		for k in 27:
			certo.append(not d.dela(p + (Vector3i(k % 3, k / 3 % 3, k / 9) - Vector3i.ONE) * (Lote.FOLGA - 1)))
		d.free()
	m.free()
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
