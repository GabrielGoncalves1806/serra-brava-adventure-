extends Node
class_name MochilasNaRede
# A mochila de verdade de quem visita fica com quem hospeda. Quem visita mexe na dele na hora e pede o mesmo aqui; depois de cada pedido ela volta inteira, e as duas acabam iguais.
# Ela e o resto que é dele se guardam em Jogo.visitantes, na partida. Mora em Junto.mochilas: o mesmo lugar nos dois jogos.

const CONTA_MS := 3000 # e quem visita diz como está a fome, o frio e o resto que só ele sabe
const OLHA_MS := 100   # de quanto em quanto se vê se ela mudou sem ele pedir

var vista := 0         # visitando: até que pedido vai a última que chegou
var _deve := {}        # id de quem pediu alguma coisa: a resposta leva a mochila
var _mandei := {}      # id -> o último retrato que foi
var _olha_em := 0
var _conto_em := 0

func esquecer() -> void:
	for d: Dictionary in [_deve, _mandei]:
		d.clear()
	vista = 0
	_conto_em = 0

# A mochila desta pessoa. A emprestada só nasce na primeira vez: cair e voltar acha a mesma.
func de(id: int) -> Inventario:
	return Jogo.visitantes.de(Junto.gente[id]["numero"])["mochila"]

func deve(id: int) -> void:
	_deve[id] = true

# Foi embora ou caiu: o que estava no mouse é dele, e volta pra mochila. Sem lugar, fica guardado no mouse.
func saiu(id: int) -> void:
	_deve.erase(id)
	_mandei.erase(id)
	if Jogo.visitantes == null:
		return
	Jogo.visitantes.olhar_pra(id)
	var sobra := de(id).devolver_preso()
	if not sobra.is_empty():
		de(id).preso = sobra

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if Junto.visitando() and agora >= _conto_em and Junto.corpos.palco != null:
		_conto_em = agora + CONTA_MS
		_estou.rpc_id(1, {"status": Jogo.jogador.status.salvar(), "estamina": Jogo.jogador.estamina, "sono": Jogo.sono.salvar(), "jornada": Jogo.progressao.da_pessoa()})
	if Jogo.visitantes == null or Junto.estado != Junto.Estado.HOSPEDA or _deve.is_empty() and agora < _olha_em:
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
			if Jogo.descobertas != null:
				Jogo.descobertas.olhar(de(id), Visita.PASSEIO + [Visita.CASACO])
			Junto.corpos.amigos[id].revestir()
			Junto.corpos.contar_roupa_de(id)
		if mudou or _deve.has(id):
			_deve.erase(id)
			_sua.rpc_id(id, Junto.pedidos.atendido(id), agora_tem)

@rpc("any_peer", "call_remote", "reliable", 0)
func _estou(d: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if Junto.estado == Junto.Estado.HOSPEDA and Junto.gente.has(id) and Jogo.visitantes != null:
		Jogo.visitantes.anotar(Junto.gente[id]["numero"], d)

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
