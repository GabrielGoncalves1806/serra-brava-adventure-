extends MaquinaViva
class_name FunilVivo
# O que se mexe no funil: o fole que respira, as duas engrenagens e a lâmpada. Só lê a conta.

const FOLE := Vector3(0, 0.5, -0.1)
const RODAS := [["roda1_", Vector3(0.385, 0.3, -0.1), 0.3], ["roda2_", Vector3(0.385, 0.3, 0.092), -0.45]]  # voltas por segundo
const FOLEGO_S := 1.0  # uma respirada, que é o que ele leva pra puxar duas vezes

var _fole := MeshInstance3D.new()
var _rodas: Array[MeshInstance3D] = []
var _luz := MeshInstance3D.new()
var _tempo := 0.0
var _embalo := 0.0

func _init(dona: Estrutura) -> void:
	_dona = dona
	_fole.mesh = Obras.viva(&"funil", "fole_", FOLE)
	_fole.position = FOLE
	add_child(_fole)
	for r: Array in RODAS:
		var roda := Obras.miuda(MeshInstance3D.new())
		roda.mesh = Obras.viva(&"funil", r[0], r[1])
		roda.position = r[1]
		add_child(roda)
		_rodas.append(roda)
	_luz.mesh = Obras.viva(&"funil", "luz_", Vector3.ZERO)
	Obras.miuda(_luz)
	_luz.visible = false
	add_child(_luz)

func _process(dt: float) -> void:
	var f := Jogo.fabrica.peca(_dona) as Funil if Jogo.fabrica != null else null
	if f == null or not a_vista():
		return
	_luz.visible = f.trabalhando
	_embalo = move_toward(_embalo, 1.0 if f.trabalhando else 0.0, dt * 2.0)
	if _embalo <= 0.0:
		return
	_tempo += dt * TAU / FOLEGO_S
	_fole.scale.y = 1.0 - 0.32 * _embalo * (0.5 - 0.5 * cos(_tempo))
	for i in _rodas.size():
		_rodas[i].rotate_x(RODAS[i][2] * TAU * _embalo * dt)
