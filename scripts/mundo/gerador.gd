extends Node
class_name Gerador
# Vira o Terreno em blocos e espalha o que nasce em cima dele. Mesma semente, mesmo resultado.

const TAM := Mundo.TAM.x
const AREA := TAM * TAM
const NIVEL := Mundo.NIVEL_AGUA
const FUNDO := 30         # daqui pra baixo é tudo rocha
const PEDRA_DE := 6       # na serra, a partir deste degrau acaba a terra
const NEVE_DE := 9        # e daqui pra cima é neve
const LONGE_DO_RIO := 2.5 # nada nasce colado na água: ali vai a roda
const NATUREZA := {
	Terreno.Bioma.CAMPO: [0.05, [[0.17, "arvore"], [0.33, "pedra"], [0.50, "arbusto"], [0.67, "graveto"], [0.83, "pedrinha"], [1.0, "cipo"]]],
	Terreno.Bioma.MATA: [0.15, [[0.60, "arvore_mata"], [0.64, "pedra"], [0.66, "arbusto"], [0.76, "graveto"], [0.79, "pedrinha"], [0.88, "cipo"],
		[0.94, "cogumelo"], [1.0, "tronco"]]],
	Terreno.Bioma.SERRA: [0.04, [[0.35, "arvore"], [0.75, "pedra"], [1.0, "pedrinha"]]],
	Terreno.Bioma.PANTANO: [0.06, [[0.50, "arvore_brejo"], [0.56, "flor_brejo"], [0.76, "graveto"], [1.0, "cipo"]]],
	Terreno.Bioma.CANION: [0.0, [[1.0, "pedrinha"]]],  # quem planta lá é a Canion
	Terreno.Bioma.OUTONO: [0.0, [[1.0, "pedrinha"]]],  # e aqui, a Outono
}
# Embaixo da terra, por andar: [chance numa sala, no túnel], metal, riqueza.
const VEIOS_NO_FUNDO := [
	[[0.024, 0.007], [[0.65, "veio_cobre"], [1.0, "veio_estanho"]], [[0.25, "_pobre"], [0.85, ""], [1.0, "_rico"]]],
	[[0.024, 0.007], [[0.50, "veio_estanho"], [0.70, "veio_cobre"], [1.0, "veio_ferro"]], [[0.10, "_pobre"], [0.65, ""], [1.0, "_rico"]]],
	[[0.027, 0.008], [[0.65, "veio_ferro"], [0.85, "veio_estanho"], [1.0, "veio_cobre"]], [[0.40, ""], [1.0, "_rico"]]],
]
const CARVAO := [[0.009, 0.004], [0.005, 0.002], [0.003, 0.001]]  # chance por andar: [na sala, no túnel]
const CRISTAL := [0.0, 0.004, 0.022]  # chance por andar, só nas salas
const NA_NEVE := {"arvore": "pinheiro_neve", "pedra": "pedra_neve"}

static var _semente_pronta := -1
static var _blocos := PackedByteArray()

static func _hash(semente: int, x: int, y: int) -> float:
	var v: int = semente
	v = (v + x * 374761393) % 2147483647
	v = (v + y * 668265263) % 2147483647
	v = (v ^ (v >> 13)) * 1274126177
	v = v ^ (v >> 16)
	return (v % 10000) / 10000.0

static func _sm(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

static func _lerp(a: float, b: float, t: float) -> float:
	return a + (b - a) * t

# De um ponto só. Pro mapa inteiro, Ruido.mapa é bem mais rápido.
static func _noise(semente: int, x: float, y: float) -> float:
	var i: int = floor(x)
	var j: int = floor(y)
	var u: float = _sm(x - i)
	var vv: float = _sm(y - j)
	return _lerp(_lerp(_hash(semente, i, j), _hash(semente, i + 1, j), u),
	             _lerp(_hash(semente, i, j + 1), _hash(semente, i + 1, j + 1), u), vv)

static func rio(semente: int) -> Dictionary:
	return Terreno.da(semente).rio

# As outras ilhas do mundo, todas de uma vez. Jogando, quem levanta cada uma na hora certa é o Arquipelago.
static func terras(semente: int) -> Array[Trecho]:
	var todas: Array[Trecho] = []
	for info in Ilhas.lista(semente):
		todas.append(Ilha.new(info, semente).levantar().trecho)
	return todas

# Quem recebe não pode mexer nele: a mesma ilha é entregue de novo pra quem pedir.
static func gerar(semente: int) -> PackedByteArray:
	if semente == _semente_pronta:
		return _blocos
	var t := Terreno.da(semente)
	var blocos := PackedByteArray()
	blocos.resize(AREA * FUNDO)
	blocos.fill(Mundo.Bloco.PEDRA)
	blocos.resize(AREA * Mundo.TAM.y)  # o que cresce vem AR
	for i in AREA:
		var y := t.topo[i]
		if y == 0:
			for k in range(FUNDO, NIVEL):
				blocos[i + k * AREA] = Mundo.Bloco.PEDRA
			blocos[i + NIVEL * AREA] = Mundo.Bloco.AGUA
			continue
		var capa := _capa(t.bioma[i], y - NIVEL, i)
		for k in range(y + 1, FUNDO):  # rampa de caverna mais funda que o mar
			blocos[i + k * AREA] = Mundo.Bloco.AR
		for k in range(FUNDO, y - 2):
			blocos[i + k * AREA] = Mundo.Bloco.PEDRA
		blocos[i + (y - 2) * AREA] = capa.y
		blocos[i + (y - 1) * AREA] = capa.y
		blocos[i + y * AREA] = capa.x
	for i: int in t.cavernas.vazios:
		blocos[i] = Mundo.Bloco.AR
	for i: int in t.ruinas.blocos:
		blocos[i] = t.ruinas.blocos[i]
	var minerio := Filoes.achar(t)
	for i: int in minerio:
		blocos[i] = minerio[i]
	_blocos = blocos
	_semente_pronta = semente
	return blocos

# x = o bloco de cima, y = os dois debaixo dele.
static func _capa(bioma: int, degrau: int, i: int) -> Vector2i:
	if bioma == Terreno.Bioma.PANTANO:
		return Vector2i(Mundo.Bloco.LAMA, Mundo.Bloco.TERRA)
	if bioma == Terreno.Bioma.SERRA:
		var falha := int(_hash(5, i, 77) * 2.0)  # a linha da neve não é uma régua
		if degrau >= NEVE_DE + falha:
			return Vector2i(Mundo.Bloco.NEVE, Mundo.Bloco.PEDRA)
		if degrau >= PEDRA_DE + falha:
			return Vector2i(Mundo.Bloco.PEDRA, Mundo.Bloco.PEDRA)
	return Vector2i(Mundo.Bloco.TERRA, Mundo.Bloco.TERRA)

# [{tipo, pos}]. O minério de dentro da rocha não vem aqui: já é bloco.
static func objetos(semente: int, _blocos_da_ilha: PackedByteArray) -> Array:
	var t := Terreno.da(semente)
	var resultado := Array()
	for x in TAM:
		for z in TAM:
			var i := x + z * TAM
			var y := t.topo[i]
			if y == 0 or t.margem[i] < LONGE_DO_RIO or t.cavernas.rampas.has(i) or t.cavernas.limpas.has(i):
				continue
			var planta: Array = NATUREZA[t.bioma[i]]
			if _hash(semente, x + 500, z + 500) < planta[0]:
				var tipo: String = _sortear(planta[1], _hash(semente, x + 2000, z + 2000))
				if NA_NEVE.has(tipo) and _capa(t.bioma[i], y - NIVEL, i).x == Mundo.Bloco.NEVE:
					tipo = NA_NEVE[tipo]
				resultado.append({"tipo": tipo, "pos": Vector3i(x, y + 1, z)})
	_encher_cavernas(semente, t, resultado)
	resultado.append_array(t.ruinas.objetos)
	return resultado

# Dentro da sala, em qualquer canto; no túnel, só encostado na parede, pra não entupir.
static func _encher_cavernas(semente: int, t: Terreno, resultado: Array) -> void:
	var c := t.cavernas
	for p in c.pisos:
		var i := p.x + p.z * TAM + p.y * AREA
		if t.ruinas.reservadas.has(i):
			continue
		var andar: int = c.vazios[i]
		if _hash(semente + p.y, p.x + 8000, p.z + 8000) < CRISTAL[andar] and c.na_sala(p):
			resultado.append({"tipo": "cristal_luz", "pos": p})
			continue
		var sorte := _hash(semente + p.y, p.x + 5000, p.z + 5000)
		var chance: Array = VEIOS_NO_FUNDO[andar][0]
		if sorte > chance[0] or not c.vazios.has(i + 2 * AREA):
			_talvez_carvao(semente, c, p, andar, resultado)
			continue
		if c.na_sala(p) or sorte < chance[1] and c.encostado(i):
			var qual: String = _sortear(VEIOS_NO_FUNDO[andar][1], _hash(semente + p.y, p.x + 6000, p.z + 6000)) \
				+ _sortear(VEIOS_NO_FUNDO[andar][2], _hash(semente + p.y, p.x + 7000, p.z + 7000))
			resultado.append({"tipo": qual, "pos": p})

# Só onde não ia nascer mais nada: assim o resto da ilha continua como era.
static func _talvez_carvao(semente: int, c: Cavernas, p: Vector3i, andar: int, resultado: Array) -> void:
	var sorte := _hash(semente + p.y, p.x + 9000, p.z + 9000)
	if sorte < CARVAO[andar][0] and (c.na_sala(p) or sorte < CARVAO[andar][1] and c.encostado(p.x + p.z * TAM + p.y * AREA)):
		resultado.append({"tipo": "veio_carvao", "pos": p})

static func _sortear(tabela: Array, sorte: float) -> Variant:
	for linha: Array in tabela:
		if sorte < linha[0]:
			return linha[1]
	return tabela[-1][1]
