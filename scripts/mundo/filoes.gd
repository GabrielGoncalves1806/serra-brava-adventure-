extends RefCounted
class_name Filoes
# Minério dentro da rocha: grupinhos de 2 a 5 blocos na parede da caverna, ou escondidos logo atrás dela.
# Só o plano; quem troca a pedra é o Gerador. Só pedra vira minério: o que é sólido continua igual, e partida antiga também.

const TAM := Mundo.TAM.x
const AREA := TAM * TAM
const LADOS := [1, -1, TAM, -TAM]
# por andar: blocos em cada um (de, até), e quantos de cada metal. Conta fixa: nenhuma ilha sai pobre por azar
const ANDARES := [
	[2, 3, {Mundo.Bloco.COBRE: 16, Mundo.Bloco.ESTANHO: 6}],
	[2, 4, {Mundo.Bloco.COBRE: 7, Mundo.Bloco.ESTANHO: 5, Mundo.Bloco.FERRO: 7}],
	[3, 5, {Mundo.Bloco.COBRE: 5, Mundo.Bloco.ESTANHO: 3, Mundo.Bloco.FERRO: 10}],
]
# o carvão é sorteado depois e à parte, pra não tirar nenhum metal do lugar
const CARVAO := [[2, 4, 8], [2, 4, 7], [2, 3, 4]]
const NA_BOCA := [2, 4, 2]     # e mais estes logo na entrada de cada caverna
const PASSOS_DA_BOCA := 40
const TENTATIVAS := 400  # de achar lugar pra cada um
const ESCONDIDO := 0.35  # quantos não aparecem na parede
const ALTO := 3          # começa até esta altura, contando do chão: dá pra ver e alcançar
const TETO := 4          # rocha que sobra até a superfície, como nas cavernas

# índice -> Bloco
static func achar(t: Terreno) -> Dictionary:
	var achados := {}
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(t.semente * 53 + 6)
	var pisos := [[], [], []]
	for p in t.cavernas.pisos:
		pisos[t.cavernas.vazios[Mundo.indice(p)]].append(Mundo.indice(p))
	for n in ANDARES.size():
		for metal: int in ANDARES[n][2]:
			_espalhar(t, achados, pisos[n], [ANDARES[n][0], ANDARES[n][1], ANDARES[n][2][metal]], metal, sorte)
	sorte.seed = hash(t.semente * 71 + 9)
	for n in CARVAO.size():
		_espalhar(t, achados, pisos[n], CARVAO[n], Mundo.Bloco.CARVAO, sorte)
	for aqui in _entradas(t):
		if not aqui.is_empty():
			_espalhar(t, achados, aqui, NA_BOCA, Mundo.Bloco.CARVAO, sorte, 0.0)
	return achados

# O chão de caverna a que se chega andando pouco, de cada boca.
static func _entradas(t: Terreno) -> Array[Array]:
	var chao := {}
	for p in t.cavernas.pisos:
		chao[Mundo.indice(p)] = true
	for i: int in t.cavernas.rampas:
		chao[i + (t.topo[i] + 1) * AREA] = false  # a céu aberto: passa, mas não tem parede
	var entradas: Array[Array] = []
	for boca: Dictionary in t.cavernas.bocas:
		var passos := {Mundo.indice(boca["pos"]): 0}
		var fila := passos.keys()
		var k := 0
		while k < fila.size():
			var a: int = fila[k]
			k += 1
			if passos[a] == PASSOS_DA_BOCA:
				break
			for d: int in LADOS:
				for b: int in [a + d, a + d + AREA, a + d - AREA]:
					if chao.has(b) and not passos.has(b):
						passos[b] = passos[a] + 1
						fila.append(b)
		entradas.append(fila.filter(func(i: int) -> bool: return chao.get(i, false)))
	return entradas

# como: [de, até, quantos filões]
static func _espalhar(t: Terreno, achados: Dictionary, pisos: Array, como: Array, metal: int, sorte: RandomNumberGenerator, escondidos := ESCONDIDO) -> void:
	for vez: int in como[2]:
		var quantos := sorte.randi_range(como[0], como[1])
		for tentativa in TENTATIVAS:
			var grupo := _tentar(t, achados, pisos[sorte.randi() % pisos.size()], quantos, sorte, escondidos)
			if grupo.size() == quantos:
				for i in grupo:
					achados[i] = metal
				break

# Na parede do lado deste chão, à vista ou uns blocos pra dentro. Vazio = aqui não dá.
static func _tentar(t: Terreno, achados: Dictionary, chao: int, quantos: int, sorte: RandomNumberGenerator, escondidos: float) -> Array[int]:
	var pra_dentro: int = LADOS[sorte.randi() % 4]
	var escondido := sorte.randf() < escondidos
	var aberto := chao + sorte.randi() % ALTO * AREA
	if not t.cavernas.vazios.has(aberto) or t.cavernas.vazios.has(aberto + pra_dentro):
		return []
	return _crescer(t, achados, aberto + pra_dentro * (3 if escondido else 1), pra_dentro, quantos, escondido, sorte)

# Vai de bloco em bloco, mais pra dentro da rocha que pros lados: quem cava atrás dele acha o resto.
static func _crescer(t: Terreno, achados: Dictionary, comeco: int, pra_dentro: int, quantos: int, escondido: bool, sorte: RandomNumberGenerator) -> Array[int]:
	var grupo: Array[int] = []
	if not _serve(t, achados, grupo, comeco, escondido):
		return grupo
	grupo.append(comeco)
	for tentativa in 20:
		if grupo.size() == quantos:
			break
		var passo: int = [pra_dentro, pra_dentro, 1, -1, TAM, -TAM, AREA, -AREA][sorte.randi() % 8]
		var i := grupo[-1] + passo
		if _serve(t, achados, grupo, i, escondido):
			grupo.append(i)
	return grupo

# Rocha de verdade, longe da superfície, que não é chão de caverna nem encosta em outro filão.
static func _serve(t: Terreno, achados: Dictionary, grupo: Array[int], i: int, escondido: bool) -> bool:
	var vazios := t.cavernas.vazios
	if grupo.has(i) or i < 3 * AREA or vazios.has(i) or vazios.has(i + AREA) or t.ruinas.reservadas.has(i) or t.ruinas.blocos.has(i):
		return false
	var y := i / AREA
	for d: int in [0, 1, -1, TAM, -TAM]:  # nem de lado ele vê o céu
		var topo := t.topo[(i + d) % AREA]
		if y > (Cavernas.SOB_AGUA if topo == 0 else topo - TETO):
			return false
	for d: int in [1, -1, TAM, -TAM, AREA, -AREA]:
		if achados.has(i + d) or escondido and vazios.has(i + d):
			return false
	return true
