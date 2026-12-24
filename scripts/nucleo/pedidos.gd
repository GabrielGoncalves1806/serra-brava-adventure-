extends RefCounted
class_name Pedidos

# No solo o pedido é atendido na hora. A validação fica no mesmo lugar.
static func aplicar(pedido: Dictionary, executar: Callable) -> String:
	var quem: Variant = pedido.get("quem")
	if not is_instance_valid(quem) or not quem is Jogador or quem.corpo == null:
		return "Jogador inválido"
	if pedido.get("tipo") not in [&"quebrar", &"colocar"]:
		return "Pedido inválido"
	if typeof(pedido.get("celula")) != TYPE_VECTOR3I or typeof(pedido.get("face")) != TYPE_VECTOR3I:
		return "Pedido inválido"
	if typeof(pedido.get("item")) != TYPE_STRING_NAME or pedido["item"] != quem.mao():
		return "Item errado"
	var celula: Vector3i = pedido["celula"]
	var face: Vector3i = pedido["face"]
	if not Mundo.dentro(celula) or absi(face.x) + absi(face.y) + absi(face.z) != 1:
		return "Pedido inválido"
	var centro := Vector3(celula) + Vector3.ONE * 0.5
	var origem: Vector3 = quem.corpo.position + Vector3.UP
	if origem.distance_to(centro) > Jogador.ALCANCE:
		return "Longe demais"
	if pedido["tipo"] == &"colocar":
		var destino := celula + face
		if not Mundo.dentro(destino):
			return "Longe demais"
	return String(executar.call(pedido))
