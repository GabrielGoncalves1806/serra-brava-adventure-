extends RefCounted
class_name Cortes
# Meio bloco e escada, cortados na mesa de pedreiro. Cada material tem 16 números seguidos a partir de Formas.CORTE:
# 0 e 1 = meio de baixo e de cima; 2 a 5 = escada que sobe pro lado de Telhas.LADOS; 6 a 9 = a mesma, de cabeça pra baixo.

const DE_QUE := [Mundo.Bloco.TABUA, Mundo.Bloco.PEDRA, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO]
const ESCADA := 2
const VIRADA := 6
const LADOS := Telhas.LADOS
const SEIS := [Vector3i.UP, Vector3i.DOWN, Vector3i.RIGHT, Vector3i.LEFT, Vector3i.BACK, Vector3i.FORWARD]
const QUINA := {Mundo.Bloco.TABUA: "#6b4a2e", Mundo.Bloco.PEDRA: "#aeb2b7", Mundo.Bloco.TIJOLO: "#a9aeb4", Mundo.Bloco.BARRO: "#cfc4ae"}  # a borda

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

# Que face não se vê: a do lado de um bloco inteiro, ou de um corte igual. Do lado do igual a borda também não corre.
static func molde(v: PackedByteArray) -> Molde:
	var id := v[13]
	var some := []
	var iguais := []
	for d: Vector3i in SEIS:
		var la := Telhas._la(v, d)
		iguais.append(la == id and d.y == 0 and (jeito(id) < ESCADA or absi(d.x) != absi(LADOS[(jeito(id) - ESCADA) % 4].x)))
		some.append(MalhaChunk._tapa(la) or iguais[-1])
	return Molde.pronto(["corte", id, some, iguais], func() -> Molde: return _fazer(id, some, iguais))

static func _fazer(id: int, some: Array, iguais: Array) -> Molde:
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
			var cor := MalhaChunk._cor_bloco(de, n if de == Mundo.Bloco.TABUA else Vector3.UP)
			cor.a8 = Formas.pele(de, n.y == 0.0)
			for r: AABB in _sem_o_encosto(q, todas, k):
				var p: Array = f["verts"].map(func(c: Vector3) -> Vector3: return r.position + c * r.size)
				m.quadro(p[0], p[1], p[2], p[3], cor)
				if k != 1:  # por baixo ninguém vê
					_borda(m, r, k, todas, some, iguais, Color(Color(QUINA[de]), Vigamento.PELE / 255.0))
	return m

# A mesma borda fina do bloco inteiro, em volta da face k da caixa r: onde o corte acaba ou dobra, e não onde a face segue.
static func _borda(m: Molde, r: AABB, k: int, todas: Array[AABB], some: Array, iguais: Array, cor: Color) -> void:
	var n: Vector3 = MalhaChunk.FACES[k]["normal"]
	var eixo := n.abs().max_axis_index()
	var chapa := r
	chapa.position[eixo] = r.end[eixo] if n[eixo] > 0 else r.position[eixo]
	chapa.size[eixo] = 0.0
	var cheio := func(p: Vector3) -> bool: return todas.any(func(c: AABB) -> bool: return c.has_point(p))
	for lado in 6:
		var d := Vector3(SEIS[lado])
		var e := d.abs().max_axis_index()
		if e == eixo:
			continue
		var beira := chapa.get_center() + d * (chapa.size[e] / 2.0 + 0.02)
		var fora: bool = beira[e] < 0.0 or beira[e] > 1.0
		if fora and iguais[lado] or not fora and cheio.call(beira - n * 0.02) and not cheio.call(beira + n * 0.02):
			continue
		var tira := chapa
		tira.size[e] = Vigamento.FINA
		if d[e] > 0:
			tira.position[e] = chapa.end[e] - Vigamento.FINA
		if not cheio.call(beira + n * 0.02) and not (fora and some[lado]):  # dá a volta na quina
			tira = tira.expand(tira.get_center() + d * (tira.size[e] / 2.0 + Vigamento.SAI))
		tira.position += n * Vigamento.SAI
		var p: Array = MalhaChunk.FACES[k]["verts"].map(func(c: Vector3) -> Vector3: return tira.position + c * tira.size)
		m.quadro(p[0], p[1], p[2], p[3], cor)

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
