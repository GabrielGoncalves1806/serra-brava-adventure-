extends Node
class_name CorposNaRede
# Cada um manda onde o seu corpo está e o que faz, umas 15 vezes por segundo; daqui saem os bonecos dos outros. Quem hospeda repassa a uns o que veio dos outros.
# Mora em Junto.corpos: o mesmo lugar nos dois jogos.

signal mudou                  # apareceu ou sumiu um boneco

const CADA_MS := 66

var palco: Principal          # a ilha em que se anda, com tudo de pé; null = nenhuma
var amigos := {}              # id -> Amigo
var _roupas := {}             # id -> o último vestido_de que chegou, que pode vir antes do boneco
var _minha := {}
var _manda_em := 0

func subir(p: Principal) -> void:
	palco = p
	_minha = {}

func descer() -> void:
	palco = null
	for id: int in amigos.keys():
		tirar(id)
	_roupas.clear()

func tirar(id: int) -> void:
	_roupas.erase(id)
	if amigos.has(id):
		if is_instance_valid(amigos[id]):
			Jogo.pessoas.erase(amigos[id])
			amigos[id].queue_free()
		amigos.erase(id)
		mudou.emit()

# Alguém novo montou a ilha: ele ainda não sabe o que os outros vestem.
func contar_roupas(id: int) -> void:
	_minha = {}
	for outro: int in _roupas:
		if outro != id:
			_vestiu.rpc_id(id, outro, _roupas[outro])

# Quem chama é o Junto, a cada quadro, com mais alguém na ilha.
func passar(agora: int) -> void:
	if palco == null or not is_instance_valid(Jogo.jogador) or agora < _manda_em:
		return
	_manda_em = agora + CADA_MS
	contar_o_que_visto()
	var d := Amigo.retratar(Jogo.jogador)
	_por_todos(func(pra: int) -> void: _corpo.rpc_id(pra, Junto.eu(), d))

# O que visto e seguro, se mudou desde a última vez.
func contar_o_que_visto() -> void:
	var veste := Amigo.vestido_de(Jogo.jogador)
	if veste != _minha:
		_minha = veste
		_por_todos(func(pra: int) -> void: _vestiu.rpc_id(pra, Junto.eu(), veste))

# Visitando, só se fala com quem hospeda.
func _por_todos(manda: Callable, menos := 0) -> void:
	for pra: int in ([1] if Junto.visitando() else Junto.gente.keys()):
		if pra != Junto.eu() and pra != menos:
			manda.call(pra)

# Hospedando: a ilha dele está de pé, e ele diz onde está por aqui, com garantia de chegada. As posições de depois podem se perder, e o que ele pedir logo em seguida já acha o boneco.
func nascer(id: int, d: Dictionary) -> void:
	var a := _amigo(id)
	if a != null:
		a.chegou(d)

# De quem é este corpo: o que veio de um visitante é dele, diga ele o que disser.
func _de_quem(id: int) -> int:
	return multiplayer.get_remote_sender_id() if Junto.estado == Junto.Estado.HOSPEDA else id

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _corpo(id: int, d: Dictionary) -> void:
	id = _de_quem(id)
	if not Junto.gente.has(id) or id == Junto.eu():
		return
	Junto.ouvi(multiplayer.get_remote_sender_id())
	if Junto.estado == Junto.Estado.HOSPEDA:
		_por_todos(func(pra: int) -> void: _corpo.rpc_id(pra, id, d), id)
	var a := _amigo(id)
	if a != null:
		a.chegou(d)

@rpc("any_peer", "call_remote", "reliable", 0)
func _vestiu(id: int, d: Dictionary) -> void:
	id = _de_quem(id)
	if not Junto.gente.has(id) or id == Junto.eu():
		return
	_roupas[id] = d
	if amigos.has(id):
		amigos[id].vestir_como(d)
	if Junto.estado == Junto.Estado.HOSPEDA:
		contar_roupa_de(id)

# Hospedando: o que esta pessoa veste, pros outros visitantes. Quem diz é a mochila de verdade, e não ela.
func contar_roupa_de(id: int) -> void:
	if not amigos.has(id):
		return
	_roupas[id] = Amigo.vestido_de(amigos[id])
	_por_todos(func(pra: int) -> void: _vestiu.rpc_id(pra, id, _roupas[id]), id)

# O boneco dele, que nasce no primeiro pacote.
func _amigo(id: int) -> Amigo:
	if palco == null:
		return null
	if not amigos.has(id):
		var a := Amigo.new()
		a.id = id
		a.nome = Junto.gente[id]["nome"]
		if Junto.estado == Junto.Estado.HOSPEDA:
			a.inventario = Junto.mochilas.de(id)
			a.verdadeira = true
		a.montar(Jogo.mundo)
		palco.add_child(a)
		amigos[id] = a
		Jogo.pessoas.append(a)
		mudou.emit()
		if _roupas.has(id):
			a.vestir_como(_roupas[id])
		if a.verdadeira:
			a.revestir()
			contar_roupa_de(id)
	return amigos[id]
