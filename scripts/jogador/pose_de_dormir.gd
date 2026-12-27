extends RefCounted
class_name PoseDeDormir
# O boneco deitado de costas na cama, sem o casaco e com a coberta até o peito. As medidas são as de assets/modelos/cama.glb: cabeceira em -Z.

const COSTAS := 0.45   # m do chão até o meio do corpo
const PES := 1.09      # m do meio da cama até onde ficariam os pés, com as pernas esticadas
const TRAVESSEIRO := 0.09  # m que ele levanta a cabeça
const LAMPIAO := Vector3(0.2, 0.6, 0.7)  # em pé na coberta, nos pés dele
const OLHOS := Vector3(0, 0.95, -0.45)  # de onde a câmera olha

static func vestir(b: Boneco) -> void:
	b.corpo.position = Vector3(0, COSTAS, PES)
	b.corpo.rotation = Vector3(-PI / 2.0, 0, 0)
	b.tronco.rotation = Vector3.ZERO
	b.cabeca.rotation = Vector3(0.22, 0, 0)
	b.cabeca.position.z = TRAVESSEIRO
	b.vestes.tirar(true)
	b.enfeites.tirar(true)
	b.fechar_olhos(true)
	for i in 2:
		b.bracos[i].rotation = Vector3(0, 0, 0.03 if i == 0 else -0.03)
		b.cotovelos[i].rotation = Vector3.ZERO
		b.pernas[i].visible = false  # embaixo da coberta
	for no: Node3D in [b.agasalho] + b._mangas:
		no.visible = false
	b.cinto.pousar((b.corpo.transform * b.tronco.transform).affine_inverse() * Transform3D(Basis(), LAMPIAO))

# De volta em pé, como estava antes de deitar.
static func tirar(b: Boneco, agasalhado: bool) -> void:
	b.corpo.transform = Transform3D.IDENTITY
	b.cabeca.position.z = 0.0
	b.vestes.tirar(false)
	b.enfeites.tirar(false)
	b.fechar_olhos(false)
	for perna in b.pernas:
		perna.visible = true
	b.agasalhar(agasalhado)
