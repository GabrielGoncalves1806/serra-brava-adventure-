extends RefCounted
class_name Lampiao
# O lampião da cintura, aceso ou apagado, e de onde sai a luz que a pessoa carrega. É uma luz só: com tocha ou lampião numa das mãos, vale a da mão.

const DA_CINTURA: Array[StringName] = [&"lampiao", &"lanterna_do_rei"]  # o que se pendura lá
const NENHUM := "Ponha um lampião na cintura, na mochila"

var aceso := true
var alumia := false  # é dele a luz de agora
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

func tem() -> bool:
	return _quem.inventario.no(Inventario.CINTURA) != &""

func trocar() -> void:
	if not tem():
		Eventos.aviso.emit(NENHUM)
		return
	acender(not aceso)
	Sons.tocar("pegar")

func acender(sim: bool) -> void:
	aceso = sim
	_quem.boneco.cinto.acender(sim)

# onde: o pé dela. giro: pra onde olha; a frente é +Z.
func alumiar(fogo: Fogo, onde: Vector3, giro: float) -> void:
	var direita := _quem.mao()
	var esquerda := _quem.segunda()
	# com tocha numa mão e lampião na outra, vale o lampião, que vai mais longe
	var na_direita := direita in DA_CINTURA or direita == &"tocha" and not esquerda in DA_CINTURA
	fogo.na_mao(direita if na_direita else esquerda)
	if not na_direita and esquerda == ChamaViva.ITEM:
		fogo.fraquejar(_quem.chama.forca())
	fogo.rotation.y = giro
	alumia = not fogo.visible and tem() and aceso
	if alumia:
		fogo.na_cintura(_quem.boneco.cinto.balanco(), _quem.inventario.no(Inventario.CINTURA))
	elif not fogo.visible and _quem.brasa.viva:
		fogo.na_lamina()
	fogo.position = onde + Basis(Vector3.UP, giro) * Vector3(-0.35 if na_direita else 0.35, 0, 0.35)
