extends Node
class_name GenteNaIlha
# O que se diz de quem entra, sai ou para de responder, com a ilha aberta.

func _ready() -> void:
	Junto.montou.connect(func(id: int) -> void: _diz("%s entrou na ilha" % _nome(id)))
	Junto.saiu.connect(func(_id: int, motivo: String) -> void: _diz(motivo))
	Junto.calou.connect(func(id: int, sim: bool) -> void: _diz(("Esperando %s..." if sim else "%s voltou") % _nome(id)))
	if not Jogo.mando:
		_diz("Ilha de %s. Por enquanto é só passeio: o que mudarem nela agora, você vê quando entrar de novo" % _nome(1))

static func _nome(id: int) -> String:
	return Junto.gente.get(id, {}).get("nome", "Seu amigo")

static func _diz(texto: String) -> void:
	Eventos.aviso.emit(texto)
