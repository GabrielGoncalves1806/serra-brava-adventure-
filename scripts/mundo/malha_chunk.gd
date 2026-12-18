extends Node
class_name MalhaChunk

const CHUNK := 16
const ALTURA := 64
const ALTURA_AGUA := 0.8

const FACES := [
	{"offset": Vector3i(0, 1, 0), "normal": Vector3(0, 1, 0), "verts": [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)]},
	{"offset": Vector3i(0, -1, 0), "normal": Vector3(0, -1, 0), "verts": [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0)]},
	{"offset": Vector3i(1, 0, 0), "normal": Vector3(1, 0, 0), "verts": [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0)]},
	{"offset": Vector3i(-1, 0, 0), "normal": Vector3(-1, 0, 0), "verts": [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1)]},
	{"offset": Vector3i(0, 0, 1), "normal": Vector3(0, 0, 1), "verts": [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)]},
	{"offset": Vector3i(0, 0, -1), "normal": Vector3(0, 0, -1), "verts": [Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0)]},
]

# Quanto o índice do bloco anda pra chegar no vizinho de cada face, na ordem de FACES.
const VIZINHO := [16384, -16384, 1, -1, 128, -128]

static func _cor_bloco(id: int, normal: Vector3) -> Color:
	match id:
		Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA:
			return Color("#6f9e4c") if normal.y > 0 else Color(0.5, 0.35, 0.2)
		Mundo.Bloco.PEDRA:
			return Color(0.6, 0.6, 0.6)
		Mundo.Bloco.AGUA:
			return Color(0.2, 0.4, 0.8)
		Mundo.Bloco.COBRE:
			return Color("#e8803a")
		Mundo.Bloco.ESTANHO:
			return Color("#b8c6c8")
		Mundo.Bloco.FERRO:
			return Color("#f0d2c0")
	return Color(0.7, 0.7, 0.3)

static func construir(mundo: Mundo, c: Vector3i) -> ArrayMesh:
	var blocos := mundo.blocos
	var malha := Malha.new()
	for y in ALTURA:
		for z in range(c.z * CHUNK, (c.z + 1) * CHUNK):
			for x in range(c.x * CHUNK, (c.x + 1) * CHUNK):
				var i := x + z * 128 + y * 16384
				var id := blocos[i]
				if id == Mundo.Bloco.AR or id == Mundo.Bloco.AGUA:
					continue
				var p := Vector3i(x, y, z)
				# longe da borda do mapa dá pra ler o vizinho direto, bem mais rápido
				var miolo := x > 0 and x < 127 and z > 0 and z < 127 and y > 0 and y < ALTURA - 1
				for k in 6:
					if miolo:
						var v := blocos[i + VIZINHO[k]]
						if v != Mundo.Bloco.AR and v != Mundo.Bloco.AGUA:
							continue
					elif mundo.solido(p + FACES[k]["offset"]):
						continue
					var f: Dictionary = FACES[k]
					# tom levemente diferente por bloco, senão o chão vira uma mancha só
					var cor := _cor_bloco(id, f["normal"]).darkened(((x * 7 + z * 13 + y * 5) % 5) * 0.02)
					malha.face(Vector3(p), Vector3.ONE, f, cor)
	return malha.fechar()

# Só o espelho d'água: um pouco abaixo do topo do bloco, visível onde tem ar em cima.
static func construir_agua(mundo: Mundo, c: Vector3i) -> ArrayMesh:
	var malha := Malha.new()
	var y := Mundo.NIVEL_AGUA
	for z in range(c.z * CHUNK, (c.z + 1) * CHUNK):
		for x in range(c.x * CHUNK, (c.x + 1) * CHUNK):
			if mundo.bloco(Vector3i(x, y, z)) == Mundo.Bloco.AGUA and not mundo.solido(Vector3i(x, y + 1, z)):
				malha.face(Vector3(x, y, z), Vector3(1, ALTURA_AGUA, 1), FACES[0], _cor_bloco(Mundo.Bloco.AGUA, Vector3.UP))
	return malha.fechar()
