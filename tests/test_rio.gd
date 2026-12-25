extends RefCounted
# O rio que toca a roda d'água (tarefa A1): existe em toda ilha, corre até o mar e não prende ninguém.

const SEMENTES := [1, 2, 3, 777, 12345, 99147, 99999]
const LADOS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const TAM := Mundo.TAM.x
const COMECO := Vector2i(Mundo.MEIO, Mundo.MEIO)

func _agua(blocos: PackedByteArray, c: Vector2i) -> bool:
	return blocos[Mundo.indice(Vector3i(c.x, Mundo.NIVEL_AGUA, c.y))] == Mundo.Bloco.AGUA

func test_nasce_na_ilha_e_chega_no_mar() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var rio := Gerador.rio(semente)
		var blocos := Gerador.gerar(semente)
		var no_mar := false
		var perto := INF
		for c: Vector2i in rio:
			certo = certo and _agua(blocos, c)
			perto = minf(perto, Vector2(c - COMECO).length())
			for d in LADOS:
				no_mar = no_mar or not rio.has(c + d) and _agua(blocos, c + d)
		# inteiro: dá pra ir de uma célula a qualquer outra sem sair dele
		var visto := {}
		var fila: Array = [rio.keys()[0]]
		visto[fila[0]] = true
		while not fila.is_empty():
			var a: Vector2i = fila.pop_back()
			for d in LADOS:
				if rio.has(a + d) and not visto.has(a + d):
					visto[a + d] = true
					fila.append(a + d)
		if not certo or not no_mar or visto.size() != rio.size() or rio.size() < 400 or perto < 12 or perto > 22:
			print("Semente ", semente, ": no mar=", no_mar, " células=", rio.size(), " ligadas=", visto.size(), " do centro=", perto)
			certo = false
	return certo

func test_mesma_semente_mesmo_rio() -> bool:
	return Gerador.rio(5) == Gerador.rio(5) and Gerador.rio(5) != Gerador.rio(6)

# Quem cai no rio sai andando, e do lado dele tem chão plano pra construir.
func test_da_pra_entrar_sair_e_construir_do_lado() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var m := Mundo.new()
		m.iniciar(Gerador.gerar(semente))
		var alturas := PackedInt32Array()
		for i in TAM * TAM:
			alturas.append(m.altura(i % TAM, i / TAM))
		m.free()
		var visto := {COMECO: true}
		var fila: Array[Vector2i] = [COMECO]
		while not fila.is_empty():
			var a: Vector2i = fila.pop_back()
			for d in LADOS:
				var b := a + d
				if b.x >= 0 and b.y >= 0 and b.x < TAM and b.y < TAM and not visto.has(b) \
						and absi(alturas[b.x + b.y * TAM] - alturas[a.x + a.y * TAM]) <= 1:
					visto[b] = true
					fila.append(b)
		var rio := Gerador.rio(semente)
		var presos := 0
		var planos := 0
		for c: Vector2i in rio:
			presos += 0 if visto.has(c) else 1
			for d in LADOS:
				if not rio.has(c + d) and range(1, 4).all(func(k: int) -> bool: return alturas[c.x + d.x * k + (c.y + d.y * k) * TAM] == Mundo.NIVEL_AGUA + 1):
					planos += 1
		if presos > 0 or planos < 40:
			print("Semente ", semente, ": presos=", presos, " lugares planos=", planos)
			certo = false
	return certo

# A roda ocupa 3 blocos no sentido da água: tem que ter onde pôr.
func test_correnteza() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var m := Mundo.new()
		m.iniciar(Gerador.gerar(semente), Gerador.rio(semente))
		var corre := 0
		var rodas := 0
		for c: Vector2i in m.rio:
			var p := Vector3i(c.x, Mundo.NIVEL_AGUA, c.y)
			var d := m.correnteza(p)
			if d == Vector3i.ZERO:
				continue
			corre += 1
			certo = certo and absi(d.x) + absi(d.z) == 1 and d.y == 0
			if m.correnteza(p + d) != Vector3i.ZERO and m.correnteza(p - d) != Vector3i.ZERO:
				rodas += 1
		certo = certo and m.correnteza(Vector3i(1, Mundo.NIVEL_AGUA, 1)) == Vector3i.ZERO  # mar
		certo = certo and m.correnteza(Vector3i(COMECO.x, Mundo.NIVEL_AGUA, COMECO.y)) == Vector3i.ZERO  # terra
		if corre < m.rio.size() * 0.7 or rodas < 60:
			print("Semente ", semente, ": corre=", corre, " de ", m.rio.size(), " lugares de roda=", rodas)
			certo = false
		# aterrou, parou
		var c: Vector2i = m.rio.keys().filter(func(k: Vector2i) -> bool: return m.rio[k] != Vector2i.ZERO)[0]
		m.definir_bloco(Vector3i(c.x, Mundo.NIVEL_AGUA, c.y), Mundo.Bloco.TERRA)
		certo = certo and m.correnteza(Vector3i(c.x, Mundo.NIVEL_AGUA, c.y)) == Vector3i.ZERO
		m.free()
	return certo

func test_nada_nasce_dentro_do_rio() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var rio := Gerador.rio(semente)
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			certo = certo and (not rio.has(Vector2i(o["pos"].x, o["pos"].z)) or o["pos"].y < Mundo.NIVEL_AGUA - 3)  # embaixo dele tem caverna
	return certo
