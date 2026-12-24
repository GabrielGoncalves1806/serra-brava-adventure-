extends AudioStreamPlayer
class_name Musica
# Toca uma, fica um bom tempo quieta, toca outra. Não para na pausa.

const DE_DIA := ["dia_1", "dia_2"]
const DE_NOITE := ["noite_1"]
const PRIMEIRA_S := 12.0
const SILENCIO_S := Vector2(50, 130)

var _falta := PRIMEIRA_S
var _ultima := ""

func _ready() -> void:
	bus = &"Musica"
	volume_db = -7.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	finished.connect(func() -> void: _falta = randf_range(SILENCIO_S.x, SILENCIO_S.y))

func _process(dt: float) -> void:
	if playing:
		return
	_falta -= dt
	if _falta <= 0:
		_ultima = _escolher()
		stream = load("res://assets/musica/%s.ogg" % _ultima)
		play()

# A do período, sem repetir a que acabou de tocar quando tem outra.
func _escolher() -> String:
	var lista: Array = DE_NOITE if Relogio.e_noite() else DE_DIA
	var outras := lista.filter(func(m: String) -> bool: return m != _ultima)
	return (outras if not outras.is_empty() else lista).pick_random()
