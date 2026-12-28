extends Node
class_name MochilasNaRede
# A mochila de verdade de quem visita fica com quem hospeda. Quem visita mexe na dele na hora e pede o mesmo aqui; depois de cada pedido ela volta inteira, e as duas acabam iguais.
# Mora em Junto.mochilas: o mesmo lugar nos dois jogos.

const OLHA_MS := 100   # de quanto em quanto se vê se ela mudou sem ele pedir

var vista := 0         # visitando: até que pedido vai a última que chegou
var _dela := {}        # número da pessoa -> Inventario. Cair e voltar acha a mesma, até a ilha fechar
var _deve := {}        # id de quem pediu alguma coisa: a resposta leva a mochila
var _mandei := {}      # id -> o último retrato que foi
var _olha_em := 0

func esquecer() -> void:
	for d: Dictionary in [_dela, _deve, _mandei]:
		d.clear()
	vista = 0

# A mochila desta pessoa. A emprestada só nasce na primeira vez.
func de(id: int) -> Inventario:
	var numero: String = Junto.gente[id]["numero"]
	if not _dela.has(numero):
		_dela[numero] = Visita.emprestada()
	return _dela[numero]

func deve(id: int) -> void:
	_deve[id] = true

# Foi embora ou caiu: o que estava no mouse é dele, e volta pra mochila. Sem lugar, fica guardado no mouse.
func saiu(id: int) -> void:
	_deve.erase(id)
	_mandei.erase(id)
	var sobra := de(id).devolver_preso()
	if not sobra.is_empty():
		de(id).preso = sobra

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if Junto.estado != Junto.Estado.HOSPEDA or _deve.is_empty() and agora < _olha_em:
		return
	var todos := agora >= _olha_em
	if todos:
		_olha_em = agora + OLHA_MS
	for id: int in Junto.corpos.amigos:
		if not todos and not _deve.has(id):
			continue
		var agora_tem := retratar(de(id))
		var mudou: bool = agora_tem != _mandei.get(id, [])
		if mudou:
			_mandei[id] = agora_tem
			Junto.corpos.amigos[id].revestir()
			Junto.corpos.contar_roupa_de(id)
		if mudou or _deve.has(id):
			_deve.erase(id)
			_sua.rpc_id(id, Junto.pedidos.atendido(id), agora_tem)

# n = o último pedido dele que já está nesta conta. Com outro no ar, ela é velha: a que vem atrás é que vale.
@rpc("authority", "call_remote", "reliable", 0)
func _sua(n: int, tem: Array) -> void:
	vista = n
	if n != Junto.pedidos.ultimo or not is_instance_valid(Jogo.jogador) or tem == retratar(Jogo.jogador.inventario):
		return
	por(Jogo.jogador.inventario, tem)

# Todos os lugares, e no fim o que está no mouse.
static func retratar(mochila: Inventario) -> Array:
	return Inventario._gravar(mochila.slots + [mochila.preso])

static func por(mochila: Inventario, tem: Array) -> void:
	if tem.size() != mochila.slots.size() + 1 or not tem.all(func(s: Variant) -> bool:
			return s == null or s is Array and s.size() == 2 and s[0] is String and s[1] is int and s[1] > 0 and not Dados.item(StringName(s[0])).is_empty()):
		return
	var novos := tem.map(func(s: Variant) -> Variant: return null if s == null else {"id": StringName(s[0]), "n": s[1]})
	mochila.preso = novos.pop_back()
	mochila.slots.assign(novos)
	mochila.avisar()
