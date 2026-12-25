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
# chance de veio por coluna, e o que sai: [até, bloco]
const VEIOS := {
	Terreno.Bioma.CAMPO: [0.006, [[0.5, Mundo.Bloco.COBRE], [1.0, Mundo.Bloco.ESTANHO]]],
	Terreno.Bioma.MATA: [0.004, [[0.5, Mundo.Bloco.COBRE], [1.0, Mundo.Bloco.ESTANHO]]],
	Terreno.Bioma.SERRA: [0.009, [[0.6, Mundo.Bloco.FERRO], [0.8, Mundo.Bloco.COBRE], [1.0, Mundo.Bloco.ESTANHO]]],
	Terreno.Bioma.PANTANO: [0.002, [[0.5, Mundo.Bloco.COBRE], [1.0, Mundo.Bloco.ESTANHO]]],
}
const NATUREZA := {
	Terreno.Bioma.CAMPO: [0.05, [[0.17, "arvore"], [0.33, "pedra"], [0.50, "arbusto"], [0.67, "graveto"], [0.83, "pedrinha"], [1.0, "cipo"]]],
	Terreno.Bioma.MATA: [0.15, [[0.60, "arvore_mata"], [0.64, "pedra"], [0.66, "arbusto"], [0.76, "graveto"], [0.79, "pedrinha"], [0.88, "cipo"],
		[0.94, "cogumelo"], [1.0, "tronco"]]],
	Terreno.Bioma.SERRA: [0.04, [[0.35, "arvore"], [0.75, "pedra"], [1.0, "pedrinha"]]],
	Terreno.Bioma.PANTANO: [0.06, [[0.50, "arvore_brejo"], [0.56, "flor_brejo"], [0.76, "graveto"], [1.0, "cipo"]]],
}
# Embaixo da terra, por andar: [chance numa sala, no túnel], metal, riqueza.
const VEIOS_NO_FUNDO := [
	[[0.040, 0.012], [[0.65, "veio_cobre"], [1.0, "veio_estanho"]], [[0.25, "_pobre"], [0.85, ""], [1.0, "_rico"]]],
	[[0.040, 0.012], [[0.50, "veio_estanho"], [0.70, "veio_cobre"], [1.0, "veio_ferro"]], [[0.10, "_pobre"], [0.65, ""], [1.0, "_rico"]]],
	[[0.045, 0.014], [[0.65, "veio_ferro"], [0.85, "veio_estanho"], [1.0, "veio_cobre"]], [[0.40, ""], [1.0, "_rico"]]],
]
const CRISTAL := [0.0, 0.004, 0.022]  # chance por andar, só nas salas
const POBRE_FORA := 0.75  # na superfície, quase todo veio é pobre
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

# Os veios fazem parte do terreno: viram bloco na superfície.
static func gerar_com_veios(semente: int) -> PackedByteArray:
	var blocos := gerar(semente).duplicate()
	for o: Dictionary in objetos(semente, blocos):
		if o["tipo"] is int:
			blocos[Mundo.indice(o["pos"])] = o["tipo"]
	return blocos

# [{tipo, pos}]. Minério vem com o número do bloco; o resto, com o nome.
static func objetos(semente: int, _blocos_da_ilha: PackedByteArray) -> Array:
	var t := Terreno.da(semente)
	var resultado := Array()
	for x in TAM:
		for z in TAM:
			var i := x + z * TAM
			var y := t.topo[i]
			if y == 0 or t.margem[i] < LONGE_DO_RIO or t.cavernas.rampas.has(i) or t.cavernas.limpas.has(i):
				continue
			var veio: Array = VEIOS[t.bioma[i]]
			if _hash(semente, x, z) < veio[0]:
				resultado.append({"tipo": _sortear(veio[1], _hash(semente, x + 1000, z + 1000)), "pos": Vector3i(x, y, z),
					"riqueza": "_pobre" if _hash(semente, x + 3000, z + 3000) < POBRE_FORA else ""})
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
			continue
		if c.na_sala(p) or sorte < chance[1] and c.encostado(i):
			var qual: String = _sortear(VEIOS_NO_FUNDO[andar][1], _hash(semente + p.y, p.x + 6000, p.z + 6000)) \
				+ _sortear(VEIOS_NO_FUNDO[andar][2], _hash(semente + p.y, p.x + 7000, p.z + 7000))
			resultado.append({"tipo": qual, "pos": p})

static func _sortear(tabela: Array, sorte: float) -> Variant:
	for linha: Array in tabela:
		if sorte < linha[0]:
			return linha[1]
	return tabela[-1][1]
