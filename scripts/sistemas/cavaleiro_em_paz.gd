extends Node3D
class_name CavaleiroEmPaz
# O cavaleiro vencido, só desenho: ajoelha, levanta, volta andando pra fogueira e senta. Fica lá até os dias passarem, quando o Redutos chama ele de volta pra revanche.

const AJOELHA_S := 3.6
const ANDA := 1.5            # m/s
const DESISTE_S := 40.0      # de andar: aparece sentado

var casa := Vector3.INF
var fogo := Vector3.INF
var _vivo: CorpoDeCavaleiro
var _modelo: Node3D
var _mundo: Mundo
var _ha := 0.0
var _vel := Vector3.ZERO

# Levanta do que sobrou do bicho. O Redutos fica com ele; sem Redutos, some depois de ajoelhar.
static func render_se(quem: Cavaleiro, modelo: Node3D, vivo: CorpoDeCavaleiro) -> void:
	var pai := quem.get_parent()
	if pai == null or not quem.is_inside_tree():  # teste sem cena
		return
	var q := CavaleiroEmPaz.new()
	q._vivo = vivo
	q._modelo = modelo
	q._mundo = quem.corpo.mundo
	q.casa = quem.casa
	q.fogo = quem.fogo
	pai.add_child(q)
	q.position = quem.corpo.position
	modelo.reparent(q)
	modelo.position = Vector3.ZERO
	modelo.rotation = Vector3(0, modelo.rotation.y, 0)
	vivo.derrubar(1.0)
	vivo.sem_escudo = true
	Sons.tocar("cavaleiro_rende", q.position)
	if Jogo.redutos == null or not Jogo.redutos.descansar(q):
		q.casa = Vector3.INF

# Já sentado: a partida abriu com ele vencido.
static func sentado(pai: Node3D, mundo: Mundo, onde: Vector3, de_frente: Vector3) -> CavaleiroEmPaz:
	var q := CavaleiroEmPaz.new()
	q._vivo = CorpoDeCavaleiro.new()
	q._modelo = Node3D.new()
	q._mundo = mundo
	q.casa = onde
	q.fogo = de_frente
	q._ha = AJOELHA_S
	q.add_child(q._modelo)
	pai.add_child(q)
	q.position = onde
	q._modelo.rotation.y = atan2(de_frente.x - onde.x, de_frente.z - onde.z)
	q._vivo.montar(q._modelo)
	q._vivo.sem_escudo = true
	q._vivo.plantar(Transform3D(q._modelo.basis, onde), q._chao)
	return q

func no_lugar() -> bool:
	return _ha >= AJOELHA_S and Fauna._distancia(position, casa) < 0.3

func _chao(_x: float, _z: float, _y: float) -> float:
	return position.y

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	var antes := _ha
	_ha += dt
	if _ha > Animal.PISCA_S:
		_vivo.corpo.pintar(&"pisca", 0.0)
	if casa == Vector3.INF and _ha > AJOELHA_S * 2.0:
		queue_free()
		return
	var pose := ""
	_vel = Vector3.ZERO
	if _ha >= AJOELHA_S and casa != Vector3.INF:
		if antes < AJOELHA_S:
			_vivo.levantar()
		if no_lugar():
			pose = "senta"
			_virar(fogo - position, dt)
		elif _ha > DESISTE_S:
			position = casa
		else:
			_vel = (casa - position) * Vector3(1, 0, 1)
			_vel = _vel.normalized() * ANDA
			position += _vel * dt
			_virar(_vel, dt)
			var alto := float(_mundo.altura(floori(position.x), floori(position.z)))
			if absf(alto - position.y) < 2.5:   # telhado ou copa não é chão
				position.y = lerpf(position.y, alto, 1.0 - exp(-12.0 * dt))
	_mundo.sombrear(_modelo, position)
	_vivo.posar(pose, null, 0.0, dt)
	_vivo.passar(dt, Transform3D(_modelo.basis, position), _vel, _chao)

func _virar(pra: Vector3, dt: float) -> void:
	_modelo.rotation.y = lerp_angle(_modelo.rotation.y, atan2(pra.x, pra.z), minf(1.0, dt * 4.0))
