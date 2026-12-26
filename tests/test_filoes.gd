extends RefCounted
# Minério só em caverna (tarefa L18): nada na superfície, filão na parede, e a partida antiga continua inteira.

const SEMENTES := [1, 777, 12345, 99147, 99999]
const TAM := Mundo.TAM.x
const AREA := TAM * TAM
const M := Mundo.MEIO
const MINERIOS := [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO]
const EM_VOLTA := [1, -1, TAM, -TAM, AREA, -AREA]

# índice -> Bloco, lido da ilha pronta
func _na_rocha(semente: int) -> Dictionary:
	var blocos := Gerador.gerar(semente)
	var achados := {}
	for id: int in MINERIOS:
		var i := blocos.find(id)
		while i >= 0:
			achados[i] = id
			i = blocos.find(id, i + 1)
	return achados

# [{metal, n, andar (o do chão mais perto), a_vista}]
func _filoes(semente: int) -> Array:
	var tem := _na_rocha(semente)
	var vazios := Terreno.da(semente).cavernas.vazios
	var visto := {}
	var lista := []
	for i: int in tem:
		if visto.has(i):
			continue
		var fila := [i]
		visto[i] = true
		var n := 0
		var a_vista := false
		while not fila.is_empty():
			var a: int = fila.pop_back()
			n += 1
			for d: int in EM_VOLTA:
				a_vista = a_vista or vazios.has(a + d)
				if tem.get(a + d, 0) == tem[i] and not visto.has(a + d):
					visto[a + d] = true
					fila.append(a + d)
		var y := i / AREA
		lista.append({"metal": tem[i], "n": n, "andar": 0 if y >= 19 else (1 if y >= 11 else 2), "a_vista": a_vista})
	return lista

func test_nada_de_minerio_na_superficie() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var fora := 0
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			if not o["tipo"] is String or String(o["tipo"]).begins_with("veio_") and not t.cavernas.vazios.has(Mundo.indice(o["pos"])):
				fora += 1
		var no_ceu := 0
		for i: int in _na_rocha(semente):
			for d: int in [0, 1, -1, TAM, -TAM]:  # por cima e pelos lados, tem rocha
				var topo := t.topo[(i + d) % AREA]
				no_ceu += 1 if i / AREA > (Mundo.NIVEL_AGUA - 3 if topo == 0 else topo - 3) else 0
		if fora + no_ceu > 0:
			print("Semente ", semente, ": ", fora, " veios fora da caverna, ", no_ceu, " blocos perto do céu")
			certo = false
	return certo

func test_filao_na_parede_em_grupinhos() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var lista := _filoes(semente)
		var a_vista := lista.filter(func(f: Dictionary) -> bool: return f["a_vista"]).size()
		var tamanhos := lista.map(func(f: Dictionary) -> int: return f["n"])
		if lista.size() < 45 or lista.size() > 75 or a_vista < lista.size() * 0.45 or a_vista > lista.size() * 0.92 or tamanhos.min() < 2 or tamanhos.max() > 5:
			print("Semente ", semente, ": ", lista.size(), " filões, ", a_vista, " à vista, de ", tamanhos.min(), " a ", tamanhos.max(), " blocos")
			certo = false
	return certo

func test_mais_fundo_mais_rico() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var blocos := [0.0, 0.0, 0.0]
		var quantos := [0, 0, 0]
		var ferro := [0, 0, 0]
		for f: Dictionary in _filoes(semente):
			blocos[f["andar"]] += f["n"]
			quantos[f["andar"]] += 1
			ferro[f["andar"]] += 1 if f["metal"] == Mundo.Bloco.FERRO else 0
		if quantos.min() < 10 or blocos[2] / quantos[2] < blocos[0] / quantos[0] + 0.8 or ferro[0] > 1 or ferro[2] < quantos[2] * 0.4:
			print("Semente ", semente, ": filões por andar ", quantos, ", blocos ", blocos, ", de ferro ", ferro)
			certo = false
	return certo

# Só a pedra vira minério: nada que era vazio, chão de caverna ou ruína muda, então ninguém fica preso nem cai.
func test_so_troca_pedra() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var errados := 0
		for i: int in _na_rocha(semente):
			var chao := t.cavernas.vazios.has(i + AREA)
			errados += 1 if t.cavernas.vazios.has(i) or chao or t.ruinas.blocos.has(i) or t.ruinas.reservadas.has(i) or i < 3 * AREA else 0
		if errados > 0:
			print("Semente ", semente, ": ", errados, " fora do lugar")
			certo = false
	return certo and Filoes.achar(Terreno.da(777)) == Filoes.achar(Terreno.da(777))

# A partida de antes: a mesma ilha, com pedra onde agora tem minério.
func test_partida_antiga_fica_como_estava() -> bool:
	var minerio := _na_rocha(777)
	var de_antes := Gerador.gerar(777).duplicate()
	for i: int in minerio:
		de_antes[i] = Mundo.Bloco.PEDRA
	var antigo := Mundo.new()
	antigo.iniciar(de_antes)
	var lugares := minerio.keys()
	var cavado := Mundo.lugar(lugares[0])       # cavou onde agora tem filão
	var tapado := Mundo.lugar(lugares[40])      # cavou e tapou com terra
	var molhado := Mundo.lugar(lugares[80])     # cavou e pôs água
	antigo.definir_bloco(cavado, Mundo.Bloco.AR)
	antigo.definir_bloco(tapado, Mundo.Bloco.AR)
	antigo.definir_bloco(tapado, Mundo.Bloco.TERRA)
	antigo.definir_bloco(molhado, Mundo.Bloco.AR)
	antigo.por_agua(molhado, Mundo.LAGO, true)
	for y in range(20, 50):  # um poço que passa por dentro da rocha
		antigo.definir_bloco(Vector3i(150, y, 150), Mundo.Bloco.AR)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(antigo.salvar()))
	var novo := Mundo.new()
	novo.iniciar(Gerador.gerar(777))
	novo.carregar(salvo)
	var diferentes := 0
	for i in novo.blocos.size():
		if novo.blocos[i] != antigo.blocos[i] and not (minerio.get(i, -1) == novo.blocos[i] and antigo.blocos[i] == Mundo.Bloco.PEDRA):
			diferentes += 1
	var certo := diferentes == 0 and novo.bloco(cavado) == Mundo.Bloco.AR and novo.bloco(tapado) == Mundo.Bloco.TERRA \
		and novo.agua(molhado) == Mundo.LAGO and novo.bloco(Mundo.lugar(lugares[120])) in MINERIOS
	var de_novo: Dictionary = JSON.parse_string(JSON.stringify(novo.salvar()))
	certo = certo and de_novo == salvo
	if not certo:
		print("diferentes: ", diferentes, ", cavado ", novo.bloco(cavado), ", tapado ", novo.bloco(tapado), ", água ", novo.agua(molhado))
	antigo.free()
	novo.free()
	return certo

# Boca de caverna perto do começo, e cobre à vista logo depois dela.
func test_da_pra_achar_o_primeiro_cobre() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var longe := func(b: Dictionary) -> float: return Vector2(b["pos"].x - M, b["pos"].z - M).length()
		var boca: Dictionary = t.cavernas.bocas.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if longe.call(a) < longe.call(b) else b)
		var passos := _passos_ate_o_cobre(t, boca["pos"])
		if longe.call(boca) > 62.0 or passos < 0 or passos > 90:
			print("Semente ", semente, ": boca a ", longe.call(boca), " m, cobre a ", passos, " passos dela")
			certo = false
	return certo

func _passos_ate_o_cobre(t: Terreno, boca: Vector3i) -> int:
	var cobre := {}
	for o: Dictionary in Gerador.objetos(t.semente, PackedByteArray()):
		if String(o["tipo"]).begins_with("veio_cobre"):
			cobre[Mundo.indice(o["pos"])] = true
	var rocha := _na_rocha(t.semente)
	for i: int in rocha:
		if rocha[i] == Mundo.Bloco.COBRE:
			cobre[i] = true
	var onde := {}
	for p in t.cavernas.pisos:
		onde[Mundo.indice(p)] = true
	for i: int in t.cavernas.rampas:
		onde[i + (t.topo[i] + 1) * AREA] = true
	var passos := {Mundo.indice(boca): 0}
	var fila := [Mundo.indice(boca)]
	var k := 0
	while k < fila.size():
		var a: int = fila[k]
		k += 1
		for d: int in [1, -1, TAM, -TAM]:
			for alto in 3:
				if cobre.has(a + d + alto * AREA):
					return passos[a]
			for sobe: int in [0, AREA, -AREA]:
				var b := a + d + sobe
				if onde.has(b) and not passos.has(b):
					passos[b] = passos[a] + 1
					fila.append(b)
	return -1
