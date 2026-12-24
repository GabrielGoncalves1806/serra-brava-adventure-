extends Node
class_name Gerador

const TAM := 128
const ALTURA := 64
const NIVEL_AGUA := 32
const CENTRO := 64
const RAIO_CENTRO := 8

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

static func _noise(semente: int, x: float, y: float) -> float:
	var i: int = floor(x)
	var j: int = floor(y)
	var u: float = _sm(x - i)
	var vv: float = _sm(y - j)
	return _lerp(_lerp(_hash(semente, i, j), _hash(semente, i + 1, j), u),
	             _lerp(_hash(semente, i, j + 1), _hash(semente, i + 1, j + 1), u), vv)

static func _dist_centro(x: int, z: int) -> float:
	return sqrt(pow(x - CENTRO, 2) + pow(z - CENTRO, 2))

static func _nivel(semente: int, x: int, z: int) -> int:
	var d: float = _dist_centro(x, z) / 64.0
	var n: float = _noise(semente, x / 22.0, z / 22.0) * 0.7 + _noise(semente, x / 10.0 + 40.0, z / 10.0 + 40.0) * 0.3
	var l: int = int(floor((n - 0.22) * 9) + 1)
	l = clamp(l, 1, 5)
	if d > 0.86 + _noise(semente, x / 8.0, z / 8.0) * 0.14:
		l = 0
	# Centro plano e, em volta, no máximo 1 degrau por bloco: senão ele nasce cercado de paredão.
	var degraus := maxi(0, ceili(_dist_centro(x, z)) - RAIO_CENTRO)
	if degraus < 4:
		l = clampi(l, 2 - mini(degraus, 1), 2 + degraus)
	return l

static func _indice(x: int, y: int, z: int) -> int:
	return x + z * TAM + y * TAM * TAM

static func gerar(semente: int) -> PackedByteArray:
	var blocos := PackedByteArray()
	blocos.resize(TAM * TAM * ALTURA)  # tudo AR (0)
	for x in range(TAM):
		for z in range(TAM):
			var lvl: int = _nivel(semente, x, z)
			if lvl == 0:
				blocos[_indice(x, NIVEL_AGUA, z)] = Mundo.Bloco.AGUA
				for y in range(NIVEL_AGUA):
					blocos[_indice(x, y, z)] = Mundo.Bloco.PEDRA
			else:
				var y_s: int = NIVEL_AGUA + lvl
				blocos[_indice(x, y_s, z)] = Mundo.Bloco.TERRA
				blocos[_indice(x, y_s - 1, z)] = Mundo.Bloco.TERRA
				blocos[_indice(x, y_s - 2, z)] = Mundo.Bloco.TERRA
				for y in range(y_s - 2):
					blocos[_indice(x, y, z)] = Mundo.Bloco.PEDRA
	return blocos

# Os veios fazem parte do terreno: viram bloco na superfície.
static func gerar_com_veios(semente: int) -> PackedByteArray:
	var blocos := gerar(semente)
	for o: Dictionary in objetos(semente, blocos):
		if o["tipo"] is int:
			blocos[Mundo.indice(o["pos"])] = o["tipo"]
	return blocos

static func objetos(semente: int, blocos: PackedByteArray) -> Array:
	var resultado := Array()
	for x in range(TAM):
		for z in range(TAM):
			var lvl: int = _nivel(semente, x, z)
			if lvl == 0:
				continue
			var y_s: int = NIVEL_AGUA + lvl
			var d: float = _dist_centro(x, z)
			var h: float = _hash(semente, x, z)
			if h < 0.01:
				var tipo: int = 0
				if d > 40.0:
					var r: float = _hash(semente, x + 1000, z + 1000)
					if r < 0.33:
						tipo = Mundo.Bloco.COBRE
					elif r < 0.66:
						tipo = Mundo.Bloco.ESTANHO
					else:
						tipo = Mundo.Bloco.FERRO
				else:
					var r: float = _hash(semente, x + 1000, z + 1000)
					tipo = Mundo.Bloco.COBRE if r < 0.5 else Mundo.Bloco.ESTANHO
				resultado.append({"tipo": tipo, "pos": Vector3i(x, y_s, z)})
			h = _hash(semente, x + 500, z + 500)
			if h < 0.05:
				var r: float = _hash(semente, x + 2000, z + 2000)
				var tipo_s: String = ""
				if r < 0.17:
					tipo_s = "arvore"
				elif r < 0.33:
					tipo_s = "pedra"
				elif r < 0.50:
					tipo_s = "arbusto"
				elif r < 0.67:
					tipo_s = "graveto"
				elif r < 0.83:
					tipo_s = "pedrinha"
				else:
					tipo_s = "cipo"
				resultado.append({"tipo": tipo_s, "pos": Vector3i(x, y_s + 1, z)})
	return resultado
