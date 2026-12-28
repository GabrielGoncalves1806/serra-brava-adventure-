extends MaquinaViva
class_name TrituradorVivo
# O que se mexe no triturador: os rolos, o pinhão, as canecas, a roleta, o sino, e o minério que desce e sai moído. Só lê a conta.

const ROLO_E := Vector3(-0.10, 1.10, 0)
const ROLO_D := Vector3(0.505, 1.10, 0)
const PINHAO := Vector3(0.505, 0.45, 0)
const ROLETA := Vector3(0.2025, 1.735, 0)
const RAIO := [0.027, 0.198]     # da fatia
const NA_FRENTE := 1.026         # z dela, na frente do mostrador
const SINO := Vector3(0.58, 2.40, 0.945)
const RODAS := [-0.76, 0.44, 2.08]  # x do elevador, y da roda de baixo e da de cima
const DA_RODA := 0.117           # do meio dela até as canecas
const CANECA := Vector3(-0.643, 1.26, 0.5)  # onde a do modelo nasce
const CANECAS := 12
const GIRA := 2.2                # rad por segundo dos rolos, com a força cheia
const DO_PINHAO := 2.25          # voltas dele por volta do rolo
const SOBE := 0.4                # m por segundo das canecas
const DESCE := [Vector3(0.2, 1.86, 0.5), Vector3(0.2, 1.30, 0.5)]     # o minério, da boca até os dentes
const SAI := [Vector3(0.05, 0.70, 0.5), Vector3(0.93, 0.40, 0.5)]     # o moído, pela calha
const CALHA_S := 0.7
const ATRAS := 0.28              # s entre o primeiro e o que veio de brinde
const TOCA_S := 1.6
const SOM := ["triturador", -13.0, 18.0]

static var _fatias := {}

var rolo_e: MeshInstance3D
var rolo_d: MeshInstance3D
var ponteiro: MeshInstance3D
var sino: MeshInstance3D
var luz: MeshInstance3D
var sinos := 0         # quantas vezes tocou
var _pinhao: MeshInstance3D
var _fatia: MeshInstance3D
var _canecas := MultiMeshInstance3D.new()
var _minerio := MeshInstance3D.new()
var _moidos: Array[MeshInstance3D] = [MeshInstance3D.new(), MeshInstance3D.new()]
var _som: AudioStreamPlayer3D
var _volta := 0.0      # m que as canecas andaram
var _saiu := -1        # o `moidos` da última olhada; -1 = estava longe
var _ha := INF         # s desde que o último saiu
var _tocou_ha := INF

func _init(dona: Estrutura) -> void:
	_dona = dona
	rolo_e = _peca("rolo_e_", ROLO_E)
	rolo_d = _peca("rolo_d_", ROLO_D)
	_pinhao = Obras.miuda(_peca("pinhao_", PINHAO))
	ponteiro = Obras.miuda(_peca("ponteiro_", ROLETA))
	sino = Obras.miuda(_peca("sino_", SINO))
	luz = Obras.miuda(_peca("luz_", Vector3.ZERO))
	luz.visible = false
	_fatia = MeshInstance3D.new()
	_fatia.position = ROLETA + Vector3(0, 0, NA_FRENTE)
	add_child(Obras.miuda(_fatia))
	for m: MeshInstance3D in [_minerio] + _moidos:
		m.visible = false
		add_child(Obras.miuda(m))
	_por_canecas()
	_som = Sons.laco(SOM[0], SOM[1], SOM[2])
	add_child(_som)

func _peca(comeco: String, pivo: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Obras.viva(&"triturador", comeco, pivo)
	m.position = pivo
	add_child(m)
	return m

func _por_canecas() -> void:
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = Obras.viva(&"triturador", "caneca_", CANECA)
	todas.instance_count = CANECAS
	_canecas.multimesh = todas
	_canecas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_canecas.visibility_range_end = luz.visibility_range_end
	add_child(_canecas)
	_andar_as_canecas()

# Sobem pela esquerda, de boca pra cima, viram lá no alto e descem de boca pra baixo.
static func caneca_em(k: int, volta: float) -> Transform3D:
	var reta: float = RODAS[2] - RODAS[1]
	var curva := PI * DA_RODA
	var d := fposmod(volta + k * (reta + curva) * 2.0 / CANECAS, (reta + curva) * 2.0)
	var desce := d >= reta + curva
	d = fposmod(d, reta + curva)
	var gira := PI if d < reta else PI * (1.0 - (d - reta) / curva)
	var meio := Vector3(RODAS[0], RODAS[1] + minf(d, reta), 0.5)
	if desce:
		gira -= PI
		meio.y = RODAS[2] - minf(d, reta)
	return Transform3D(Basis(Vector3.BACK, gira), meio + Vector3(cos(gira), sin(gira), 0) * DA_RODA)

func _andar_as_canecas() -> void:
	for k in CANECAS:
		_canecas.multimesh.set_instance_transform(k, caneca_em(k, _volta))

# A fatia dourada, do tamanho da chance, com o meio no alto. Uma malha por chance.
static func fatia(chance: float) -> ArrayMesh:
	if not _fatias.has(chance):
		var m := Malha.new()
		var lados := maxi(4, ceili(chance * 16.0))
		for i in lados:
			var a := chance * TAU * (float(i) / lados - 0.5)
			var b := chance * TAU * (float(i + 1) / lados - 0.5)
			var p := [Vector3(sin(a), cos(a), 0), Vector3(sin(b), cos(b), 0)]
			m.triangulo(p[0] * RAIO[0], p[0] * RAIO[1], p[1] * RAIO[1], Color("#ffc531"))
			m.triangulo(p[0] * RAIO[0], p[1] * RAIO[1], p[1] * RAIO[0], Color("#ffc531"))
		_fatias[chance] = m.fechar()
	return _fatias[chance]

# De que lado o ponteiro fica: 0 é pra cima, no meio da fatia.
static func grau(onde: float, chance: float) -> float:
	return wrapf(-(onde - chance / 2.0) * TAU, -PI, PI)

func _process(dt: float) -> void:
	var t := Jogo.fabrica.peca(_dona) as Triturador if Jogo.fabrica != null else null
	if t == null:
		return
	if not a_vista():
		_saiu = -1
		_som.stream_paused = true
		return
	var anda := Jogo.fabrica.quanto(_dona) if t.trabalhando else 0.0
	_som.stream_paused = anda <= 0.0
	_som.pitch_scale = lerpf(0.7, 1.0, anda)
	luz.visible = t.trabalhando
	rolo_e.rotation.z = wrapf(rolo_e.rotation.z - GIRA * anda * dt, -PI, PI)
	rolo_d.rotation.z = -rolo_e.rotation.z
	_pinhao.rotation.z = wrapf(_pinhao.rotation.z - GIRA * DO_PINHAO * anda * dt, -PI, PI)
	if anda > 0.0:
		_volta += SOBE * anda * dt
		_andar_as_canecas()
	_fatia.mesh = fatia(t.chance)
	ponteiro.rotation.z = grau(t.ponteiro(), t.chance)
	_descer(t)
	_sair(t, dt)

# O minério de agora: cai da boca, treme em cima dos dentes e some entre eles.
func _descer(t: Triturador) -> void:
	var qual := t.moendo()
	_minerio.visible = qual != &"" and t.feito() < 0.9
	if not _minerio.visible:
		return
	_vestir(_minerio, qual, 0.34)
	var k := t.feito() / 0.9
	_minerio.position = (DESCE[0] as Vector3).lerp(DESCE[1], k) + Vector3(sin(k * 60.0), 0, cos(k * 47.0)) * 0.012
	_minerio.rotation = Vector3(k * 1.3, k * 2.0, 0)

# O que saiu desce pela calha. Em dobro são dois, e o sino toca.
func _sair(t: Triturador, dt: float) -> void:
	_ha += dt
	_tocou_ha += dt
	if t.moidos != _saiu:
		if _saiu >= 0:
			_ha = 0.0
			for m in _moidos:
				_vestir(m, t.proximo() if t.proximo() != &"" else &"cobre_triturado", 0.30)
			if t.dobrou:
				_tocar()
		_saiu = t.moidos
	for i in 2:
		var k := (_ha - i * ATRAS) / CALHA_S
		_moidos[i].visible = k >= 0.0 and k < 1.0 and (i == 0 or t.dobrou)
		if _moidos[i].visible:
			_moidos[i].position = (SAI[0] as Vector3).lerp(SAI[1], k)
	sino.rotation.z = sin(_tocou_ha * 15.0) * 0.5 * pow(1.0 - _tocou_ha / TOCA_S, 2.0) if _tocou_ha < TOCA_S else 0.0

func _tocar() -> void:
	sinos += 1
	_tocou_ha = 0.0
	Sons.tocar("sino", to_global(SINO))
	for onde: Vector3 in [Vector3(0.2, 1.42, 0.95), Vector3(0.95, 0.5, 0.6)]:
		Lascas.faisca(_dona.get_parent(), to_global(onde), global_basis.z + Vector3.UP)

func _vestir(m: MeshInstance3D, id: StringName, tamanho: float) -> void:
	m.mesh = Modelos.item(id)
	m.scale = Vector3.ONE * tamanho / m.mesh.get_aabb().get_longest_axis_size()
