extends Node3D
class_name Barcos
# Todos os barcos do mundo. Cada um fica onde parou.

const ITEM := &"barco"
const POE_ATE := 4.5       # m, no chão: até onde se põe na água
const ENTRA_DE := 5.0      # e de onde se pula pra dentro: sempre dá pra entrar no que se acabou de pôr
const BARRANCO := 7.5      # m: a costa da ilha de casa quase toda é barranco de 3 a 5 blocos
const FAZ_ONDA := 60.0     # m: mais longe que isto nem balança

var lista: Array[Barco] = []
var _mundo: Mundo

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")

func por(onde: Vector2, giro: float) -> Barco:
	var b := Barco.new()
	b.montar(_mundo, onde, giro)
	lista.append(b)
	add_child(b)
	return b

# Do barranco também se pula pra dentro dele.
static func alcanca(quem: Pessoa, b: Barco) -> bool:
	return quem.barco == b if quem is Jogador and quem.barco != null else Fauna._distancia(b.position, quem.corpo.position) < ENTRA_DE and absf(b.position.y - quem.corpo.position.y) < BARRANCO

# Quem mira passa pelo barco antes de chegar em `coisa`?
static func na_frente(b: Barco, raio: Dictionary, coisa: Vector3) -> bool:
	var ponto: Variant = b.caixa().intersects_ray(raio["origem"], raio["dir"])
	return ponto != null and (raio["origem"] as Vector3).distance_to(ponto) < (raio["origem"] as Vector3).distance_to(coisa)

# O vazio mais perto da mão, ou null.
func perto(quem: Pessoa) -> Barco:
	var melhor: Barco = null
	for b in lista:
		if b.piloto == null and alcanca(quem, b) and (melhor == null or Fauna._distancia(b.position, quem.corpo.position) < Fauna._distancia(melhor.position, quem.corpo.position)):
			melhor = b
	return melhor

# Põe na água o que está na mão: onde se mira ou, se não der, o lugar mais perto pra frente.
func lancar(quem: Jogador) -> String:
	var onde := _na_mira(quem)
	if onde == Vector2.INF:
		onde = _na_frente(quem)
	if onde == Vector2.INF:
		return "O barco vai na água. Chegue na beira do mar ou de um rio"
	if not quem.inventario.remover(ITEM, 1):
		return ""
	var fora := onde - Vector2(quem.corpo.position.x, quem.corpo.position.z)
	por(onde, atan2(fora.x, fora.y))  # com a proa pra longe de quem pôs
	Sons.tocar("colocar", Vector3(onde.x, Barco.TONA, onde.y))
	Sons.tocar("passo_agua", Vector3(onde.x, Barco.TONA, onde.y))
	return ""

func _cabe(p: Vector2, quem: Jogador) -> bool:
	var a_pe := Vector2(quem.corpo.position.x, quem.corpo.position.z)
	return p.distance_to(a_pe) > Barco.RAIO + 0.3 and Barco.cabe(_mundo, p) and not lista.any(func(b: Barco) -> bool: return Vector2(b.position.x, b.position.z).distance_to(p) < 2.6)

func _na_mira(quem: Jogador) -> Vector2:
	var origem: Vector3 = quem.raio["origem"]
	var dir: Vector3 = quem.raio["dir"]
	if dir.y > -0.02 or origem.y < Barco.TONA:
		return Vector2.INF
	var p := origem + dir * ((origem.y - Barco.TONA) / -dir.y)
	var onde := Vector2(p.x, p.z)
	return onde if Fauna._distancia(p, quem.corpo.position) < POE_ATE and origem.y - Barco.TONA < BARRANCO + 2.0 and _cabe(onde, quem) else Vector2.INF

func _na_frente(quem: Jogador) -> Vector2:
	var frente := quem.camera_rig.direcao(Vector2(0, -1))
	if absf(quem.corpo.position.y - Barco.TONA) > BARRANCO:
		return Vector2.INF
	for longe in range(3, int(POE_ATE * 2.0) + 1):
		for vira: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05]:
			var d := frente.rotated(Vector3.UP, vira) * longe * 0.5
			var onde := Vector2(quem.corpo.position.x + d.x, quem.corpo.position.z + d.z)
			if _cabe(onde, quem):
				return onde
	return Vector2.INF

func id_save() -> StringName:
	return &"barcos"

func salvar() -> Dictionary:
	var a_bordo := -1
	for i in lista.size():
		if lista[i].piloto == Jogo.jogador and Jogo.jogador != null:
			a_bordo = i
	return {"lista": lista.map(func(b: Barco) -> Array: return [b.position.x, b.position.z, b.giro]), "a_bordo": a_bordo}

func carregar(d: Dictionary) -> void:
	for b in lista:
		if b.piloto != null:
			b.piloto.desembarcar(b.piloto.corpo.position)
		b.queue_free()
	lista.clear()
	for b: Array in d.get("lista", []):
		por(Vector2(b[0], b[1]), b[2])
	var a_bordo := int(d.get("a_bordo", -1))
	if a_bordo >= 0 and a_bordo < lista.size() and Jogo.jogador != null:
		Jogo.jogador.embarcar(lista[a_bordo])
