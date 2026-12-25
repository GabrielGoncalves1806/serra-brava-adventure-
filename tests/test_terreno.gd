extends RefCounted
# A forma da ilha grande (tarefa I1): quatro biomas em toda semente, e dá pra andar por tudo.

const SEMENTES := [1, 2, 3, 777, 12345, 99147, 99999]
const TAM := Mundo.TAM.x
const M := Mundo.MEIO

func test_quatro_biomas_de_bom_tamanho() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var conta := {}
		for b in t.bioma:
			conta[b] = conta.get(b, 0) + 1
		var terra := TAM * TAM - int(conta.get(Terreno.Bioma.MAR, 0))
		for b: int in [Terreno.Bioma.CAMPO, Terreno.Bioma.MATA, Terreno.Bioma.SERRA, Terreno.Bioma.PANTANO]:
			if conta.get(b, 0) < 4500:
				certo = false
		if not certo or terra < 30000 or terra > 46000:
			print("Semente ", semente, ": terra=", terra, " biomas=", conta)
			certo = false
	return certo

# Começo seguro: campo em volta, plano no meio, e nenhum outro bioma a menos de 25 m.
func test_comeca_no_campo() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		for x in range(M - 25, M + 26):
			for z in range(M - 25, M + 26):
				var r := Vector2(x - M, z - M).length()
				var i := x + z * TAM
				if r <= 25 and t.bioma[i] != Terreno.Bioma.CAMPO or r <= 8 and t.topo[i] != Mundo.NIVEL_AGUA + 2:
					print("Semente ", semente, ": ", Vector2i(x, z), " bioma=", t.bioma[i], " topo=", t.topo[i])
					return false
	return certo

func test_mapa_acaba_em_agua() -> bool:
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		for k in TAM:
			for i: int in [k, k + (TAM - 1) * TAM, k * TAM, TAM - 1 + k * TAM]:
				if t.topo[i] != 0:
					print("Semente ", semente, ": terra na beirada do mapa")
					return false
	return true

func test_serra_alta_com_neve_e_pantano_baixo_com_poca() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var blocos := Gerador.gerar(semente)
		var pico := 0
		var neve := 0
		var neve_fora := 0
		var pocas := 0
		var brejo_alto := 0
		var brejo := 0
		for i in TAM * TAM:
			var y := t.topo[i]
			var de_cima := blocos[i + y * TAM * TAM] if y > 0 else 0
			if de_cima == Mundo.Bloco.NEVE:
				neve += 1
				neve_fora += 0 if t.bioma[i] == Terreno.Bioma.SERRA else 1
			if t.bioma[i] == Terreno.Bioma.SERRA:
				pico = maxi(pico, y - Mundo.NIVEL_AGUA)
			elif t.bioma[i] == Terreno.Bioma.PANTANO:
				brejo += 1
				pocas += 1 if y == 0 and not t.rio.has(Vector2i(i % TAM, i / TAM)) else 0
				brejo_alto += 1 if y > Mundo.NIVEL_AGUA + 2 else 0
		if pico < 14 or pico > 27 or neve < 1200 or neve_fora > 0 or pocas < brejo * 0.08 or pocas > brejo * 0.5 or brejo_alto > brejo * 0.05:
			print("Semente ", semente, ": pico=", pico, " neve=", neve, " fora da serra=", neve_fora, " poças=", pocas, "/", brejo, " brejo alto=", brejo_alto)
			certo = false
	return certo

# A pé, subindo um bloco por vez e podendo voltar: quase tudo, em todo bioma.
func test_da_pra_andar_por_todo_bioma() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var visto := PackedByteArray()
		visto.resize(TAM * TAM)
		var fila := PackedInt32Array([M + M * TAM])
		visto[fila[0]] = 1
		var k := 0
		while k < fila.size():
			var a := fila[k]
			k += 1
			var ya := maxi(t.topo[a], Mundo.NIVEL_AGUA - 1)
			for d: int in [1, -1, TAM, -TAM]:
				var b := a + d
				if b >= 0 and b < TAM * TAM and visto[b] == 0 and absi(maxi(t.topo[b], Mundo.NIVEL_AGUA - 1) - ya) <= 1:
					visto[b] = 1
					fila.append(b)
		var total := {}
		var chega := {}
		for i in TAM * TAM:
			if t.bioma[i] != Terreno.Bioma.MAR:
				total[t.bioma[i]] = total.get(t.bioma[i], 0) + 1
				chega[t.bioma[i]] = chega.get(t.bioma[i], 0) + visto[i]
		for b: int in total:
			if chega[b] < total[b] * (0.85 if b == Terreno.Bioma.SERRA else 0.95):
				print("Semente ", semente, ", bioma ", b, ": chega em ", chega[b], " de ", total[b])
				certo = false
	return certo

# O que só existe em cada um. Pântano e mata ganham o seu na I2.
func test_ferro_so_na_serra() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var por_bioma := {}
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			var b := t.bioma[o["pos"].x + o["pos"].z * TAM]
			por_bioma[b] = por_bioma.get(b, {})
			por_bioma[b][o["tipo"]] = por_bioma[b].get(o["tipo"], 0) + 1
		for b: int in por_bioma:
			if b != Terreno.Bioma.SERRA and por_bioma[b].has(Mundo.Bloco.FERRO):
				print("Semente ", semente, ": ferro no bioma ", b)
				certo = false
	return certo

func test_mundo_sabe_o_bioma() -> bool:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(777), Gerador.rio(777), Terreno.da(777).bioma)
	var certo := m.bioma(Vector3(M, 34, M)) == Terreno.Bioma.CAMPO and m.bioma(Vector3(-20, 30, 5)) == Terreno.Bioma.MAR
	m.free()
	return certo
