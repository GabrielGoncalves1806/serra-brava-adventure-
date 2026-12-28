extends Node
class_name ContaNaRede
# O que aconteceu, contado a quem deve. Aviso, som de pegar e página vão pra quem fez, em que aparelho for; som e lasca com lugar no mundo, pra quem visita e está perto.
# Mora em Junto.conta: o mesmo lugar nos dois jogos.

const PERTO := 40.0    # m
# O que quem visita não ouve sozinho. Passo, bicho e o resto têm o seu dono.
const SONS := ["golpe_pedra", "golpe_metal", "golpe_madeira", "golpe_terra", "golpe_folha", "quebra_folha", "quebra_pedra", "quebra_madeira", "quebra_terra", "racha", "resvala", "colocar", "estica", "passo_grama", "selo"]

signal veio(o_que: String)   # visitando: contaram alguma coisa

var atendendo: Amigo = null  # hospedando: de quem é o pedido que se atende agora
var _ja_sentiu := false      # e ele já ouviu e viu isto no aparelho dele

func comecou(quem: Amigo, ja_sentiu: bool) -> void:
	atendendo = quem
	_ja_sentiu = ja_sentiu

func acabou() -> void:
	atendendo = null
	_ja_sentiu = false

# ---- pra quem fez. quem = null é quem joga aqui

func aviso(quem: Pessoa, texto: String) -> void:
	if quem is Amigo:
		if (quem as Amigo).id != 0:
			_aviso.rpc_id((quem as Amigo).id, texto)
	elif quem == null or quem == Jogo.jogador:
		Eventos.aviso.emit(texto)

func som_pra(quem: Pessoa, nome: String) -> void:
	if quem is Amigo:
		if (quem as Amigo).id != 0:
			_som.rpc_id((quem as Amigo).id, nome, Vector3.INF, 1.0)
	elif quem == null or quem == Jogo.jogador:
		Sons.tocar(nome)

# Quem lê é quem pegou; a página achada conta pra ilha.
func pagina(quem: Pessoa, n: int) -> void:
	if quem is Amigo:
		Jogo.progressao.marcar("pagina:%d" % n)
		if (quem as Amigo).id != 0:
			_pagina.rpc_id((quem as Amigo).id, n)
	elif quem == null or quem == Jogo.jogador:
		Eventos.pagina_lida.emit(n)

# ---- pra quem está perto. Quem chama são Sons e Lascas, só com amigo na ilha

func som(nome: String, onde: Vector3, tom: float) -> void:
	if nome in SONS:
		for id: int in _quem_ouve(onde):
			_som.rpc_id(id, nome, onde, tom)

func lasca(qual: StringName, o_que: Variant, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	for id: int in _quem_ouve(onde):
		_lasca.rpc_id(id, qual, o_que, onde, pra_onde, quebrou)

func _quem_ouve(onde: Vector3) -> Array:
	return Junto.corpos.amigos.values().filter(func(a: Amigo) -> bool:
		return a.id != 0 and a.corpo.position.distance_to(onde) <= PERTO and not (a == atendendo and _ja_sentiu)).map(func(a: Amigo) -> int: return a.id)

@rpc("authority", "call_remote", "reliable", 0)
func _aviso(texto: String) -> void:
	veio.emit("aviso")
	Eventos.aviso.emit(texto)

@rpc("authority", "call_remote", "reliable", 0)
func _pagina(n: int) -> void:
	if n >= 1 and n <= Dados.diario().size():
		veio.emit("pagina")
		Eventos.pagina_lida.emit(n)

@rpc("authority", "call_remote", "unreliable", 1)
func _som(nome: String, onde: Vector3, tom: float) -> void:
	if Sons.LISTA.has(nome) and Jogo.jogador != null:
		veio.emit(nome)
		Sons.tocar(nome, onde, clampf(tom, 0.25, 4.0))

@rpc("authority", "call_remote", "unreliable", 1)
func _lasca(qual: StringName, o_que: Variant, onde: Vector3, pra_onde: Vector3, quebrou: bool) -> void:
	var pai: Node = Junto.corpos.palco
	veio.emit("lasca")
	if qual == &"bloco" and o_que is int and o_que >= 0 and o_que < 256:
		Lascas.do_bloco(pai, o_que, onde, pra_onde, quebrou)
	elif qual == &"objeto" and o_que is String:
		Lascas.do_objeto(pai, o_que, onde, pra_onde, quebrou)
	elif qual == &"faisca":
		Lascas.faisca(pai, onde, pra_onde)
