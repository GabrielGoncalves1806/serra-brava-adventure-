extends Node
class_name MalhaAgua
# A água de um pedaço da ilha: o espelho do rio, a corrente que vai ficando rasa e a coluna do que cai.
# A cor do vértice é recado pro shader: rg = pra onde corre, b = quanto a onda mexe nele, a = 1 fonte, 0,5 corrente na altura do rio, 0 mais embaixo.

const CHUNK := Mundo.CHUNK
const LADO := CHUNK + 2  # os `tetos` vêm com uma coluna em volta do pedaço, como na MalhaChunk
const CHEIA := MalhaChunk.ALTURA_AGUA
const PESO_DA_FONTE := 10.0  # senão a beira do rio afunda onde a vala começa
const PARADA := Color(0.5, 0.5, 1.0, 1.0)
# normal, vizinha, e os dois cantos de cima do lado, na ordem de quem olha de fora
const PAREDES := [
	[Vector3i.RIGHT, Vector2i(1, 1), Vector2i(1, 0)], [Vector3i.LEFT, Vector2i(0, 0), Vector2i(0, 1)],
	[Vector3i.BACK, Vector2i(0, 1), Vector2i(1, 1)], [Vector3i.FORWARD, Vector2i(1, 0), Vector2i(0, 0)],
]

static func construir(mundo: Mundo, c: Vector3i, tetos := PackedByteArray(), funda: Malha = null) -> ArrayMesh:
	var malha := Malha.new()
	var y := Mundo.NIVEL_AGUA
	var parada := _tudo_parado(mundo, c)
	for z in range(c.z * CHUNK, (c.z + 1) * CHUNK):
		var linha := mundo.linha(c.x * CHUNK, y, z, CHUNK)
		for x in range(c.x * CHUNK, (c.x + 1) * CHUNK):
			if linha[x - c.x * CHUNK] != Mundo.Bloco.AGUA:
				continue
			if not parada:
				_celula(malha, mundo, Vector3i(x, y, z))
			elif not mundo.solido(Vector3i(x, y + 1, z)):
				malha.face(Vector3(x, y, z), Vector3(1, CHEIA, 1), MalhaChunk.FACES[0], PARADA)
	if PeleLisa.ligada:
		_saia(malha, mundo, c)
	for i: int in mundo.corrente:
		var p := Mundo.lugar(i)
		if p.y != y and Mundo.pedaco(p.x, p.z) == Vector2i(c.x, c.z):
			var escura := funda != null and tetos[p.x - c.x * CHUNK + 1 + (p.z - c.z * CHUNK + 1) * LADO] - (p.y + 1) >= Mundo.ESCURO
			_celula(funda if escura else malha, mundo, p)
	return malha.fechar()

# RASCUNHO: com a PeleLisa a margem recua do bloco, e a água entra mais um por baixo dela.
static func _saia(malha: Malha, mundo: Mundo, c: Vector3i) -> void:
	for z in range(c.z * CHUNK, (c.z + 1) * CHUNK):
		for x in range(c.x * CHUNK, (c.x + 1) * CHUNK):
			var p := Vector3i(x, Mundo.NIVEL_AGUA, z)
			if not mundo.bloco(p) in PeleLisa.NATURAL:
				continue
			for k in 9:
				if mundo.agua(p + Vector3i(k % 3 - 1, 0, k / 3 - 1)) == Mundo.FONTE:
					malha.face(Vector3(p), Vector3(1, CHEIA, 1), MalhaChunk.FACES[0], PARADA)
					break

# Quase toda a ilha: só fonte cercada de terra ou de mais fonte. Aí é um espelho, sem conta nenhuma.
static func _tudo_parado(mundo: Mundo, c: Vector3i) -> bool:
	var x0 := c.x * CHUNK - 1
	for z in range(c.z * CHUNK - 1, (c.z + 1) * CHUNK + 1):
		if mundo.linha(x0, Mundo.NIVEL_AGUA, z, LADO).count(Mundo.Bloco.AR) > 0:
			return false
	for i: int in mundo.corrente:
		var p := Mundo.lugar(i)
		if p.y == Mundo.NIVEL_AGUA and p.x >= x0 and p.x < x0 + LADO and p.z >= c.z * CHUNK - 1 and p.z <= (c.z + 1) * CHUNK:
			return false
	return true

static func _celula(malha: Malha, mundo: Mundo, p: Vector3i) -> void:
	var forca := mundo.agua(p)
	if forca == Mundo.LAGO and _no_meio(mundo, p):
		return
	var cor := PARADA
	if forca != Mundo.FONTE:  # o lago também: parado, mas sem margem no mapa do rio
		var rumo := mundo.rumo(p)
		cor = Color(rumo.x * 0.5 + 0.5, rumo.y * 0.5 + 0.5, 0.0, 0.5 if p.y == Mundo.NIVEL_AGUA else 0.0)
	var altos := {}
	for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		altos[k] = canto(mundo, p.x + k.x, p.y, p.z + k.y)
	if mundo.agua(p + Vector3i.UP) == 0 and not (forca >= Mundo.FONTE and mundo.solido(p + Vector3i.UP)):
		var topo: Array[Vector3] = []
		for k: Vector2i in altos:
			topo.append(Vector3(p) + Vector3(k.x, altos[k], k.y))
		var normal := (topo[2] - topo[0]).cross(topo[1] - topo[0]) + (topo[3] - topo[0]).cross(topo[2] - topo[0])
		malha.quadro(topo, normal.normalized(), altos.values().map(func(h: float) -> Color: return _com_onda(cor, h)))
	for l: Array in PAREDES:
		var q: Vector3i = p + l[0]
		if not Mundo.dentro(q) or mundo.bloco(q) != Mundo.Bloco.AR:
			continue
		var a: Vector2i = l[1]
		var b: Vector2i = l[2]
		var pe_a := Vector3(p) + Vector3(a.x, 0, a.y)
		var pe_b := Vector3(p) + Vector3(b.x, 0, b.y)
		malha.quadro([pe_a + Vector3(0, altos[a], 0), pe_b + Vector3(0, altos[b], 0), pe_b, pe_a], Vector3(l[0]),
			[_com_onda(cor, altos[a]), _com_onda(cor, altos[b]), _com_onda(cor, 0.0), _com_onda(cor, 0.0)])

# Dentro do lago, com água em cima e sem vazio do lado: nenhuma face aparece.
static func _no_meio(mundo: Mundo, p: Vector3i) -> bool:
	return mundo.agua(p + Vector3i.UP) > 0 and PAREDES.all(func(l: Array) -> bool: return mundo.bloco(p + l[0]) != Mundo.Bloco.AR)

# Mesma altura, mesma onda: duas células que dividem o canto mexem juntas. No pé e na coluna cheia, nada mexe.
static func _com_onda(cor: Color, altura: float) -> Color:
	return Color(cor.r, cor.g, altura / CHEIA if altura < 0.99 else 0.0, cor.a)

static func canto(mundo: Mundo, x: int, y: int, z: int) -> float:
	var soma := 0.0
	var peso := 0.0
	for p: Vector3i in [Vector3i(x - 1, y, z - 1), Vector3i(x, y, z - 1), Vector3i(x - 1, y, z), Vector3i(x, y, z)]:
		if not Mundo.dentro(p):  # lá fora é o mar
			soma += CHEIA * PESO_DA_FONTE
			peso += PESO_DA_FONTE
			continue
		var forca := mundo.agua(p)
		if forca == 0:
			if mundo.bloco(p) == Mundo.Bloco.AR:
				peso += 1.0
			continue
		if mundo.agua(p + Vector3i.UP) > 0:
			return 1.0
		var pesa := PESO_DA_FONTE if forca >= Mundo.CAINDO else 1.0
		soma += CHEIA * mini(forca, Mundo.CAINDO) / Mundo.CAINDO * pesa
		peso += pesa
	return soma / peso if peso > 0.0 else 0.0
