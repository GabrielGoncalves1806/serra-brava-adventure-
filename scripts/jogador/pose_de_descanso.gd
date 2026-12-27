extends RefCounted
class_name PoseDeDescanso
# Parado com arma ou ferramenta: o braço pende do lado do corpo, com a ponta pra baixo e pra fora. A lança e a vara de pesca ficam em pé.

const OMBRO := Vector3(0.04, 0, -0.15)   # do braço direito; z é quanto abre pro lado
const COTOVELO := -0.24
# pra onde vão o cabo e o fio, no corpo, como em PoseDeLuta: frente +Z, direita -X
const LAMINA := [0.0, "", Vector3(-0.34, -0.6, 0.72), Vector3(-0.1, -0.75, -0.6)]
const ARCO := [0.0, "", Vector3(-0.14, -0.38, 0.9), Vector3(-0.1, -0.9, -0.38)]  # pego pelo meio, de comprido, com a corda pra cima
const VARA := [0.0, "", Vector3(-0.2, 1, 0.5), Vector3(0, -0.5, 1)]  # a de pesca: comprida demais pra ponta ir pra baixo
const CAJADO := [0.0, "", Vector3(-0.06, 1, 0.05), Vector3(0, 0, 1)]

# Só a mão direita: na esquerda só vão escudo, tocha e lampião, que já têm o seu jeito.
static func vestir(b: Boneco, tipo: String, quanto: float) -> void:
	if quanto <= 0.0 or tipo in ["", "shield"]:
		return
	var braco := b.bracos[1]
	var cotovelo := b.cotovelos[1]
	braco.rotation = braco.rotation.lerp(OMBRO + Vector3(0, 0, braco.rotation.z * 0.3), quanto)
	cotovelo.rotation.x = lerpf(cotovelo.rotation.x, COTOVELO, quanto)
	var no_pulso := (b.tronco.basis * braco.basis * cotovelo.basis).orthonormalized().inverse()
	var giro := PoseDeLuta._giro(CAJADO if tipo == "spear" else VARA if tipo == "rod" else ARCO if tipo == "bow" else LAMINA)
	b.mao.quaternion = b.mao.quaternion.slerp(Quaternion(no_pulso * Basis(giro) * Boneco.PEGADA.inverse()), quanto)
