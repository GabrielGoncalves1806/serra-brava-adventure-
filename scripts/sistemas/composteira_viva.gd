extends MaquinaViva
class_name ComposteiraViva
# O que se mexe na composteira: a pedra na corda, o tambor, as rodinhas e o que se vê dentro. Só lê a conta: a altura da pedra é quanto falta.

const ALTO := 1.14     # a pedra, vazia
const BAIXO := 0.36    # e com o composto pronto
const PEDRA := Vector3(0.405, ALTO, -0.4)
const ROLDANA := Vector3(0.412, 1.34, -0.4)
const NO := 0.09       # da pedra até o nó da corda
const EIXO := Vector3(0, 0.6, 0)
const FUNDO := Vector3(0, 0.34, 0)  # do que tem dentro
const CHEIO := 0.36    # m, daí até o alto da terra
const RODAS := [["roda1_", Vector3(0, 0.235, 0.215)], ["roda2_", Vector3(0, 0.235, -0.215)]]
const VOLTAS := 4      # do tambor, por composto
const PARADO := 0.75   # de cada volta, com a janela na frente
const DAS_RODAS := 4.6 # voltas delas pra uma do tambor
const SOBE := 0.9      # m por segundo, com a pedra voltando pro alto
const SOM := ["roda", -17.0, 10.0]

var verde: MeshInstance3D
var terra: MeshInstance3D
var pronta: MeshInstance3D
var _pedra: MeshInstance3D
var _fio: MeshInstance3D
var _tambor: MeshInstance3D
var _rodas: Array[MeshInstance3D] = []
var _som: AudioStreamPlayer3D
var _prontos := -1
var _vista := false

func _init(dona: Estrutura) -> void:
	_dona = dona
	_tambor = _peca("tambor_", EIXO)
	_pedra = _peca("pedra_", PEDRA)
	_fio = Obras.miuda(_peca("fio_", ROLDANA))
	for r: Array in RODAS:
		_rodas.append(Obras.miuda(_peca(r[0], r[1])))
	verde = Obras.miuda(_peca("verde_", FUNDO))
	terra = Obras.miuda(_peca("terra_", FUNDO))
	pronta = Obras.miuda(_peca("pronta_", Vector3.ZERO))
	for m: MeshInstance3D in [verde, terra, pronta]:
		m.visible = false
	_som = Sons.laco(SOM[0], SOM[1], SOM[2])
	add_child(_som)
	_descer(ALTO)

func _peca(comeco: String, pivo: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Obras.viva(&"composteira", comeco, pivo)
	m.position = pivo
	add_child(m)
	return m

func pedra_em() -> float:
	return _pedra.position.y

# Quantas voltas o tambor já deu com esta parte feita. Ele espera, dá uma inteira e para: a janela nunca fica virada pro chão.
static func volta(parte: float) -> float:
	var k := parte * VOLTAS
	return floorf(k) + smoothstep(PARADO, 1.0, k - floorf(k))

func _descer(y: float) -> void:
	_pedra.position.y = y
	_fio.scale.y = ROLDANA.y - y - NO  # a corda do modelo tem 1 m

func _process(dt: float) -> void:
	var c := Jogo.fabrica.peca(_dona) as Composteira if Jogo.fabrica != null else null
	if c == null:
		return
	if not a_vista():
		_vista = false
		_som.stream_paused = true
		return
	var feito := c.feito()
	var y := lerpf(ALTO, BAIXO, feito)
	_descer(move_toward(pedra_em(), y, SOBE * dt) if _vista and y > pedra_em() else y)
	var antes := _tambor.rotation.x
	_tambor.rotation.x = fposmod(volta(feito), 1.0) * TAU
	for r in _rodas:
		r.rotation.x = -volta(feito) * DAS_RODAS * TAU
	_som.stream_paused = is_equal_approx(antes, _tambor.rotation.x)
	verde.visible = not c.plantas.is_empty()
	terra.visible = verde.visible or c.prontos > 0
	terra.scale.y = lerpf(0.12, 1.0, feito) if verde.visible else 1.0
	verde.scale.y = lerpf(0.9, 0.12, feito)  # o que ainda é folha, em cima do que já virou terra
	verde.position.y = FUNDO.y + CHEIO * terra.scale.y * 0.94
	pronta.visible = c.prontos > 0
	if _vista and c.prontos > _prontos and _prontos >= 0:
		Sons.tocar("golpe_terra", global_position)
	_prontos = c.prontos
	_vista = true
