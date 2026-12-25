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
const LADO := Mundo.TAM.x
const CAMADA := LADO * LADO
const VIZINHO := [CAMADA, -CAMADA, 1, -1, LADO, -LADO]

const LARGURA := CHUNK + 2
const TODOS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
const PONTAS := [0, CHUNK - 1]
enum { VAZIA, MISTA, CHEIA }

static var _chao: ShaderMaterial

static func material_chao() -> ShaderMaterial:
	if _chao == null:
		_chao = ShaderMaterial.new()
		_chao.shader = load("res://scripts/mundo/chao.gdshader")
	return _chao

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
		Mundo.Bloco.RUINA:
			return Color("#958f82")
		Mundo.Bloco.NEVE:
			return Color("#eaf2fa")
		Mundo.Bloco.LAMA:
			return Color("#5d5133")
	return Color(0.7, 0.7, 0.3)

# Com `tetos` (o topo mais baixo em volta de cada coluna), as faces em que a luz do dia não chega vão pra `funda`.
static func construir(mundo: Mundo, c: Vector3i, tetos := PackedByteArray(), funda: Malha = null) -> ArrayMesh:
	var blocos := mundo.blocos
	var malha := Malha.new()
	var x0 := c.x * CHUNK
	var z0 := c.z * CHUNK
	var faixas := _faixas(blocos, x0, z0)
	for y in ALTURA:
		for z in range(z0, z0 + CHUNK):
			var n := (y + 1) * LARGURA + z - z0 + 1
			if faixas[n] == VAZIA:
				continue
			var i0 := x0 + z * LADO + y * CAMADA
			var xs := TODOS
			# faixa enterrada só pode aparecer pelas pontas
			if faixas[n] + faixas[n - 1] + faixas[n + 1] + faixas[n - LARGURA] + faixas[n + LARGURA] == 5 * CHEIA:
				if x0 > 0 and x0 + CHUNK < LADO and _tapa(blocos[i0 - 1]) and _tapa(blocos[i0 + CHUNK]):
					continue
				xs = PONTAS
			for dx: int in xs:
				var i := i0 + dx
				var id := blocos[i]
				if not _tapa(id):
					continue
				var x := x0 + dx
				var p := Vector3i(x, y, z)
				# o shader do chão precisa saber qual é o bloco e se tem algo em cima
				var codigo := id if y < ALTURA - 1 and _tapa(blocos[i + VIZINHO[0]]) else id + 16
				# face que dá pra fora do mapa não tem vizinho pra ler
				var fora := [y == ALTURA - 1, y == 0, x == LADO - 1, x == 0, z == LADO - 1, z == 0]
				for k in 6:
					if fora[k]:
						if k == 1:  # embaixo do mapa é rocha
							continue
					else:
						var v := blocos[i + VIZINHO[k]]
						if v != Mundo.Bloco.AR and v != Mundo.Bloco.AGUA:
							continue
					var f: Dictionary = FACES[k]
					# tom levemente diferente por bloco, senão o chão vira uma mancha só
					var cor := _cor_bloco(id, f["normal"]).darkened(((x * 7 + z * 13 + y * 5) % 5) * 0.02)
					cor.a8 = codigo
					var qual := malha
					if funda != null and not fora[k] and tetos[(i + VIZINHO[k]) % CAMADA] - (y + 1) >= Mundo.ESCURO:
						qual = funda
					qual.face(Vector3(p), Vector3.ONE, f, cor)
	return malha.fechar(null, material_chao())

static func _tapa(id: int) -> bool:
	return id != Mundo.Bloco.AR and id != Mundo.Bloco.AGUA

# Resumo de cada linha de 16 blocos do chunk, com uma de sobra em volta (y e z).
# Fora do mapa é vazio, menos embaixo, que é rocha.
static func _faixas(blocos: PackedByteArray, x0: int, z0: int) -> PackedByteArray:
	var faixas := PackedByteArray()
	faixas.resize(LARGURA * (ALTURA + 2))  # tudo VAZIA
	for n in LARGURA:
		faixas[n] = CHEIA
	for y in ALTURA:
		for z in range(maxi(z0 - 1, 0), mini(z0 + CHUNK + 1, LADO)):
			var i := x0 + z * LADO + y * CAMADA
			var linha := blocos.slice(i, i + CHUNK)
			var furos := linha.count(Mundo.Bloco.AR) + linha.count(Mundo.Bloco.AGUA)
			if furos < CHUNK:
				faixas[(y + 1) * LARGURA + z - z0 + 1] = CHEIA if furos == 0 else MISTA
	return faixas

# Só o espelho d'água: um pouco abaixo do topo do bloco, visível onde tem ar em cima.
static func construir_agua(mundo: Mundo, c: Vector3i) -> ArrayMesh:
	var malha := Malha.new()
	var y := Mundo.NIVEL_AGUA
	for z in range(c.z * CHUNK, (c.z + 1) * CHUNK):
		for x in range(c.x * CHUNK, (c.x + 1) * CHUNK):
			if mundo.bloco(Vector3i(x, y, z)) == Mundo.Bloco.AGUA and not mundo.solido(Vector3i(x, y + 1, z)):
				malha.face(Vector3(x, y, z), Vector3(1, ALTURA_AGUA, 1), FACES[0], _cor_bloco(Mundo.Bloco.AGUA, Vector3.UP))
	return malha.fechar()
