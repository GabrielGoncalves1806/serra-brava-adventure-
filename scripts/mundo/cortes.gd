extends RefCounted
class_name Cortes
# Meio bloco e escada, cortados na mesa de pedreiro. Cada material tem 16 números seguidos a partir de Formas.CORTE:
# 0 e 1 = meio de baixo e de cima; 2 a 5 = escada que sobe pro lado de Telhas.LADOS; 6 a 9 = a mesma, de cabeça pra baixo.

const DE_QUE := [Mundo.Bloco.TABUA, Mundo.Bloco.PEDRA, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO]
const ESCADA := 2
const VIRADA := 6
const LADOS := Telhas.LADOS
const SEIS := [Vector3i.UP, Vector3i.DOWN, Vector3i.RIGHT, Vector3i.LEFT, Vector3i.BACK, Vector3i.FORWARD]
const QUINA := {Mundo.Bloco.TABUA: "#5b3c25", Mundo.Bloco.PEDRA: "#a4a8ad", Mundo.Bloco.TIJOLO: "#a9aeb4", Mundo.Bloco.BARRO: "#cfc4ae"}  # o friso na beira do degrau

static var _caixas: Dictionary = {}

static func numero(material: int, jeito: int) -> int:
	return Formas.CORTE + DE_QUE.find(material) * 16 + jeito

static func jeito(id: int) -> int:
	return (id - Formas.CORTE) % 16

static func material(id: int) -> int:
	return DE_QUE[mini((id - Formas.CORTE) / 16, DE_QUE.size() - 1)]

static func caixas(v: PackedByteArray) -> Array[AABB]:
	return de_um(v[13])

static func de_um(id: int) -> Array[AABB]:
	var j := jeito(id)
	if not _caixas.has(j):
		var alta := j == 1 or j >= VIRADA
		var lista: Array[AABB] = [AABB(Vector3(0, 0.5 if alta else 0.0, 0), Vector3(1, 0.5, 1))]
		if j >= ESCADA:
			var d := Vector3(LADOS[(j - ESCADA) % 4])
			var meia := Vector3.ONE * 0.5 - d.abs() * 0.25
			lista.append(AABB(Vector3.ONE * 0.5 + d * 0.25 - Vector3(meia.x, 0, meia.z) - Vector3(0, 0.5 if alta else 0.0, 0), Vector3(meia.x * 2.0, 0.5, meia.z * 2.0)))
		_caixas[j] = lista
	return _caixas[j]

# Que face não se vê: a do lado de um bloco inteiro, ou de um corte igual.
static func molde(v: PackedByteArray) -> Molde:
	var id := v[13]
	var some := []
	for d: Vector3i in SEIS:
		var la := Telhas._la(v, d)
		some.append(MalhaChunk._tapa(la) or la == id and d.y == 0 and (jeito(id) < ESCADA or absi(d.x) != absi(LADOS[(jeito(id) - ESCADA) % 4].x)))
	return Molde.pronto(["corte", id, some], func() -> Molde: return _fazer(id, some))

static func _fazer(id: int, some: Array) -> Molde:
	var m := Molde.new()
	var todas := de_um(id)
	var de := material(id)
	for q in todas:
		for k in 6:
			var f: Dictionary = MalhaChunk.FACES[k]
			var n: Vector3 = f["normal"]
			var eixo := n.abs().max_axis_index()
			var onde: float = q.end[eixo] if n[eixo] > 0 else q.position[eixo]
			var lado := SEIS.find(Vector3i(n))
			if some[lado] and is_equal_approx(onde, 1.0 if n[eixo] > 0 else 0.0):
				continue
			var cor := MalhaChunk._cor_bloco(de, Vector3.UP)
			cor.a8 = Formas.pele(de, false)
			for r: AABB in _sem_o_encosto(q, todas, k):
				var p: Array = f["verts"].map(func(c: Vector3) -> Vector3: return r.position + c * r.size)
				m.quadro(p[0], p[1], p[2], p[3], cor)
	_frisos(m, id, de)
	return m

# A face de q sem a metade em que a outra caixa encosta.
static func _sem_o_encosto(q: AABB, todas: Array[AABB], k: int) -> Array:
	var n: Vector3 = MalhaChunk.FACES[k]["normal"]
	if todas.size() < 2 or n.y == 0.0:
		return [q]
	var outra: AABB = todas[1] if q == todas[0] else todas[0]
	var encosta := outra.position.y > q.position.y if n.y > 0 else outra.position.y < q.position.y
	if not encosta:
		return [q]
	if q == todas[1]:
		return []  # a metade de cima assenta inteira na de baixo
	var livre := q
	for e: int in [0, 2]:
		if outra.size[e] < 0.9:
			livre.size[e] = 0.5
			livre.position[e] = 0.0 if outra.position[e] > 0.25 else 0.5
	return [livre]

# Uma ripa na beira de cada degrau, pra ele se ler de longe.
static func _frisos(m: Molde, id: int, de: int) -> void:
	var j := jeito(id)
	if j < ESCADA:
		return
	var cor := Color(Color(QUINA[de]), Vigamento.PELE / 255.0)
	var d := Vector3(LADOS[(j - ESCADA) % 4])
	var largo := Vector3.ONE - d.abs() + Vector3(0, 0, 0)
	for n in 2:
		var alto := 0.46 + n * 0.5 if j < VIRADA else 0.04 + n * 0.5
		var pe := Vector3(0.5, alto, 0.5) - d * (0.5 if (n == 0) == (j < VIRADA) else 0.0)
		m.caixa(pe - d * 0.005, Vector3(largo.x if d.x == 0 else 0.05, 0.08, largo.z if d.z == 0 else 0.05), cor)

# Pra que lado se olha, com o número de LADOS.
static func lado(olha: Vector3) -> int:
	return (0 if olha.x > 0 else 1) if absf(olha.x) > absf(olha.z) else (2 if olha.z > 0 else 3)

# Como o corte entra na célula: pela face em que se clica, pela altura da mira nela e pra onde se olha.
static func escolher(base: int, face: Vector3i, alto: float, olha: Vector3) -> int:
	var em_cima := face == Vector3i.DOWN or face.y == 0 and alto >= 0.5
	if jeito(base) < ESCADA:
		return base + (1 if em_cima else 0)
	return base + lado(olha) + (VIRADA - ESCADA if em_cima else 0)

# Dois meios do mesmo material viram o bloco inteiro. AR = não viram.
static func juntar(ja: int, novo: int) -> int:
	if ja < Formas.CORTE or novo < Formas.CORTE or material(ja) != material(novo) or jeito(ja) >= ESCADA or jeito(novo) >= ESCADA:
		return Mundo.Bloco.AR
	return material(ja)

# Clicou na face que dá pra metade vazia deste meio bloco?
static func completa(id: int, face: Vector3i) -> bool:
	return face == (Vector3i.UP if jeito(id) == 0 else Vector3i.DOWN)
