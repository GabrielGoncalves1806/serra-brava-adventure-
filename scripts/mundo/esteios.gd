extends RefCounted
class_name Esteios
# Pilar solto de madeira ou de pedra, e viga: mais finos que o bloco. O pilar ganha pé e capitel nas pontas.
# A viga corre no alto da célula, rente ao que estiver em cima; encontra a que cruza, desce até o pilar ou a mureta de baixo e se escora no do lado.

const LADOS := Telhas.LADOS
const LARGO := 0.34
const MADEIRA := "#8f6540"  # o corpo do pilar; o pé, o capitel e a viga são escuros como a borda da casa
const ESCURA := Vigamento.VIGA

static func _cor(c: String) -> Color:
	return Color(Color(c), Vigamento.PELE / 255.0)

static func _pilar(id: int) -> bool:
	return id in [Formas.PILAR, Formas.COLUNA]

static func _viga(id: int) -> bool:
	return id in [Formas.VIGA, Formas.VIGA + 1]

static func caixas(v: PackedByteArray) -> Array[AABB]:
	if _pilar(v[13]):
		return [AABB(Vector3(0.28, 0, 0.28), Vector3(0.44, 1, 0.44))]
	var lista: Array[AABB] = []
	for s: int in bracos(v):
		var d := Vector3(LADOS[s])
		lista.append(AABB(Vector3(0.32, 0.5, 0.32), Vector3(0.36, 0.5, 0.36)).expand(Vector3(0.32, 0.5, 0.32) + d * 0.32).expand(Vector3(0.68, 1, 0.68) + d * 0.32))
	if _desce(v) != Mundo.Bloco.AR:
		lista.append(AABB(Vector3(0.32, 0, 0.32), Vector3(0.36, 0.5, 0.36)))
	return lista

# A viga vai de ponta a ponta no rumo dela, e também pra quem cruza.
static func bracos(v: PackedByteArray) -> Array:
	var lista := [0, 1] if v[13] == Formas.VIGA else [2, 3]
	for s in 4:
		if not lista.has(s) and _viga(Telhas._la(v, LADOS[s])):
			lista.append(s)
	return lista

# Em que ela se apoia embaixo: um pilar, ou bloco inteiro. AR = nada.
static func _desce(v: PackedByteArray) -> int:
	var id := Telhas._la(v, Vector3i.DOWN)
	return id if _pilar(id) or MalhaChunk._tapa(id) else int(Mundo.Bloco.AR)

static func molde(v: PackedByteArray) -> Molde:
	var em_cima := Telhas._la(v, Vector3i.UP)
	var embaixo := Telhas._la(v, Vector3i.DOWN)
	if _pilar(v[13]):
		var chave := ["pilar", v[13], em_cima != v[13] and not _viga(em_cima), embaixo != v[13]]
		return Molde.pronto(chave, func() -> Molde: return _coluna(chave[2], chave[3]) if v[13] == Formas.COLUNA else _poste(chave[2], chave[3]))
	var lados := bracos(v)
	var escoras := lados.filter(func(s: int) -> bool: return _pilar(Telhas._la(v, LADOS[s])))
	var pe := _desce(v)
	pe = pe if pe == Formas.COLUNA or pe == Mundo.Bloco.AR else Formas.PILAR
	var soltas := lados.filter(func(s: int) -> bool: return not _viga(Telhas._la(v, LADOS[s])) and not MalhaChunk._tapa(Telhas._la(v, LADOS[s])))  # a ponta que se vê
	return Molde.pronto(["viga", lados, escoras, pe, soltas], func() -> Molde: return _trave(lados, escoras, pe, soltas))

static func _poste(topo: bool, pe: bool) -> Molde:
	var m := Molde.new()
	m.caixa(Vector3(0.5, 0.5, 0.5), Vector3(LARGO, 1, LARGO), _cor(MADEIRA))
	if topo:
		m.caixa(Vector3(0.5, 0.94, 0.5), Vector3(LARGO + 0.18, 0.12, LARGO + 0.18), _cor(ESCURA[0]))
		m.caixa(Vector3(0.5, 0.84, 0.5), Vector3(LARGO + 0.08, 0.08, LARGO + 0.08), _cor(ESCURA[2]))
	if pe:
		m.caixa(Vector3(0.5, 0.07, 0.5), Vector3(LARGO + 0.18, 0.14, LARGO + 0.18), _cor(ESCURA[0]))
	return m

# De oito lados, com a base e o capitel quadrados.
static func _coluna(topo: bool, pe: bool) -> Molde:
	var m := Molde.new()
	for n in 8:
		var a := Vector2.from_angle(TAU * (n + 0.5) / 8.0) * 0.25
		var b := Vector2.from_angle(TAU * (n + 1.5) / 8.0) * 0.25
		m.quadro(Vector3(0.5 + b.x, 1, 0.5 + b.y), Vector3(0.5 + a.x, 1, 0.5 + a.y), Vector3(0.5 + a.x, 0, 0.5 + a.y), Vector3(0.5 + b.x, 0, 0.5 + b.y), _cor(Vigamento.DE_PEDRA[n % 3]))
	if topo:
		m.caixa(Vector3(0.5, 0.92, 0.5), Vector3(0.68, 0.16, 0.68), _cor(Vigamento.DE_PEDRA[2]))
		m.caixa(Vector3(0.5, 0.8, 0.5), Vector3(0.56, 0.08, 0.56), _cor(Vigamento.DE_PEDRA[1]))
	if pe:
		m.caixa(Vector3(0.5, 0.09, 0.5), Vector3(0.68, 0.18, 0.68), _cor(Vigamento.DE_PEDRA[2]))
	return m

static func _trave(lados: Array, escoras: Array, pe: int, soltas: Array) -> Molde:
	var m := Molde.new()
	if pe != Mundo.Bloco.AR:
		m.somar(_coluna(true, false) if pe == Formas.COLUNA else _poste(true, false), Transform3D(Basis.from_scale(Vector3(1, 0.68, 1)), Vector3.ZERO))
	var cor := _cor(ESCURA[0])
	for par: int in [0, 2]:
		var de := 0.0 if lados.has(par + 1) else 0.5
		var ate := 1.0 if lados.has(par) else 0.5
		if ate > de:
			var d := Vector3(LADOS[par])
			var fino := Vector3(0.5, 0.83 - par * 0.004, 0.5)  # a que cruza fica um fio mais baixa, pra não brigar
			m.caixa(fino + d * ((de + ate) / 2.0 - 0.5), d * (ate - de) + (Vector3.ONE - d - Vector3.UP) * 0.3 + Vector3.UP * 0.3, cor)
	for s: int in soltas:  # o corte claro da madeira, com o anel
		var d := Vector3(LADOS[s])
		var meio := Vector3(0.5, 0.83 - (s / 2) * 0.008, 0.5) + d * 0.5
		for anel: Array in [[0.22, Toras.CERNE[0], 0.004], [0.13, Toras.ANEL, 0.008], [0.08, Toras.CERNE[0], 0.012]]:
			var de_lado: Vector3 = Vector3.UP.cross(d) * anel[0] / 2.0
			var sobe: Vector3 = Vector3.UP * anel[0] / 2.0
			var c: Vector3 = meio + d * anel[2]
			m.quadro(c - de_lado + sobe, c + de_lado + sobe, c + de_lado - sobe, c - de_lado - sobe, _cor(anel[1]))
	for s: int in escoras:  # mão-francesa, do pilar até a viga
		var d := Vector3(LADOS[s])
		m.viga(Vector3(0.5, 0.06, 0.5) + d * 0.7, Vector3(0.5, 0.72, 0.5) + d * 0.08, 0.14, 0.14, _cor(ESCURA[1]))
	return m
