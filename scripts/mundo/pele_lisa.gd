class_name PeleLisa
# RASCUNHO, só pra foto: a pele lisa do chão natural. A grade de blocos não muda; cada canto de face vai pra média das faces que passam por ele (surface nets), e a face de sempre se estica entre os cantos.
# O que foi posto por gente, a forma que não enche a célula e onde tem móvel prendem os cantos que tocam: ali o chão fica reto, e o encontro não abre fresta.

const VOLTAS := 1          # quantas vezes a pele se alisa depois disso
const M := VOLTAS + 1      # colunas de sobra em volta do pedaço
const L := Mundo.CHUNK + 2 * M
const A := L * L
enum { VAZIO, MOLE, DURO, PRESO }  # PRESO = vazio, mas prende
const NATURAL := [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA, Mundo.Bloco.PEDRA, Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.NEVE, Mundo.Bloco.LAMA,
	Mundo.Bloco.CARVAO, Mundo.Bloco.BARRO, Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA, Mundo.Bloco.AREIA, Mundo.Bloco.TERRA_VERMELHA]
const SOLTO := Vector3(INF, INF, INF)

static var ligada := false
static var visao: VisaoMundo         # de onde sai a altura do chão pra quem se assenta nele
static var _triangulos: Dictionary = {}  # malha -> TriangleMesh

var _o_que := PackedByteArray()
var _cantos: Array[Dictionary] = []

static func de(mundo: Mundo, c: Vector3i) -> PeleLisa:
	if not ligada:
		return null
	var eu := PeleLisa.new()
	var x0 := c.x * Mundo.CHUNK - M
	var z0 := c.z * Mundo.CHUNK - M
	eu._o_que = mundo.quadrado(x0, z0, L)
	var vira := PackedByteArray()
	for id in 256:
		vira.append(VAZIO if id in [Mundo.Bloco.AR, Mundo.Bloco.AGUA] else MOLE if id in NATURAL else PRESO if id >= Formas.DE else DURO)
	for i in eu._o_que.size():
		eu._o_que[i] = vira[eu._o_que[i]]
	for i: int in mundo.diferencas:
		var p := Mundo.lugar(i) - Vector3i(x0, 0, z0)
		if p.x >= 0 and p.x < L and p.z >= 0 and p.z < L and mundo.diferencas[i] in NATURAL:
			eu._o_que[p.x + p.z * L + p.y * A] = DURO
	for q: Vector3i in mundo.ocupados:
		var p := q - Vector3i(x0, 0, z0)
		if p.x >= 0 and p.x < L and p.z >= 0 and p.z < L and p.y < Mundo.TAM.y and mundo.ocupados[q] is Estrutura and eu._o_que[p.x + p.z * L + p.y * A] == VAZIO:
			eu._o_que[p.x + p.z * L + p.y * A] = PRESO
	for k in VOLTAS + 1:
		eu._cantos.append({})
	return eu

func _celula(x: int, y: int, z: int) -> int:
	return MOLE if y < 0 else VAZIO if y >= Mundo.TAM.y else _o_que[x + z * L + y * A]

func mole(dx: int, y: int, dz: int) -> bool:
	return _celula(dx + M, y, dz + M) == MOLE

# Onde ficou o canto (x, y, z) da janela, a partir do lugar dele na grade. SOLTO = não passa pele por ele.
func _canto(x: int, y: int, z: int, volta: int) -> Vector3:
	var chave := x + z * 64 + y * 4096
	var feitos := _cantos[volta]
	if not feitos.has(chave):
		feitos[chave] = _media(x, y, z) if volta == 0 else _alisado(x, y, z, volta)
	return feitos[chave]

func _media(x: int, y: int, z: int) -> Vector3:
	var cheio := 0
	var preso := false
	for k in 8:
		var q := _celula(x - 1 + (k & 1), y - 1 + (k >> 1 & 1), z - 1 + (k >> 2))
		preso = preso or q >= DURO
		if q == MOLE or q == DURO:
			cheio |= 1 << k
	if cheio == 0 or cheio == 255:
		return SOLTO
	if preso:
		return Vector3.ZERO
	var soma := Vector3.ZERO
	var n := 0
	for eixo in 3:
		for k in 8:
			var outro := k | 1 << eixo
			if k != outro and (cheio >> k & 1) != (cheio >> outro & 1):
				var meio := Vector3((k & 1) - 0.5, (k >> 1 & 1) - 0.5, (k >> 2) - 0.5)
				meio[eixo] = 0.0
				soma += meio
				n += 1
	return soma / n

func _preso(x: int, y: int, z: int) -> bool:
	for k in 8:
		if _celula(x - 1 + (k & 1), y - 1 + (k >> 1 & 1), z - 1 + (k >> 2)) >= DURO:
			return true
	return false

func _alisado(x: int, y: int, z: int, volta: int) -> Vector3:
	var eu := _canto(x, y, z, volta - 1)
	if eu == SOLTO or _preso(x, y, z):
		return eu
	var soma := Vector3.ZERO
	var n := 0
	for eixo in 3:
		for lado in 2:
			# as quatro células em volta da aresta: passa pele por ela se não são todas iguais
			var cheias := 0
			for k in 4:
				var q := [k & 1, k >> 1]
				q.insert(eixo, lado)
				cheias += int(_celula(x - 1 + q[0], y - 1 + q[1], z - 1 + q[2]) in [MOLE, DURO])
			if cheias == 0 or cheias == 4:
				continue
			var d := Vector3i.ZERO
			d[eixo] = lado * 2 - 1
			var dele := _canto(x + d.x, y + d.y, z + d.z, volta - 1)
			if dele != SOLTO:
				soma += dele + Vector3(d)
				n += 1
	if n == 0:
		return eu
	return eu.lerp(soma / n, 0.5).clampf(-0.45, 0.45)

# Os quatro cantos da face k do bloco, no mundo. canto = o bloco no mundo; dx, y, dz = ele dentro do pedaço
func quadro(canto: Vector3, dx: int, y: int, dz: int, k: int) -> PackedVector3Array:
	var saida := PackedVector3Array()
	for v: Vector3 in MalhaChunk.FACES[k]["verts"]:
		saida.append(canto + v + _canto(dx + M + int(v.x), y + int(v.y), dz + M + int(v.z), VOLTAS))
	return saida

# Dois triângulos planos, dobrando pelo lado mais curto. A cor de cada canto sai de cor_de.
static func face(malha: Malha, q: PackedVector3Array, cores: PackedColorArray, normal: Vector3) -> void:
	var ordem := [0, 1, 2, 0, 2, 3] if q[0].distance_squared_to(q[2]) <= q[1].distance_squared_to(q[3]) + 0.001 else [1, 2, 3, 1, 3, 0]
	for t in 2:
		var a: int = ordem[t * 3]
		var b: int = ordem[t * 3 + 1]
		var c: int = ordem[t * 3 + 2]
		var n := (q[c] - q[a]).cross(q[b] - q[a]).normalized()
		if n == Vector3.ZERO or (n.y > 0.5) != (normal.y > 0.5):  # a tinta do chão escolhe o desenho por aqui: os dois triângulos com o mesmo
			n = normal
		for i: int in [a, b, c]:
			malha._indices.push_back(malha._vertices.size())
			malha._vertices.push_back(q[i])
			malha._normais.push_back(n)
			malha._cores.push_back(cores[i])

static func normal_de(q: PackedVector3Array) -> Vector3:
	return (q[3] - q[1]).cross(q[2] - q[0]).normalized()

# A altura do chão desenhado perto de p, pra quem se assenta nele. acima, abaixo = até onde procurar
static func altura(p: Vector3, acima := 0.9, abaixo := 1.2) -> float:
	var bate: Variant = raio(p + Vector3.UP * acima, Vector3.DOWN, acima + abaixo)
	return p.y if bate == null else (bate as Vector3).y

static func raio(de_onde: Vector3, dir: Vector3, ate: float) -> Variant:
	if not ligada or visao == null:
		return null
	var c := Mundo.pedaco(floori(de_onde.x), floori(de_onde.z))
	var melhor: Variant = null
	for nos: Dictionary in [visao._chao, visao._fundo]:
		var no: MeshInstance3D = nos.get(Vector3i(c.x, 0, c.y))
		if no == null or no.mesh == null:
			continue
		if not _triangulos.has(no.mesh):
			_triangulos[no.mesh] = no.mesh.generate_triangle_mesh()
		var r: Dictionary = (_triangulos[no.mesh] as TriangleMesh).intersect_ray(de_onde, dir)
		if not r.is_empty() and de_onde.distance_to(r["position"]) <= ate and (melhor == null or de_onde.distance_to(r["position"]) < de_onde.distance_to(melhor)):
			melhor = r["position"]
	return melhor
