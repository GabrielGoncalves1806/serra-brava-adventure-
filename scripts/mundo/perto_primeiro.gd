extends RefCounted
class_name PertoPrimeiro
# Fila de pedaços por montar. Sai sempre o mais perto de quem joga.

const PERTO := 44.0        # isto é montado antes do jogo começar
const ALEM := 16.0         # m montados além do que se enxerga
const SOBRA := 40.0        # e mais isto antes de soltar: quem anda pra lá e pra cá não refaz tudo
const PASSO := 4.0         # só procura de novo quando alguém anda isto
const NENHUM := Vector2i(-99999, -99999)

var falta: Dictionary = {}  # Vector2i do pedaço -> true. Pra pôr, use pedir()
var _nada_em := []          # de onde e até onde a última procura não achou nada

func encher(quais: Array) -> void:
	for c: Vector2i in quais:
		falta[c] = true
	_nada_em = []

func pedir(c: Vector2i) -> void:
	falta[c] = true
	_nada_em = []

# Tira da fila e devolve, ou NENHUM se não sobrou pedaço a menos de `ate` metros.
func proximo(ate := INF) -> Vector2i:
	if falta.is_empty():
		return NENHUM
	var gente := de_onde()
	var daqui := [ate] + gente.map(func(p: Vector2) -> Vector2: return (p / PASSO).floor())
	if daqui == _nada_em:
		return NENHUM
	var melhor := NENHUM
	var menor := ate
	for c: Vector2i in _candidatos(gente, ate):
		var d := longe(c, gente)
		if d < menor:
			menor = d
			melhor = c
	if melhor == NENHUM:
		_nada_em = daqui
	falta.erase(melhor)
	return melhor

# Já saiu tudo que está a menos de `ate` metros?
func nada_a_menos_de(ate: float) -> bool:
	var gente := de_onde()
	return not _candidatos(gente, ate).any(func(c: Vector2i) -> bool: return longe(c, gente) < ate)

func _candidatos(gente: Array[Vector2], ate: float) -> Array:
	var raio := 0 if ate == INF else ceili(ate / Mundo.CHUNK)
	if raio == 0 or falta.size() < 4 * raio * raio:
		return falta.keys()
	var lista := []
	for p in gente:
		var meio := Mundo.pedaco(floori(p.x), floori(p.y))
		for x in range(meio.x - raio, meio.x + raio + 1):
			for z in range(meio.y - raio, meio.y + raio + 1):
				if falta.has(Vector2i(x, z)):
					lista.append(Vector2i(x, z))
	return lista

# Metros do meio do pedaço até quem está mais perto.
static func longe(c: Vector2i, gente: Array[Vector2]) -> float:
	var meio := Vector2(c * Mundo.CHUNK) + Vector2.ONE * Mundo.CHUNK / 2.0
	var menor := INF
	for p in gente:
		menor = minf(menor, meio.distance_to(p))
	return menor

# Dos montados, os que já ficaram longe demais de todo mundo.
static func de_sobra(montados: Array, ate: float) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	if ate == INF:
		return lista
	var gente := de_onde()
	for c: Vector2i in montados:
		if longe(c, gente) > ate + SOBRA:
			lista.append(c)
	return lista

static func de_onde() -> Array[Vector2]:
	var gente: Array[Vector2] = []
	for quem: Variant in [Jogo.jogador] + Jogo.pessoas:
		if is_instance_valid(quem) and quem.corpo != null:
			var p := Vector2(quem.corpo.position.x, quem.corpo.position.z)
			if not gente.has(p):
				gente.append(p)
	if gente.is_empty():
		gente.append(Vector2.ONE * Mundo.MEIO)
	return gente
