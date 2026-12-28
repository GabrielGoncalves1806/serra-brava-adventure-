extends MaquinaViva
class_name ColocadorVivo
# O que se mexe na gruazinha: a lança, a corda, a pinça com a coisa da vez, o guincho, a lanterna e o que se vê no caixote. Só lê a conta.

const PE_DA_LANCA := Vector3(0, 1.27, -0.07)
const LANCA := 1.24
const EM_PE := 80.0     # graus: parada, nada passa da célula dela
const ESTICADA := 37.4  # a ponta em cima do meio da célula da frente
const ALTURAS := [1.85, 1.45, 0.75]  # do nó da pinça: parada, esticada, e com a coisa no chão
const NO_ALTO := Vector3(0, 2.02, -0.12)
const GUINCHO := Vector3(0, 0.72, -0.40)
const RODAS := [["roda1_", Vector3(0.305, 0.66, -0.335), 1.6], ["roda2_", Vector3(0.305, 0.395, -0.29), -3.2]]  # voltas em cada ida
const DEPRESSA := 2.2   # idas por segundo, no máximo
const ABRE := 20.0
const TAMANHO := {"muda": 0.70, "bloco": 0.36, "semente": 0.30}
const LUGARES: Array[Vector3] = [Vector3(-0.11, 0.33, 0.13), Vector3(0.11, 0.33, 0.29), Vector3(0.12, 0.33, 0.12), Vector3(-0.12, 0.33, 0.30), Vector3(0.0, 0.42, 0.21), Vector3(0.0, 0.33, 0.21)]
const NA_LEVE := 3         # e quantas aparecem na qualidade Leve
const POR_LUGAR := 4.0  # quantas cada uma que se vê vale
const SOM := ["roda", -15.0, 12.0, 1.5]

static var _de_corda: StandardMaterial3D

var coisa := MeshInstance3D.new()
var luz := MeshInstance3D.new()
var estoque: Array[MeshInstance3D] = []
var _lanca := MeshInstance3D.new()
var _pinca := Node3D.new()
var _garras: Array[MeshInstance3D] = []
var _rodas: Array[MeshInstance3D] = []
var _cordas: Array[MeshInstance3D] = []  # da ponta à pinça, da ponta ao alto do mastro, e dali ao guincho
var _som: AudioStreamPlayer3D
var _ida := 0.0       # 0 = parada, 1 = com a coisa no chão
var _vazia := false   # soltou, e está voltando
var _postos := -1
var _cresce := 0.0    # a coisa nova aparecendo na pinça
var _visto := -1

func _init(dona: Estrutura) -> void:
	_dona = dona
	_lanca = _peca("lanca_", PE_DA_LANCA)
	var no := Vector3(0, 1.27, 0.75)
	_pinca.add_child(Obras.miuda(_malha(Obras.viva(&"colocador", "pinca_", no))))
	for lado: String in ["garra_d_", "garra_e_"]:
		var g := Obras.miuda(_malha(Obras.viva(&"colocador", lado, no)))
		_garras.append(g)
		_pinca.add_child(g)
	_pinca.add_child(coisa)
	add_child(_pinca)
	for r: Array in RODAS:
		_rodas.append(Obras.miuda(_peca(r[0], r[1])))
	luz = _peca("luz_", Vector3.ZERO)
	Obras.miuda(luz)
	luz.visible = false
	for i in 3:
		var fio := CylinderMesh.new()
		fio.top_radius = 0.017
		fio.bottom_radius = 0.017
		fio.height = 1.0
		fio.radial_segments = 5
		fio.rings = 0
		fio.material = _corda()
		_cordas.append(Obras.miuda(_malha(fio)))
		add_child(_cordas[i])
	for l in LUGARES:
		var m := Obras.miuda(_malha(null))
		m.visible = false
		estoque.append(m)
		add_child(m)
	_som = Sons.laco(SOM[0], SOM[1], SOM[2])
	add_child(_som)
	_por_no_lugar()

static func _corda() -> StandardMaterial3D:
	if _de_corda == null:
		_de_corda = StandardMaterial3D.new()
		_de_corda.albedo_color = Color("#cdb27a")
		_de_corda.roughness = 0.95
	return _de_corda

static func _malha(mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	return m

func _peca(comeco: String, pivo: Vector3) -> MeshInstance3D:
	var m := _malha(Obras.viva(&"colocador", comeco, pivo))
	m.position = pivo
	add_child(m)
	return m

# Quanto da ida já foi, com `parte` (0 a 1) do tempo andado: primeiro acaba de voltar da outra, e chega antes de soltar.
static func ida(parte: float) -> float:
	return clampf((parte - 0.35) / 0.55, 0.0, 1.0)

func _process(dt: float) -> void:
	if Jogo.fabrica == null:
		return
	var k := Jogo.fabrica.peca(_dona) as Colocador
	if k == null:
		return
	if not a_vista():
		_postos = k.postos  # o que pôs sem ninguém ver não se repete depois
		_som.stream_paused = true
		return
	luz.visible = Jogo.fabrica.energia.energizado(_dona)
	if _postos >= 0 and k.postos != _postos:
		_vazia = true
	_postos = k.postos
	var antes := _ida
	_ida = move_toward(_ida, ida(k.andou / k.ritmo) if k.trabalhando else 0.0, DEPRESSA * dt)
	if _ida <= 0.0 and _vazia:
		_vazia = false
		_cresce = 0.0
	_cresce = move_toward(_cresce, 1.0, dt * 5.0)
	_na_pinca(k)
	if k.tem.hash() * 2 + int(coisa.visible) != _visto:
		_visto = k.tem.hash() * 2 + int(coisa.visible)
		_no_caixote(k)
	var mexeu := _ida - antes
	_som.stream_paused = mexeu == 0.0
	if mexeu != 0.0 or _garras[0].rotation.z != _abertura():
		for i in _rodas.size():
			_rodas[i].rotate_x(RODAS[i][2] * TAU * mexeu)
		_por_no_lugar()

func _abertura() -> float:
	return deg_to_rad(ABRE) if _vazia else 0.0

func _por_no_lugar() -> void:
	var vira := smoothstep(0.0, 0.6, _ida)
	var a := deg_to_rad(lerpf(EM_PE, ESTICADA, vira))
	_lanca.rotation.x = -a
	var ponta := PE_DA_LANCA + Vector3(0, sin(a), cos(a)) * LANCA
	var y := lerpf(lerpf(ALTURAS[0], ALTURAS[1], vira), ALTURAS[2], smoothstep(0.6, 1.0, _ida))
	_pinca.position = Vector3(0, y, ponta.z + 0.085)
	_garras[0].rotation.z = _abertura()
	_garras[1].rotation.z = -_abertura()
	_esticar(_cordas[0], ponta + Vector3(0, 0, 0.085), _pinca.position + Vector3(0, 0.08, 0))
	_esticar(_cordas[1], ponta + Vector3(0, 0.08, 0), NO_ALTO)
	_esticar(_cordas[2], NO_ALTO + Vector3(0, -0.04, -0.09), GUINCHO)

static func _esticar(corda: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var falta := b - a
	corda.position = (a + b) / 2.0
	corda.basis = Basis(Quaternion(Vector3.UP, falta.normalized())) * Basis.from_scale(Vector3(1, falta.length(), 1))

static func _tamanho(id: StringName) -> float:
	return TAMANHO["muda" if Pomar.MUDAS.has(id) else ("semente" if Dados.item(id).has("seed") else "bloco")]

# De pé, com o fundo em `onde`.
static func _vestir(m: MeshInstance3D, id: StringName, tamanho: float, onde: Vector3, giro: float) -> void:
	m.mesh = Modelos.item(id)
	var caixa := m.mesh.get_aabb()
	var t := tamanho / caixa.get_longest_axis_size()
	m.basis = Basis(Vector3.UP, giro) * Basis.from_scale(Vector3.ONE * t)
	var meio := caixa.get_center()
	m.position = onde - m.basis * Vector3(meio.x, caixa.position.y, meio.z)

func _na_pinca(k: Colocador) -> void:
	var id := k.na_pinca()
	coisa.visible = id != &"" and not _vazia
	if coisa.visible:
		_vestir(coisa, id, _tamanho(id) * maxf(0.05, _cresce), Vector3(0, -0.73, 0), 0.0)

func _no_caixote(k: Colocador) -> void:
	var lista: Array[StringName] = []
	for id: StringName in k.tem:
		var n: int = k.tem[id] - int(coisa.visible and id == k.na_pinca())
		for i in ceili(n / POR_LUGAR):
			lista.append(id)
	if Qualidade.nivel() == Qualidade.LEVE:
		lista = lista.slice(0, NA_LEVE)
	for i in estoque.size():
		estoque[i].visible = i < lista.size()
		if estoque[i].visible:
			_vestir(estoque[i], lista[i], _tamanho(lista[i]) * 0.55, LUGARES[i], i * 1.3)
