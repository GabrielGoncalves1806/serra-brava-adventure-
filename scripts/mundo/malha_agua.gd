extends Node
class_name MalhaAgua
# A água de um pedaço da ilha: o espelho do rio, a corrente que vai ficando rasa e a coluna do que cai.
# A cor do vértice é recado pro shader: rg = pra onde corre, b = quanto a onda mexe nele, a = 1 fonte, 0,5 corrente na altura do rio, 0 mais embaixo.

const CHUNK := Mundo.CHUNK
const LADO := Mundo.TAM.x
const AREA := LADO * LADO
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
		for x in range(c.x * CHUNK, (c.x + 1) * CHUNK):
			if mundo.blocos[x + z * LADO + y * AREA] != Mundo.Bloco.AGUA:
				continue
			if not parada:
				_celula(malha, mundo, Vector3i(x, y, z))
			elif not mundo.solido(Vector3i(x, y + 1, z)):
				malha.face(Vector3(x, y, z), Vector3(1, CHEIA, 1), MalhaChunk.FACES[0], PARADA)
	for i: int in mundo.corrente:
		var p := Mundo.lugar(i)
		if p.y != y and p.x / CHUNK == c.x and p.z / CHUNK == c.z:
			var escura := funda != null and tetos[i % AREA] - (p.y + 1) >= Mundo.ESCURO
			_celula(funda if escura else malha, mundo, p)
	return malha.fechar()

# Quase toda a ilha: só fonte cercada de terra ou de mais fonte. Aí é um espelho, sem conta nenhuma.
static func _tudo_parado(mundo: Mundo, c: Vector3i) -> bool:
	var x0 := maxi(c.x * CHUNK - 1, 0)
	var x1 := mini((c.x + 1) * CHUNK + 1, LADO)
	for z in range(maxi(c.z * CHUNK - 1, 0), mini((c.z + 1) * CHUNK + 1, LADO)):
		var i := z * LADO + Mundo.NIVEL_AGUA * AREA
		if mundo.blocos.slice(i + x0, i + x1).count(Mundo.Bloco.AR) > 0:
			return false
	for i: int in mundo.corrente:
		var p := Mundo.lugar(i)
		if p.y == Mundo.NIVEL_AGUA and p.x >= x0 and p.x < x1 and p.z >= c.z * CHUNK - 1 and p.z <= (c.z + 1) * CHUNK:
			return false
	return true

static func _celula(malha: Malha, mundo: Mundo, p: Vector3i) -> void:
	var forca := mundo.agua(p)
	var cor := PARADA
	if forca != Mundo.FONTE:
		var rumo := _rumo(mundo, p, forca)
		cor = Color(rumo.x * 0.5 + 0.5, rumo.y * 0.5 + 0.5, 0.0, 0.5 if p.y == Mundo.NIVEL_AGUA else 0.0)
	var altos := {}
	for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		altos[k] = canto(mundo, p.x + k.x, p.y, p.z + k.y)
	if mundo.agua(p + Vector3i.UP) == 0 and not (forca == Mundo.FONTE and mundo.solido(p + Vector3i.UP)):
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

# Mesma altura, mesma onda: duas células que dividem o canto mexem juntas. No pé e na coluna cheia, nada mexe.
static func _com_onda(cor: Color, altura: float) -> Color:
	return Color(cor.r, cor.g, altura / CHEIA if altura < 0.99 else 0.0, cor.a)

# Do mais cheio pro mais vazio; onde ela cai, puxa pra lá.
static func _rumo(mundo: Mundo, p: Vector3i, forca: int) -> Vector2:
	var soma := Vector2.ZERO
	for l: Array in PAREDES:
		var d: Vector3i = l[0]
		var dela := mundo.agua(p + d)
		if dela > 0:
			soma += Vector2(d.x, d.z) * (mini(forca, Mundo.CAINDO) - mini(dela, Mundo.CAINDO))
		elif mundo.bloco(p + d) == Mundo.Bloco.AR and mundo.agua(p + d + Vector3i.DOWN) > 0:
			soma += Vector2(d.x, d.z) * Mundo.CAINDO
	return soma.normalized()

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
