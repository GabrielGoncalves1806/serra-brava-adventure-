extends MaquinaViva
class_name QuebradorVivo
# O que se mexe no quebrador: o braço com a ferramenta, as engrenagens, a lâmpada e o motor. Só lê a conta.

const EIXO := Vector3(0, 0.8, 0)
const REPOUSO := -14.0  # graus; pra frente é positivo
const ARMADO := -40.0
const BATE := {"axe": 50.0, "pick": 41.0, "hoe": 108.0}  # onde a cabeça de cada uma encontra o que está na frente
const TAMANHO := 1.22   # da ferramenta: é ela que se vê de longe
const LONGE_DO_EIXO := 0.07
const RODAS := [["roda1_", Vector3(0.437, 0.8, 0), 0.25], ["roda2_", Vector3(0.437, 0.5207, -0.2255), -0.45], ["roda3_", Vector3(0.437, 0.335, -0.215), 0.5625]]  # voltas por segundo, pelos dentes
const SOM := ["motor", -17.0, 14.0, 1.25]

var ferramenta := MeshInstance3D.new()
var _braco := MeshInstance3D.new()
var _rodas: Array[MeshInstance3D] = []
var _luz := MeshInstance3D.new()
var _som: AudioStreamPlayer3D
var _embalo := 0.0
var _em := REPOUSO

func _init(dona: Estrutura) -> void:
	_dona = dona
	_braco.mesh = Obras.viva(&"quebrador", "braco_", EIXO)
	_braco.position = EIXO
	add_child(_braco)
	ferramenta.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3.ONE * TAMANHO), Vector3(0, LONGE_DO_EIXO, 0))
	ferramenta.visible = false
	_braco.add_child(ferramenta)
	for r: Array in RODAS:
		var roda := Obras.miuda(MeshInstance3D.new())
		roda.mesh = Obras.viva(&"quebrador", r[0], r[1])
		roda.position = r[1]
		add_child(roda)
		_rodas.append(roda)
	_luz.mesh = Obras.viva(&"quebrador", "luz_", Vector3.ZERO)
	Obras.miuda(_luz)
	_luz.visible = false
	add_child(_luz)
	_som = Sons.laco(SOM[0], SOM[1], SOM[2])
	add_child(_som)

# Onde o braço está quando já andou `parte` (0 a 1) do caminho até o próximo golpe. Bate em 1, e é dali que ele volta.
static func angulo(parte: float, bate: float) -> float:
	if parte < 0.45:
		return lerpf(bate, ARMADO, smoothstep(0.0, 0.45, parte))
	if parte < 0.84:
		return ARMADO
	return lerpf(ARMADO, bate, pow(minf(1.0, (parte - 0.84) / 0.16), 2.0)) if parte < 1.0 else bate

# O braço agora, em graus.
func grau() -> float:
	return _em

func _process(dt: float) -> void:
	var q := Jogo.fabrica.peca(_dona) as Quebrador if Jogo.fabrica != null else null
	if q == null:
		return
	if not a_vista():
		_som.stream_paused = true
		return
	ferramenta.visible = q.ferramenta != &""
	if ferramenta.visible:
		ferramenta.mesh = Modelos.item(q.ferramenta)
	_luz.visible = q.trabalhando
	if q.trabalhando:
		_em = angulo(q.andou / q.ritmo, BATE.get(Dados.item(q.ferramenta).get("tool", ""), 50.0))
	else:
		_em = move_toward(_em, REPOUSO, dt * 70.0)
	_braco.rotation.x = deg_to_rad(_em)
	_embalo = move_toward(_embalo, 1.0 if q.trabalhando else 0.0, dt * 1.5)
	_som.stream_paused = _embalo <= 0.0
	if _embalo > 0.0:
		_som.pitch_scale = SOM[3] * lerpf(0.6, 1.0, _embalo)
		_som.volume_db = SOM[1] + linear_to_db(maxf(_embalo, 0.01))
		for i in _rodas.size():
			_rodas[i].rotate_x(RODAS[i][2] * TAU * _embalo * dt)
