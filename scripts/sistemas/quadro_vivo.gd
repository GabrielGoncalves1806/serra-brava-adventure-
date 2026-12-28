extends MaquinaViva
class_name QuadroVivo
# O ponteiro e as três luzes do quadro de força. Só lê a rede.

const PINO := Vector3(0, 1.3, 0)
const PERTO := 0.85  # daí pra cima é no limite
const VERDE := [8.0, 60.0]     # graus do mostrador, do lado de quem tem de sobra até o vermelho
const AMARELO := [66.0, 114.0]
const VERMELHO := [124.0, 196.0]
const APAGADO := 204.0
const LUZES := ["luz_d_", "luz_l_", "luz_f_"]

var _ponteiro := MeshInstance3D.new()
var _luzes: Array[MeshInstance3D] = []
var _em := APAGADO

func _init(dona: Estrutura) -> void:
	_dona = dona
	_ponteiro.mesh = Obras.viva(&"quadro_forca", "ponteiro_", PINO)
	_ponteiro.position = PINO
	add_child(Obras.miuda(_ponteiro))
	for comeco: String in LUZES:
		var luz := Obras.miuda(MeshInstance3D.new())
		luz.mesh = Obras.viva(&"quadro_forca", comeco, Vector3.ZERO)
		luz.visible = false
		luz.visibility_range_end = ATE  # é por ela que se lê de longe
		add_child(luz)
		_luzes.append(luz)

# Que luz acende. "" = sem energia, nenhuma.
static func luz_de(r: Rede) -> String:
	if r == null or r.gera <= 0:
		return ""
	return LUZES[2] if r.falta() else LUZES[1] if r.usa >= r.gera * PERTO else LUZES[0]

# Onde o ponteiro para.
static func grau_de(r: Rede) -> float:
	if r == null or r.gera <= 0:
		return APAGADO
	var quanto := r.usa / float(r.gera)
	match luz_de(r):
		"luz_d_":
			return lerpf(VERDE[0], VERDE[1], quanto / PERTO)
		"luz_l_":
			return lerpf(AMARELO[0], AMARELO[1], (quanto - PERTO) / (1.0 - PERTO))
	return lerpf(VERMELHO[0], VERMELHO[1], minf(1.0, quanto - 1.0))

func _process(dt: float) -> void:
	if Jogo.fabrica == null or not a_vista():
		return
	var r := Jogo.fabrica.energia.rede(_dona)
	var acesa := luz_de(r)
	for i in LUZES.size():
		_luzes[i].visible = LUZES[i] == acesa
	_em = lerpf(_em, grau_de(r), 1.0 - exp(-4.0 * dt))
	var treme := sin(Jogo.tempo * 9.0) * 1.2 if acesa != "" else 0.0  # agulha viva
	_ponteiro.rotation.z = deg_to_rad(_em + treme - 90.0)
