extends Node
class_name Gerador

const TAM := 128
const ALTURA := 64
const NIVEL_AGUA := 32
const CENTRO := 64
const RAIO_CENTRO := 8
const MEIO_RIO := 1.6         # metade da largura do rio
const POCO := 3.0             # raio da nascente
const MARGEM_PLANA := 3.5     # contando do último bloco de água
const LONGE_DO_RIO := 9       # daqui pra fora o rio não muda o terreno

static var _semente_do_rio := -1
static var _rio: Dictionary = {}              # Vector2i -> Vector2i da correnteza
static var _ate_o_rio := PackedFloat32Array()  # distância de cada coluna até a água do rio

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

# Só a ilha, sem o rio. 0 = mar.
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

# Nasce num poço, passa do lado do centro e segue pro mar. Mesma semente, mesmo rio.
static func rio(semente: int) -> Dictionary:
	if semente != _semente_do_rio:
		_rio = _cavar_rio(semente)
		_ate_o_rio = _medir_margem()
		_semente_do_rio = semente
	return _rio

static func _cavar_rio(semente: int) -> Dictionary:
	var giro := _hash(semente, 7001, 13) * TAU
	var lado := 1.0 if _hash(semente, 7002, 29) < 0.5 else -1.0
	var pontos := PackedVector2Array()
	for p: Array in [[-25, 46], [0, 34], [60, 18], [125, 27], [150, 74], [165, 110]]:  # graus em volta do centro, distância
		pontos.append(Vector2(CENTRO, CENTRO) + Vector2.from_angle(giro + lado * deg_to_rad(p[0])) * p[1])
	var caminho := PackedVector2Array()
	for i in range(1, pontos.size() - 2):
		for k in 160:
			var t := k / 160.0
			var p := pontos[i].cubic_interpolate(pontos[i + 1], pontos[i - 1], pontos[i + 2], t)
			var de_lado := (pontos[i + 1] - pontos[i]).orthogonal().normalized()
			caminho.append(p + de_lado * (_noise(semente + 3, caminho.size() / 55.0, 0.5) - 0.5) * 10.0)
	var leito := {}
	var corre := Vector2i.ZERO
	var no_mar := 0
	for i in caminho.size():
		var p := caminho[i]
		var c := Vector2i(p.floor())
		if c.x < 1 or c.y < 1 or c.x > TAM - 2 or c.y > TAM - 2:
			break
		no_mar = no_mar + 1 if _nivel(semente, c.x, c.y) == 0 else 0
		if no_mar > 12:
			break
		# só vira quando o outro eixo ganha com folga, pra correnteza não ziguezaguear na diagonal
		var rumo := caminho[mini(i + 12, caminho.size() - 1)] - caminho[maxi(i - 12, 0)]
		if corre == Vector2i.ZERO or (absf(rumo.x) > absf(rumo.y) * 1.3) != (corre.x != 0) and (absf(rumo.y) > absf(rumo.x) * 1.3) != (corre.y != 0):
			corre = Vector2i(int(signf(rumo.x)), 0) if absf(rumo.x) > absf(rumo.y) else Vector2i(0, int(signf(rumo.y)))
		var raio := POCO if i == 0 else MEIO_RIO
		for x in range(floori(p.x - raio), floori(p.x + raio) + 1):
			for z in range(floori(p.y - raio), floori(p.y + raio) + 1):
				var aqui := Vector2i(x, z)
				if Vector2(x + 0.5, z + 0.5).distance_to(p) <= raio and _nivel(semente, x, z) > 0 and not leito.has(aqui):
					leito[aqui] = Vector2i.ZERO if i == 0 else corre
	return _so_o_ligado(leito, Vector2i(caminho[0].floor()))

# Na foz a praia pode separar um bloco do resto: esse fica de fora.
static func _so_o_ligado(leito: Dictionary, nascente: Vector2i) -> Dictionary:
	var ligado := {nascente: leito[nascente]}
	var fila: Array[Vector2i] = [nascente]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if leito.has(c + d) and not ligado.has(c + d):
				ligado[c + d] = leito[c + d]
				fila.append(c + d)
	return ligado

static func _medir_margem() -> PackedFloat32Array:
	var longe := PackedFloat32Array()
	longe.resize(TAM * TAM)
	longe.fill(LONGE_DO_RIO)
	for c: Vector2i in _rio:
		for x in range(maxi(c.x - LONGE_DO_RIO, 0), mini(c.x + LONGE_DO_RIO, TAM - 1) + 1):
			for z in range(maxi(c.y - LONGE_DO_RIO, 0), mini(c.y + LONGE_DO_RIO, TAM - 1) + 1):
				var i := x + z * TAM
				longe[i] = minf(longe[i], Vector2(c - Vector2i(x, z)).length())
	return longe

# Bloco de cima da terra, ou -1 onde é água. Perto do rio o chão desce em degraus até ficar rente a ela.
static func _topo(semente: int, x: int, z: int) -> int:
	var nivel := _nivel(semente, x, z)
	rio(semente)
	var ate := _ate_o_rio[x + z * TAM]
	if nivel == 0 or ate == 0.0:
		return -1
	return NIVEL_AGUA + (nivel if ate >= LONGE_DO_RIO else mini(nivel, maxi(0, ceili(ate - MARGEM_PLANA))))

static func _indice(x: int, y: int, z: int) -> int:
	return x + z * TAM + y * TAM * TAM

static func gerar(semente: int) -> PackedByteArray:
	var blocos := PackedByteArray()
	blocos.resize(TAM * TAM * ALTURA)  # tudo AR (0)
	for x in range(TAM):
		for z in range(TAM):
			var y_s: int = _topo(semente, x, z)
			if y_s < 0:
				blocos[_indice(x, NIVEL_AGUA, z)] = Mundo.Bloco.AGUA
				for y in range(NIVEL_AGUA):
					blocos[_indice(x, y, z)] = Mundo.Bloco.PEDRA
			else:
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
			var y_s: int = _topo(semente, x, z)
			if y_s < 0 or _ate_o_rio[x + z * TAM] < 2.5:  # nem na água nem colado nela: ali vai a roda
				continue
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
