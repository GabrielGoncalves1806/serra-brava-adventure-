extends RefCounted
class_name Fila
# Segurar o botão de colocar põe em fila: o primeiro bloco vai onde se mira, e os outros seguem dele em linha reta, até onde a mira for.
# O rumo é o primeiro pra onde a mira sai do bloco: pro lado, pra frente ou pra cima. Soltou, acabou.

const ENTRE := 0.1    # s entre um e outro
const PERTO := 0.95   # m que a mira pode passar longe da linha
const LONGE := 9.0    # m até onde a mira ainda diz pra frente; daí em diante ela está olhando por cima, e é pra subir
const RETOMA := 27    # passos da física, quase meio segundo, pra seguir do último bloco no toque duplo do dedo
const SEIS := [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD]

var ativa := false
var _j: Jogador
var _ultimo := Vector3i.ZERO
var _mirado := Vector3i.ZERO  # de onde a mira parte: ele mesmo ou, na telha posta em cima de outra, a de baixo
var _rumo := Vector3i.ZERO
var _jeito := 0       # todos entram do jeito do primeiro
var _item := &""
var _posto_em := -1000

func _init(dono: Jogador) -> void:
	_j = dono

func comecar(item: StringName, onde: Vector3i, jeito: int, mirado: Vector3i) -> void:
	ativa = true
	_item = item
	_ultimo = onde
	_mirado = mirado
	_jeito = jeito
	_rumo = Vector3i.ZERO
	_posto_em = Engine.get_physics_frames()

func parar() -> void:
	ativa = false

# O dedo voltou logo depois de pôr um: segue dele, em vez de pôr outro em cima.
func retomar() -> bool:
	if _item == &"" or _item != _j.mao() or Engine.get_physics_frames() - _posto_em > RETOMA:
		return false
	ativa = true
	_rumo = Vector3i.ZERO
	return true

# Pra onde vai o próximo, a partir do último. ZERO = a mira ainda está em cima dele.
func rumo() -> Vector3i:
	for c: Vector3i in [_mirado, _ultimo]:
		if AABB(Vector3(c), Vector3.ONE).intersects_ray(_j.raio["origem"], _j.raio["dir"]) != null:
			return Vector3i.ZERO
	var melhor := Vector3i.ZERO
	var nota := INF
	for d: Vector3i in SEIS if _rumo == Vector3i.ZERO else [_rumo]:
		var longe := minf(_ate(d, _mirado), _ate(d, _ultimo))
		var vale := longe - (0.5 if d.y == 0 else 0.0)  # por cima do bloco se vê o chão atrás dele: é pra frente, e não pra cima
		if longe < PERTO and vale < nota:
			nota = vale
			melhor = d
	return melhor

# A que distância a mira passa da linha que sai de `de` pra d. INF = ela não foi pra esse lado.
func _ate(d: Vector3i, de: Vector3i) -> float:
	var olha: Vector3 = _j.raio["dir"]
	var linha := Vector3(d)
	var b := olha.dot(linha)
	if absf(b) > 0.998:  # olhando pela linha, não dá pra dizer até onde
		return INF
	var centro := Vector3(de) + Vector3.ONE * 0.5
	var falta := centro - (_j.raio["origem"] as Vector3)
	var no_raio := (falta.dot(olha) - b * falta.dot(linha)) / (1.0 - b * b)
	var na_linha := (b * falta.dot(olha) - falta.dot(linha)) / (1.0 - b * b)
	if no_raio <= 0.0 or no_raio > LONGE and d.y == 0 or na_linha < 0.55:
		return INF
	return ((_j.raio["origem"] as Vector3) + olha * no_raio).distance_to(centro + linha * na_linha)

# Onde o próximo vai ficar, pra sombra: {p, bloco} ou {}.
func proximo() -> Dictionary:
	var d := rumo()
	return _j.acoes.destino(_ultimo, d, _item, _jeito, true) if d != Vector3i.ZERO and _j.mao() == _item else {}

# Põe mais um, se a mira já foi adiante. "" também quando não tem o que pôr.
func passo() -> String:
	if _j.mao() != _item:
		parar()
		return ""
	var d := rumo()
	if d == Vector3i.ZERO:
		return ""
	var tinha := _j.inventario.contar(_item)
	var problema := _j.acoes.por_na_fila(_ultimo, d, _item, _jeito, _j)
	if _j.inventario.contar(_item) < tinha:
		if _rumo == d and Jogo.progressao != null:
			Jogo.progressao.marcar("dica:fila")  # três seguidos: aprendeu
		_rumo = d
		_ultimo += d
		_mirado += d
		_posto_em = Engine.get_physics_frames()
	return problema if problema == "Longe demais" else ""  # bateu em parede ou em gente: a fila só espera
