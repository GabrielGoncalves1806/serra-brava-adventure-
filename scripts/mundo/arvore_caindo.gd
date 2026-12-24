extends Node3D
class_name ArvoreCaindo
# Só o enfeite da queda: a árvore de verdade já saiu do mundo e a madeira já está no chão.

const CAI_S := 1.15
const DEITADA_S := 0.6
const PONTA := 2.6       # a que distância do pé a copa encosta
const GROSSURA := 0.45   # do tronco e da copa, pra não afundar no chão
const QUICA := 0.07

static func tombar(arvore: ObjetoMundo, pra_onde: Vector3, mundo: Mundo) -> void:
	var visual: Node3D = arvore.get_child(0)
	var dir := Vector3(pra_onde.x, 0, pra_onde.z).normalized() if pra_onde != Vector3.ZERO else Vector3.FORWARD
	var queda := ArvoreCaindo.new()
	queda.position = arvore.position
	arvore.remove_child(visual)
	queda.add_child(visual)
	arvore.get_parent().add_child(queda)
	queda._cair(dir, mundo)

func _cair(dir: Vector3, mundo: Mundo) -> void:
	var ponta := position + dir * PONTA
	var chao := float(mundo.altura(floori(ponta.x), floori(ponta.z))) if mundo != null else position.y
	# no plano ou no barranco deita toda; virada pro morro, para encostada nele
	var deita := maxf(PI / 2 - atan2(maxf(chao - position.y, 0.0) + GROSSURA, PONTA), 0.5)
	var eixo := Vector3.UP.cross(dir)
	var girar := func(quanto: float) -> void: basis = Basis(eixo, quanto)
	Sons.tocar("arvore_cai", position + Vector3.UP * 2.0)
	var t := create_tween()
	t.tween_method(girar, 0.0, deita, CAI_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		var bateu := position + basis.y * PONTA
		Sons.tocar("arvore_bate", bateu)
		Lascas.do_objeto(get_parent(), "arvore", bateu, Vector3.UP, true))
	t.tween_method(girar, deita, deita - QUICA, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(girar, deita - QUICA, deita, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(DEITADA_S)
	t.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
