extends Node
class_name PedidosNaRede
# O que quem visita quer fazer, indo pra quem hospeda, e a resposta voltando. Quem atende é o mesmo Pedidos de quem joga sozinho.
# Mora em Junto.pedidos: o mesmo lugar nos dois jogos.

const CHEGANDO := "Você ainda está chegando na ilha. Tente de novo"

signal respondeu(n: int, motivo: String)   # visitando: o pedido n foi atendido ("") ou não

var ultimo := 0        # o número do último que mandei
var respondido := 0    # e o do último que teve resposta
var _ja := {}          # hospedando: id -> o último que atendi. Repetido não vale duas vezes

# Hospedando: o último pedido desta pessoa que já teve resposta.
func atendido(id: int) -> int:
	return _ja.get(id, 0)

func esquecer() -> void:
	_ja.clear()
	respondido = 0
	ultimo = 0  # quem volta é outro pra quem hospeda, e conta do começo

# "" = foi pedido. O motivo, se houver, vem depois, num aviso.
func mandar(pedido: Dictionary, executar: Callable) -> String:
	if not Junto.visitando():
		return Pedidos.SO_PASSEIO
	var d := Traducao.pra_rede(pedido)
	if d.is_empty():
		return Pedidos.SO_PASSEIO
	Junto.corpos.contar_o_que_visto()  # trocou de mão e clicou: ele precisa saber da troca antes
	if pedido["tipo"] in Pedidos.NA_HORA:
		var problema := Pedidos.atender(pedido, executar)
		if problema != "":
			return problema
	ultimo += 1
	_peco.rpc_id(1, ultimo, d)
	return ""

@rpc("any_peer", "call_remote", "reliable", 0)
func _peco(n: int, d: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if Junto.estado != Junto.Estado.HOSPEDA or not Junto.gente.has(id) or n <= int(_ja.get(id, 0)):
		return
	Junto.mochilas.deve(id)
	_ja[id] = n  # todo número novo conta e tem resposta, até o recusado: é por ele que se sabe se ainda há pedido no ar
	_respondo.rpc_id(id, n, atender(d, Junto.corpos.amigos[id]) if Junto.corpos.amigos.has(id) else CHEGANDO)  # antes de a ilha dele ficar de pé

func atender(d: Dictionary, quem: Amigo) -> String:
	var pedido := Traducao.da_rede(d, quem)
	if pedido.is_empty():
		return "Pedido inválido"
	var faz := Pedidos.quem_faz(pedido, quem)
	return Pedidos.aplicar(pedido, faz) if faz.is_valid() else Pedidos.SO_PASSEIO

@rpc("authority", "call_remote", "reliable", 0)
func _respondo(n: int, motivo: String) -> void:
	respondido = n
	if motivo != "":
		Eventos.aviso.emit(motivo)
	respondeu.emit(n, motivo)
