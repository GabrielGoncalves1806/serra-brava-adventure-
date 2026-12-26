extends RefCounted
class_name Ruinas
# O que sobrou de quem caiu aqui antes: cinco lugares na superfície e uma página no fundo da caverna.
# Só o plano; quem põe os blocos e os objetos é o Gerador, e os baús, a Principal, num mundo novo.

const TAM := Mundo.TAM.x
const AREA := TAM * TAM
const TETO := Mundo.TAM.y - 14  # a torre, e quem sobe nela, têm que caber embaixo do fim do mundo
# bioma (ou biomas), raio do terreiro, distância do começo (de, até)
const TIPOS := {
	"circulo": [[Terreno.Bioma.CAMPO], 5, 29.0, 50.0],
	"casa": [[Terreno.Bioma.MATA], 5, 48.0, 98.0],
	"torre": [[Terreno.Bioma.SERRA], 4, 48.0, 98.0],
	"templo": [[Terreno.Bioma.PANTANO], 6, 46.0, 98.0],
	"acampamento": [[Terreno.Bioma.MATA, Terreno.Bioma.CAMPO, Terreno.Bioma.SERRA], 4, 66.0, 100.0],
}
const COMUM := {"semente_milho": [2, 5], "semente_batata": [2, 5], "assada": [1, 3], "tocha": [2, 6], "cipo": [4, 9], "tabua": [4, 10], "pele": [1, 3]}
const RARO := {"lingote_cobre": [2, 4], "lingote_ferro": [1, 3], "bronze": [1, 2], "remedio": [1, 2], "fio_cobre": [2, 4], "engrenagem": [1, 2]}

var lista: Array[Dictionary] = []    # {tipo, pos: Vector3i (centro, onde se pisa), raio}
var blocos: Dictionary = {}          # índice -> Bloco
var objetos: Array[Dictionary] = []  # como os do Gerador, com giro
var baus: Array[Dictionary] = []     # {pos, giro, tem: {id: n}}
var reservadas: Dictionary = {}      # índice em que nenhum veio pode nascer
var _t: Terreno
var _sorte := RandomNumberGenerator.new()
var _centro := Vector3i.ZERO
var _giro := 0
var _com_paginas := true             # o diário está inteiro na ilha de casa

# quais = os TIPOS que têm aqui
func _init(terreno: Terreno, quais: Array = TIPOS.keys(), com_paginas := true) -> void:
	_t = terreno
	_com_paginas = com_paginas
	_sorte.seed = hash(terreno.semente * 17 + 3)
	for tipo: String in quais:
		var onde := _achar_lugar(TIPOS[tipo])
		if onde == Vector2i.ZERO:
			push_warning("Ilha %d: sem lugar pra %s" % [_t.semente, tipo])
			continue
		_aplainar(onde, TIPOS[tipo][1])
		lista.append({"tipo": tipo, "pos": _centro, "raio": TIPOS[tipo][1]})
		call("_" + tipo)
	if com_paginas:
		_no_fundo()

# O lugar mais plano entre muitos sorteados, longe de boca, de rio e das outras.
func _achar_lugar(info: Array) -> Vector2i:
	var melhor := Vector2i.ZERO
	var menos := 99
	for tentativa in 900:
		var p := Vector2(Terreno.MEIO, Terreno.MEIO) + Vector2.from_angle(_sorte.randf() * TAU) * _sorte.randf_range(info[2], info[3])
		var c := Vector2i(p)
		if not _t.bioma[c.x + c.y * TAM] in info[0]:
			continue
		if lista.any(func(r: Dictionary) -> bool: return Vector2(r["pos"].x, r["pos"].z).distance_to(p) < 24.0) \
				or _t.cavernas.bocas.any(func(b: Dictionary) -> bool: return Vector2(b["pos"].x, b["pos"].z).distance_to(p) < 18.0):
			continue
		var desnivel := _desnivel(c, info[1] + 1)
		if desnivel < menos:
			menos = desnivel
			melhor = c
		if menos == 0:
			break
	return melhor if menos <= 5 else Vector2i.ZERO

# Diferença entre o ponto mais alto e o mais baixo do terreiro; 99 = não serve.
func _desnivel(c: Vector2i, raio: int) -> int:
	var alto := 0
	var baixo := 99
	for x in range(-raio, raio + 1, 1):
		for z in range(-raio, raio + 1, 1):
			var i := c.x + x + (c.y + z) * TAM
			if x * x + z * z > raio * raio:
				continue
			if _t.bioma[i] == Terreno.Bioma.MAR or _t.margem[i] < 5.0 or _t.cavernas.rampas.has(i):
				return 99
			var y := maxi(_t.topo[i], Terreno.NIVEL)  # poça a gente aterra
			if y > TETO:
				return 99
			alto = maxi(alto, y)
			baixo = mini(baixo, y)
	return alto - baixo

func _aplainar(c: Vector2i, raio: int) -> void:
	var y := maxi(_t.topo[c.x + c.y * TAM], Terreno.NIVEL)
	_giro = _sorte.randi() % 4
	_centro = Vector3i(c.x, y + 1, c.y)
	for x in range(-raio - 2, raio + 3):
		for z in range(-raio - 2, raio + 3):
			var i := c.x + x + (c.y + z) * TAM
			var longe := Vector2(x, z).length()
			if longe > raio + 2:
				continue
			_t.cavernas.limpas[i] = true
			if longe <= raio + 0.5:
				_t.topo[i] = y
			elif _t.topo[i] > 0:  # a beirada faz a rampa: ninguém fica preso
				_t.topo[i] = clampi(_t.topo[i], y - ceili(longe - raio), y + ceili(longe - raio))

# Do plano (x pro lado, z pra frente) pro mapa, já girado.
func _em(x: int, y: int, z: int) -> Vector3i:
	for k in _giro:
		var antes := x
		x = z
		z = -antes
	return _centro + Vector3i(x, y, z)

func _bloco(x: int, y: int, z: int, id := Mundo.Bloco.RUINA) -> void:
	var p := _em(x, y, z)
	blocos[p.x + p.z * TAM + p.y * AREA] = id

func _objeto(tipo: String, x: int, y: int, z: int, vira := 0.0) -> void:
	if not _com_paginas and tipo.begins_with("pagina_"):
		return
	objetos.append({"tipo": tipo, "pos": _em(x, y, z), "giro": _giro * PI / 2.0 + vira})

# Bloco com a página em cima, na altura da mão.
func _pedestal(n: int, x: int, z: int) -> void:
	_bloco(x, 0, z)
	_objeto("pagina_%d" % n, x, 1, z)

func _bau(x: int, z: int, vira := 0) -> void:
	var tem := {}
	for par: Array in [[COMUM, 3], [RARO, _sorte.randi_range(1, 2)]]:
		var ids: Array = par[0].keys()
		for k in par[1]:
			var id: String = ids.pop_at(_sorte.randi() % ids.size())
			tem[id] = _sorte.randi_range(par[0][id][0], par[0][id][1])
	baus.append({"pos": _em(x, 0, z), "giro": (_giro + vira) % 4, "tem": tem})

func _circulo() -> void:
	for k in 7:
		var d := Vector2.from_angle(k * TAU / 7.0) * 4.0
		_objeto("menir" if k % 3 != 1 else "menir_2", roundi(d.x), 0, roundi(d.y), atan2(-d.x, -d.y))
	_pedestal(1, 0, 0)

# Parede em volta, gasta de um jeito diferente em cada canto, com a porta na frente.
func _parede(x: int, z: int, alto: int, gasta: int) -> void:
	for y in maxi(0, alto - _sorte.randi_range(0, gasta)):
		_bloco(x, y, z)

func _casa() -> void:
	for x in range(-3, 4):
		for z in range(-3, 3):
			if absi(x) == 3 or z == -3 or z == 2:
				if not (z == 2 and x in [0, 1]):
					_parede(x, z, 3, 3 if (x + z) % 2 == 0 else 1)
			elif _sorte.randf() < 0.75:
				_bloco(x, -1, z)
	_objeto("mesa_velha", -1, 0, -2)
	_objeto("ossada", 2, 0, -2, -PI / 4.0)
	_objeto("pagina_2", 1, 0, -2)
	_bau(-2, 0, 1)

# Oca, com escada em volta do miolo. A página fica lá em cima.
func _torre() -> void:
	for x in range(-2, 3):
		for z in range(-2, 3):
			if (absi(x) == 2 or absi(z) == 2) and not (z == 2 and x == 1):
				_parede(x, z, 9, 3)
	for y in 8:
		_bloco(0, y, 0)
	var volta := [[1, 1], [1, 0], [1, -1], [0, -1], [-1, -1], [-1, 0], [-1, 1], [0, 1]]
	for k in range(1, volta.size()):
		for y in k:
			_bloco(volta[k][0], y, volta[k][1])
	_objeto("pagina_3", 0, 8, 0)
	_bau(-1, 3)

func _templo() -> void:
	for x in range(-3, 4):
		for z in range(-5, 5):
			if _sorte.randf() < 0.7:
				_bloco(x, -1, z)
	for z in [-4, -1, 2, 5]:
		for x in [-4, 4]:
			_objeto("coluna" if _sorte.randf() < 0.5 else "coluna_quebrada", x, 0, z, _sorte.randf() * TAU)
	_objeto("altar", 0, 0, -4)
	_pedestal(4, 0, -2)
	_bau(-2, -4)

func _acampamento() -> void:
	_objeto("tenda_rasgada", 0, 0, -2)
	_objeto("fogueira_velha", 0, 0, 1)
	_objeto("mesa_velha", -3, 0, 0, PI / 3.0)
	_objeto("pagina_5", 1, 0, 0)
	_bau(3, -1, 3)

# A última: na sala funda mais longe de qualquer descida.
func _no_fundo() -> void:
	var c := _t.cavernas
	var melhor := Vector3i.ZERO
	var longe := -1.0
	for s: Dictionary in c.salas[2]:
		var p := Vector3i((s["pos"] as Vector3).floor())
		var d := INF
		for outra: Dictionary in c.salas[1]:
			d = minf(d, Vector2(outra["pos"].x - p.x, outra["pos"].z - p.z).length())
		if d > longe:
			while not c.pisos.has(p) and p.y < 14:
				p.y += 1
			if c.pisos.has(p):
				longe = d
				melhor = p
	objetos.append({"tipo": "pagina_6", "pos": melhor, "giro": 0.0})
	var do_lado := melhor + Vector3i(1, 0, 1)
	if c.pisos.has(do_lado):
		objetos.append({"tipo": "ossada", "pos": do_lado, "giro": PI * 1.25})
	for x in range(-2, 3):
		for z in range(-2, 3):
			for y in range(-1, 2):
				reservadas[melhor.x + x + (melhor.z + z) * TAM + (melhor.y + y) * AREA] = true
