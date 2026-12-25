extends RefCounted
class_name PertoPrimeiro
# Fila de chunks por montar. Sai sempre o mais perto de quem joga.

const LADO := Mundo.TAM.x / Mundo.CHUNK
const PERTO := 44.0        # isto é montado antes do jogo começar
const NENHUM := Vector2i(-1, -1)

var falta: Dictionary = {}  # Vector2i do chunk -> true

func encher() -> void:
	for x in LADO:
		for z in LADO:
			falta[Vector2i(x, z)] = true

# Tira da fila e devolve, ou NENHUM se não sobrou chunk a menos de `ate` metros.
func proximo(ate := INF) -> Vector2i:
	var de := _de_onde()
	var melhor := NENHUM
	var menor := ate * ate
	for c: Vector2i in falta:
		var d := (Vector2(c * Mundo.CHUNK) + Vector2.ONE * Mundo.CHUNK / 2.0).distance_squared_to(de)
		if d < menor:
			menor = d
			melhor = c
	falta.erase(melhor)
	return melhor

static func _de_onde() -> Vector2:
	var j := Jogo.jogador
	if is_instance_valid(j) and j.corpo != null:
		return Vector2(j.corpo.position.x, j.corpo.position.z)
	return Vector2(Mundo.MEIO, Mundo.MEIO)
