extends RefCounted
class_name PoseDeArco
# Em que pé está o tiro, pros dois desenhos: o do Boneco (3ª pessoa) e o da MaoDePerto (1ª). A direita segura o arco na frente, a esquerda puxa a corda até o queixo.

const SOBE := 9.0       # por segundo: levanta o arco
const DESCE := 4.0
const SOLTA_S := 0.32   # a mão da corda abrindo, depois do tiro
const VOLTA := 22.0     # a corda, por segundo

# Lugares na 3ª pessoa: frente +Z, direita -X, chão 0.
const MAO := Vector3(0.19, 1.51, 0.77)  # a flecha passa do lado do rosto, na altura do queixo
const ABERTA := Vector3(0.14, -0.02, -0.22)  # pra onde a mão da corda vai quando solta
const TRONCO := 1.2    # rad: de lado, com o ombro do arco na frente
const OMBROS := Vector3(0, 1.4, 0)  # mirando pra cima ou pra baixo, gira em volta daqui
const PES := [Vector3(0.12, 0, -0.24), Vector3(-0.12, 0, 0.26)]  # esquerdo, direito
const INCLINADO := 0.16  # o arco vai um pouco deitado

var peso := 0.0         # 0 = pose de sempre
var puxada := 0.0
var solta := 0.0        # 1 = acabou de atirar
var puxou := 0.0        # onde está a mão da corda: depois do tiro ela fica pra trás
var sobe := 0.0         # rad acima do horizonte
var na_lente := Vector3.FORWARD  # pra onde a flecha da 1ª pessoa aponta: a cruz ou o dedo
var flecha: StringName = &""
var qual: StringName = &"arco"
var _numero := 0

func passar(dt: float, arco: Arco) -> void:
	solta = maxf(0.0, solta - dt / SOLTA_S)
	if arco == null:
		peso = 0.0
		return
	var quer := arco.mirando()
	peso = move_toward(peso, float(quer), dt * (SOBE if quer else DESCE))
	if arco.numero != _numero:
		_numero = arco.numero
		solta = 1.0
	if arco.puxando():
		puxada = arco.puxada
		puxou = move_toward(puxou, puxada, dt * 7.0)
		flecha = arco.flecha
		qual = arco.qual()
	else:
		puxada = move_toward(puxada, 0.0, dt * VOLTA)
		flecha = &""
	if quer:
		na_lente = na_lente.slerp(arco.na_lente(), 1.0 - exp(-18.0 * dt)) if peso > 0.2 else arco.na_lente()
		sobe = lerpf(sobe, asin(clampf(arco.rumo().y, -1.0, 1.0)), 1.0 - exp(-18.0 * dt)) if peso > 0.2 else asin(clampf(arco.rumo().y, -1.0, 1.0))

func quanto() -> float:
	return smoothstep(0.0, 1.0, peso)

func gira() -> Basis:
	return Basis(Vector3.RIGHT, -sobe)

func mao_do_arco() -> Vector3:
	return OMBROS + gira() * (MAO - OMBROS)

func mao_da_corda() -> Vector3:
	var abre := smoothstep(0.0, 1.0, 1.0 - solta) if flecha == &"" else 0.0
	return OMBROS + gira() * (MAO + Vector3.BACK * Corda.no(puxou).x - OMBROS + ABERTA * abre)

# Pra onde vão o cabo e o fio do modelo: em pé, atirando pra frente.
func lamina() -> Basis:
	var cabo := gira() * Vector3(-sin(INCLINADO), cos(INCLINADO), 0)
	return Basis(PoseDeLuta._giro([0.0, "", cabo, gira() * Vector3.BACK]))
