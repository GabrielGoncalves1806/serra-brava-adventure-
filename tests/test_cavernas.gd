extends RefCounted
# As cavernas (tarefa K1): do começo do jogo dá pra andar até o fundo de todas, e voltar.

const SEMENTES := [1, 2, 3, 777, 12345, 99147, 99999]
const TAM := Mundo.TAM.x
const AREA := TAM * TAM
const M := Mundo.MEIO

func test_bocas_no_lugar_certo() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var c := t.cavernas
		var perto := INF
		var biomas := {}
		for b: Dictionary in c.bocas:
			var p: Vector3i = b["pos"]
			perto = minf(perto, Vector2(p.x - M, p.z - M).length())
			biomas[t.bioma[p.x + p.z * TAM]] = true
		var colado := 0
		for i: int in c.vazios:
			if Vector2(i % TAM - M, (i / TAM) % TAM - M).length() < 16.0:
				colado += 1
		if c.bocas.size() < 4 or c.bocas.size() > 6 or perto < 20 or perto > 75 or biomas.size() < 2 or biomas.has(Terreno.Bioma.PANTANO) or colado > 0:
			print("Semente ", semente, ": bocas=", c.bocas.size(), " a mais perto=", perto, " biomas=", biomas.keys(), " perto demais do começo=", colado)
			certo = false
	return certo

# Não fura a superfície (a boca é o terreno que desce até ela) e não encosta em água.
func test_nao_fura_o_chao_nem_a_agua() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var blocos := Gerador.gerar(semente)
		var furos := 0
		var molhados := 0
		var cheios := 0
		for i: int in t.cavernas.vazios:
			cheios += 1 if blocos[i] != Mundo.Bloco.AR else 0
			var y := i / AREA
			var topo := t.topo[i % AREA]
			if y < 3 or topo > 0 and y >= topo - 1:
				furos += 1
			for d: int in [1, -1, TAM, -TAM, AREA]:
				if blocos[i + d] == Mundo.Bloco.AGUA:
					molhados += 1
		if furos > 0 or molhados > 0 or cheios > 0:
			print("Semente ", semente, ": furos=", furos, " encosta na água=", molhados, " tapados=", cheios)
			certo = false
	return certo

func test_tres_andares_de_bom_tamanho() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var c := Terreno.da(semente).cavernas
		var andar := [0, 0, 0]
		for p in c.pisos:
			andar[c.vazios[Mundo.indice(p)]] += 1
		if c.pisos.size() < 4000 or c.pisos.size() > 16000 or andar.min() < 700:
			print("Semente ", semente, ": pisos=", c.pisos.size(), " por andar=", andar)
			certo = false
	return certo

# Anda como o jogador: sobe e desce um bloco por vez, com 2 de altura livre. Vai da superfície até lá embaixo.
func test_da_pra_andar_do_comeco_ate_o_fundo() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var blocos := Gerador.gerar(semente)
		var livre := func(i: int) -> bool: return blocos[i] == Mundo.Bloco.AR or blocos[i] == Mundo.Bloco.AGUA
		var comeco := M + M * TAM + (t.topo[M + M * TAM] + 1) * AREA
		var visto := {comeco: true}
		var fila := PackedInt32Array([comeco])
		var k := 0
		while k < fila.size():
			var a := fila[k]
			k += 1
			for d: int in [1, -1, TAM, -TAM]:
				for sobe: int in [0, AREA, -AREA]:
					var b := a + d + sobe
					if visto.has(b) or b < AREA or not livre.call(b) or not livre.call(b + AREA) or livre.call(b - AREA):
						continue
					# subindo, precisa de espaço em cima de onde está; descendo, em cima de onde vai
					if sobe > 0 and not livre.call(a + 2 * AREA) or sobe < 0 and not livre.call(b + 2 * AREA):
						continue
					visto[b] = true
					fila.append(b)
		var chega := 0
		var fundo := 0
		for p in t.cavernas.pisos:
			if visto.has(Mundo.indice(p)):
				chega += 1
				fundo += 1 if p.y < 10 else 0
		var bocas := t.cavernas.bocas.filter(func(b: Dictionary) -> bool: return visto.has(Mundo.indice(b["pos"]))).size()
		if chega < t.cavernas.pisos.size() * 0.93 or fundo < 300 or bocas < t.cavernas.bocas.size():
			print("Semente ", semente, ": chega em ", chega, " de ", t.cavernas.pisos.size(), ", no fundo ", fundo, ", bocas ", bocas, " de ", t.cavernas.bocas.size())
			certo = false
	return certo

func test_mesma_semente_mesma_caverna_e_nao_demora() -> bool:
	Terreno.da(1)
	var antes := Time.get_ticks_msec()
	var a := Terreno.da(4242)
	Gerador.gerar(4242)
	var ms := Time.get_ticks_msec() - antes
	Terreno.da(1)
	var b := Terreno.da(4242)
	var certo := a != b and a.topo == b.topo and a.cavernas.vazios == b.cavernas.vazios and a.cavernas.bocas == b.cavernas.bocas
	if ms > 2000:
		print("gerar levou ", ms, " ms")
		certo = false
	return certo
