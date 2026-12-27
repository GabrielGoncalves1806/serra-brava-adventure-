extends RefCounted
class_name PoseDeEscudo
# Em que pé está o escudo, de 0 a 1, pros dois desenhos: o do Boneco (3ª pessoa) e o da MaoDePerto (1ª). Quem manda no tempo é o Escudo.

const SOBE := 16.0        # por segundo: levanta em um piscar
const DESCE := 7.0
const TRANCO_S := 0.24    # a pancada empurrando ele
const EMPURRA_S := 0.32   # e ele empurrando a pancada
const PEGA := {&"escudo_madeira": 0.32, &"escudo_ferro": 0.495, &"escudo_do_cavaleiro": 0.42}  # altura da alça em cada modelo

# Lugares na 3ª pessoa: frente +Z, a esquerda dele é +X, chão 0.
const MAO := Vector3(0.12, 1.12, 0.47)       # erguido
const MAO_ABERTA := Vector3(0.62, 1.32, -0.12)  # jogado pro lado
const ARMA := Vector3(-0.44, 1.02, -0.04)    # a direita espera, pronta
const LAMINA := [0.0, "", Vector3(-0.4, 0.9, 0.2), Vector3(-0.2, -0.1, 1)]  # em pé, longe do escudo: cabo e fio, como em PoseDeLuta
const TRONCO := Vector3(0.14, -0.42, 0.0)    # o ombro do escudo vai na frente
const TRONCO_ABERTO := Vector3(-0.2, 0.55, -0.08)
const AGACHA := 0.09
const PES := [Vector3(0.14, 0, 0.22), Vector3(-0.15, 0, -0.2)]  # esquerdo, direito

var sobe := 0.0
var tranco := 0.0
var empurra := 0.0
var abre := 0.0
var _numero := 0

func passar(dt: float, escudo: Escudo) -> void:
	tranco = maxf(0.0, tranco - dt / TRANCO_S)
	empurra = maxf(0.0, empurra - dt / EMPURRA_S)
	if escudo == null:
		return
	sobe = move_toward(sobe, float(escudo.erguido), dt * (SOBE if escudo.erguido else DESCE))
	abre = move_toward(abre, float(escudo.aberta() and escudo.tem()), dt * (14.0 if escudo.aberta() else 4.0))
	if escudo.numero != _numero:
		_numero = escudo.numero
		match escudo.defesa:
			Escudo.Defesa.SEGUROU:
				tranco = 1.0
			Escudo.Defesa.APAROU:
				empurra = 1.0

func peso() -> float:
	return maxf(smoothstep(0.0, 1.0, sobe), abre)

# Quanto ele está fora do lugar, pra trás (negativo) ou pra frente, em pedaços da pancada inteira.
func balanco() -> float:
	return sin(empurra * PI) - sin(sqrt(tranco) * PI)

func mao() -> Vector3:
	return MAO.lerp(MAO_ABERTA, abre) + Vector3(0, 0.02, 0.15) * balanco()

func tronco() -> Vector3:
	return TRONCO.lerp(TRONCO_ABERTO, abre) + Vector3(0.22, 0, 0) * balanco()

# Pra onde a frente dele aponta, no corpo.
func virado() -> Basis:
	return Basis(Vector3.UP, 1.2 * abre) * Basis(Vector3.RIGHT, -0.08 - 0.25 * balanco() - 0.5 * abre)
