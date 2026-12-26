extends Node3D
class_name Casario
# Desenha as peças da casa. As de um mesmo pedaço e andar viram uma malha só; cada uma tem a forma que as vizinhas pedem.

const LADO := 32  # m de cada pedaço
const LONGE := 9  # até onde uma peça muda o desenho das outras
const P := Peca.PASSO

var teto := INF  # na visão de cima, com o boneco debaixo de um telhado: daqui pra cima não se desenha nem se mira
var _obras: Construcao
var _sujos: Dictionary = {}  # Vector3i -> true
var _nos: Dictionary = {}    # Vector3i -> MeshInstance3D

func _init(obras: Construcao) -> void:
	_obras = obras
	obras.entrou.connect(_mexeu)
	obras.saiu.connect(func(e: Estrutura, _quebrada: bool) -> void: _mexeu(e))

static func _pedaco(e: Peca) -> Vector3i:
	var chao := e.celula.y - (1 if Peca.forma(StringName(e.tipo)) == "parede" else 0)
	return Vector3i(floori(e.celula.x / float(LADO)), chao, floori(e.celula.z / float(LADO)))

func _mexeu(e: Estrutura) -> void:
	if not e is Peca:
		return
	_sujos[_pedaco(e as Peca)] = true
	for outra in _obras.pecas:
		if outra.celula.distance_squared_to(e.celula) < LONGE * LONGE or e.tipo == "telhado" and outra.tipo == "telhado" and outra.celula.y == e.celula.y:
			_sujos[_pedaco(outra)] = true

func terminar() -> void:
	for onde: Vector3i in _sujos:
		_refazer(onde)
	_sujos.clear()

func _process(_dt: float) -> void:
	if not _sujos.is_empty():
		terminar()
	var j := Jogo.jogador
	var antes := teto
	var debaixo := j != null and j.camera_rig.modo == CameraRig.Modo.CIMA and _obras.mundo().coberto(j.corpo.position + Vector3.UP)
	teto = floorf(j.corpo.position.y) + 2.0 if debaixo else INF
	if teto != antes:
		for onde: Vector3i in _nos:
			_nos[onde].visible = onde.y < teto

func _refazer(onde: Vector3i) -> void:
	var m := Molde.new()
	var origem := Vector3.ZERO
	for e in _obras.pecas:
		if _pedaco(e) != onde:
			continue
		if m.pontos.is_empty():
			origem = Vector3(e.celula)
		var id := StringName(e.tipo)
		var pose := pose_de(id, e.celula, e.giro)
		m.somar(molde_de(id, e.celula, e.giro, e.aguas), Transform3D(pose.basis, pose.origin - origem))
		if Peca.forma(id) == "parede":
			for pe in _pilares(e.quina(), e.giro):
				if _dono(pe) == e:
					m.somar(Carpintaria.pilar(), Transform3D(Basis(), Vector3(pe) + Vector3(0.5, 0, 0.5) - origem))
		if id == &"parede_porta":
			_por_folha(e, pose)
	if m.pontos.is_empty():
		if _nos.has(onde):
			_nos[onde].queue_free()
			_nos.erase(onde)
		return
	if not _nos.has(onde):
		_nos[onde] = MeshInstance3D.new()
		add_child(_nos[onde])
	var no: MeshInstance3D = _nos[onde]
	no.mesh = m.malha()
	no.position = origem
	no.visible = onde.y < teto
	no.layers = _obras.mundo().camada(origem + Vector3.UP)

func _por_folha(e: Peca, pose: Transform3D) -> void:
	if e.folha == null:
		e.folha = MeshInstance3D.new()
		e.folha.mesh = Carpintaria.malha_da_folha()
		var batente := Node3D.new()  # leva o giro da parede; a folha fica só com o ângulo dela
		e.add_child(batente)
		batente.add_child(e.folha)
		e.folha.rotation.y = Peca.ABERTA if e.aberta else 0.0
		e.folha.layers = _obras.mundo().camada(e.position + Vector3.UP)
	(e.folha.get_parent() as Node3D).transform = Transform3D(pose.basis, pose * Vector3(1.5, 0, 0) - e.position)

# As duas células de pilar de uma parede.
static func _pilares(q: Vector3i, giro: int) -> Array[Vector3i]:
	return [q, q + (Vector3i(0, 0, P) if giro % 2 == 1 else Vector3i(P, 0, 0))]

# Quem desenha o pilar: a primeira das quatro paredes que podem encostar nele.
func _dono(pe: Vector3i) -> Peca:
	for de: Array in [[Vector3i(1, 0, 0), 0], [Vector3i(1 - P, 0, 0), 0], [Vector3i(0, 0, 1), 1], [Vector3i(0, 0, 1 - P), 1]]:
		if Encaixe._parede_em(_obras, pe + de[0], de[1]):
			return _obras.no_canto(pe + de[0]) as Peca
	return null

# De onde a peça se desenha: o pilar da quina; a parede vira o lado de fora pra fora.
func pose_de(id: StringName, p: Vector3i, dir: int) -> Transform3D:
	var q := Vector3(Peca.quina_de(id, p, dir)) + Vector3(0.5, 0, 0.5)
	if Peca.forma(id) != "parede":
		return Transform3D(Basis(), q)
	var de_ca := _tem_modulo(p, dir, false)  # o lado -z, ou -x
	if dir % 2 == 0:
		return Transform3D(Basis(Vector3.UP, PI), q + Vector3(P, 0, 0)) if de_ca else Transform3D(Basis(), q)
	return Transform3D(Basis(Vector3.UP, -PI / 2), q) if de_ca else Transform3D(Basis(Vector3.UP, PI / 2), q + Vector3(0, 0, P))

# Tem chão de casa daquele lado da parede?
func _tem_modulo(p: Vector3i, dir: int, frente: bool) -> bool:
	var m := p + Vector3i.DOWN
	m[0 if dir % 2 == 1 else 2] += 1 if frente else 1 - P
	return obra_em(m, "modulo") != null

func obra_em(p: Vector3i, qual: String) -> Peca:
	var e := _obras.no_canto(p)
	return e as Peca if Encaixe._e(e, qual, p) else null

func molde_de(id: StringName, p: Vector3i, dir: int, aguas: Array) -> Molde:
	if id == &"telhado":
		return Carpintaria.guardado("telhado %s" % [aguas], func() -> Molde: return Telhado.desenho(aguas, Vector2i.ZERO))
	if Peca.forma(id) == "parede":
		return Carpintaria.parede(String(id), _tem_modulo(p, dir, true) != _tem_modulo(p, dir, false))
	var abertos := Construcao.LADOS.filter(func(d: Vector3i) -> bool: return obra_em(p + d * P, "modulo") == null)
	if id == &"fundacao":
		var fundos := {}
		for d: Vector3i in abertos:
			fundos[d] = range(5).map(func(k: int) -> int: return _fundo(p + Vector3i(1, 0, 1) + d * 2 + Vector3i(d.z, 0, -d.x) * (k - 2)))
		return Carpintaria.guardado("fundacao %s %s" % [abertos, fundos], func() -> Molde: return Carpintaria.fundacao(abertos, fundos))
	var com_parede := Construcao.LADOS.filter(func(d: Vector3i) -> bool:
		return Encaixe._parede_em(_obras, p + Vector3i(-1 if d.x < 0 else (3 if d.x > 0 else 0), -3, -1 if d.z < 0 else (3 if d.z > 0 else 0)), absi(d.x)))
	var escada := dir if id == &"piso_escada" else -1
	return Carpintaria.guardado("piso %s %s %d" % [abertos, com_parede, escada], func() -> Molde: return Carpintaria.piso(abertos, com_parede, escada))

func _fundo(c: Vector3i) -> int:
	var n := 0
	while n < Peca.FUNDO and not _obras.mundo().solido(c + Vector3i(0, -n - 1, 0)):
		n += 1
	return n
