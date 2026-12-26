extends RefCounted
# A Ilha Partida (L61): o barco entra pela passagem até o fundo da baía, e o baú do naufrágio se alcança a pé de onde se desce.

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

# A ilha que já está no mundo larga o rascunho: o plano da caverna e o terreno dela não ficam presos um no outro.
func test_ilha_pronta_nao_deixa_sobra_na_memoria() -> bool:
	var ilha := Ilha.new(Ilhas.lista(777).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0], 777).levantar()
	var solto: WeakRef = weakref(ilha.cavernas[0].terreno)
	var certo := [solto.get_ref() != null]
	ilha.esquecer()
	certo.append(solto.get_ref() == null)
	return _certo(certo)

func test_se_entra_de_barco_ate_o_naufragio() -> bool:
	var certo := []
	for semente: int in [777, 12345, 31, 92848, 4, 5, 6]:
		var info: Dictionary = Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "partida")[0]
		var ilha := Ilha.new(info, semente).levantar()
		var m := Mundo.new()
		m.iniciar(Gerador.gerar(777), {}, Terreno.da(777).bioma, Terreno.da(777).topo)
		m.por_terra(ilha.trecho)
		var bau := Vector3(ilha.baus[0]["pos"]) + Vector3(0.5, 0, 0.5)
		# do mar aberto, de um metro em um metro, até encostar perto do baú
		var de := (Vector2(info["centro"]) + (Vector2(Ilhas.CASA["centro"]) - Vector2(info["centro"])).normalized() * 74.0).floor() + Vector2(0.5, 0.5)
		var visto := {de: true}
		var fila := [de]
		var perto := 999.0
		var onde := Vector2.ZERO
		while not fila.is_empty():
			var p: Vector2 = fila.pop_back()
			var falta := p.distance_to(Vector2(bau.x, bau.z))
			if falta < perto:
				perto = falta
				onde = p
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if not visto.has(p + d) and (p + d).distance_to(Vector2(info["centro"])) < 76.0 and Barco.cabe(m, p + d):
					visto[p + d] = true
					fila.append(p + d)
		certo.append(perto < 12.0)
		# e de lá se anda até o lado do baú, subindo e descendo um degrau por vez
		var b := Barco.new()
		b._mundo = m
		b.position = Vector3(onde.x, Barco.TONA, onde.y)
		var desce: Variant = b.onde_descer()
		b.free()
		certo.append(desce != null)
		if desce != null:
			var comeco := Vector3i((desce as Vector3).floor())
			var andou := {comeco: true}
			var passos := [comeco]
			var chegou := false
			while not passos.is_empty() and not chegou:
				var c: Vector3i = passos.pop_back()
				chegou = (Vector3(c) + Vector3(0.5, 0, 0.5)).distance_to(bau) < 2.6
				for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
					for sobe in [0, 1, -1]:
						var n: Vector3i = c + d + Vector3i(0, sobe, 0)
						if not andou.has(n) and (Vector3(n) - bau).length() < 20.0 and m.solido(n + Vector3i.DOWN) and not m.solido(n) and not m.solido(n + Vector3i.UP):
							andou[n] = true
							passos.append(n)
			certo.append(chegou)
		certo.append(ilha.trecho.blocos[ilha.trecho.indice(Vector3i(bau.floor()))] == Mundo.Bloco.AR)
		certo.append(ilha.objetos.values().filter(func(o: Dictionary) -> bool: return o["tipo"] == "cristal_luz").size() >= 3)
		if certo.has(false):
			print("   semente ", semente, " o barco chega a ", perto, " m do baú, desce em ", desce, " baú ", bau)
		m.free()
	return _certo(certo)
