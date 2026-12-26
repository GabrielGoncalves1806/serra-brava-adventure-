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
		var andar: Array = ANDARES[n]
		for metal: int in andar[2]:
			for vez: int in andar[2][metal]:
				var quantos := sorte.randi_range(andar[0], andar[1])
				for tentativa in TENTATIVAS:
					var grupo := _tentar(t, achados, pisos[n][sorte.randi() % pisos[n].size()], quantos, sorte)
					if grupo.size() == quantos:
						for i in grupo:
							achados[i] = metal
						break
	return achados

# Na parede do lado deste chão, à vista ou uns blocos pra dentro. Vazio = aqui não dá.
static func _tentar(t: Terreno, achados: Dictionary, chao: int, quantos: int, sorte: RandomNumberGenerator) -> Array[int]:
	var pra_dentro: int = LADOS[sorte.randi() % 4]
	var escondido := sorte.randf() < ESCONDIDO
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
