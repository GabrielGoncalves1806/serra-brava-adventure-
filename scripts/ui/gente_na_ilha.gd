extends Node
class_name GenteNaIlha
# O que se diz de quem entra, sai ou para de responder, com a ilha aberta, e a plaquinha de cada um.

var _esperando := {}  # id -> true

func _ready() -> void:
	add_child(NomeDoAmigo.new())
	Junto.montou.connect(func(id: int) -> void: _diz("%s entrou na ilha" % _nome(id)))
	Junto.saiu.connect(func(id: int, motivo: String) -> void:
		_esperando.erase(id)
		_diz(motivo))
	Junto.calou.connect(_calou)
	if not Jogo.mando:
		_diz("Ilha de %s. O que um mexe, o outro vê. Bicho, dungeon, máquina, baú e cama ainda são só de quem hospeda" % _nome(1))

# Quem ainda está montando a ilha fica uns segundos sem responder, e isso não é notícia.
func _calou(id: int, sim: bool) -> void:
	if sim and Junto.corpos.amigos.has(id):
		_esperando[id] = true
		_diz("Esperando %s..." % _nome(id))
	elif not sim and _esperando.erase(id):
		_diz("%s voltou" % _nome(id))

static func _nome(id: int) -> String:
	return Junto.gente.get(id, {}).get("nome", "Seu amigo")

static func _diz(texto: String) -> void:
	Eventos.aviso.emit(texto)
