extends Control
class_name DesenhoMapa
# As folhas do mapa na tela, norte pra cima. O minimapa e a tela do mapa usam o mesmo.

const ESCURO := Color("#17110c")  # onde ninguém andou ainda

var centro := Vector2.ONE * Mundo.MEIO  # x e z do mundo no meio do desenho
var escala := 2.0                       # pixels por metro
var _antes := []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true

func na_tela(lugar: Vector2) -> Vector2:
	return size / 2.0 + (lugar - centro) * escala

func no_mundo(ponto: Vector2) -> Vector2:
	return centro + (ponto - size / 2.0) / escala

# Só redesenha se andou, aproximou ou apareceu folha nova: pixel que muda numa folha já aparece sozinho.
func olhar(pra: Vector2, quanto: float) -> void:
	centro = pra
	escala = quanto
	var agora := [centro, escala, size, Jogo.mapa.folhas.numero]
	if agora != _antes:
		_antes = agora
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ESCURO)
	var folhas := Jogo.mapa.folhas.folhas
	var lado := FolhasDoMapa.LADO
	var de := Vector2i((no_mundo(Vector2.ZERO) / lado).floor())
	var ate := Vector2i((no_mundo(size) / lado).floor())
	for x in range(de.x, ate.x + 1):
		for z in range(de.y, ate.y + 1):
			var f: Dictionary = folhas.get(Vector2i(x, z), {})
			if f.get("textura") != null:
				draw_texture_rect(f["textura"], Rect2(na_tela(Vector2(x, z) * lado), Vector2.ONE * lado * escala), false)

# Pra onde ele olha, com o norte em cima.
static func frente(j: Jogador) -> Vector2:
	var pra := Basis(Vector3.UP, j.camera_rig._yaw) * Vector3.FORWARD
	return Vector2(pra.x, pra.z).normalized()

# Os amigos que estão na ilha: [{nome, onde: x e z do mundo, pra: pra onde olha, cor}]. Quem parou de responder fica apagado.
static func amigos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: int in Junto.corpos.amigos:
		var a: Amigo = Junto.corpos.amigos[id]
		if is_instance_valid(a) and a.visible:
			lista.append({"nome": a.nome, "onde": Vector2(a.corpo.position.x, a.corpo.position.z), "pra": frente(a), "cor": Color(DO_AMIGO, 0.45 if Junto.calado(id) else 1.0)})
	return lista

# A plaquinha de um marcador: um losango da cor dele.
static func losango(em: CanvasItem, onde: Vector2, raio: float, cor: Color) -> void:
	for par: Array in [[raio + 2.5, Color(0.08, 0.05, 0.03, cor.a)], [raio, cor]]:
		var r: float = par[0]
		em.draw_colored_polygon(PackedVector2Array([onde + Vector2(0, -r), onde + Vector2(r, 0), onde + Vector2(0, r), onde + Vector2(-r, 0)]), par[1])

# O corpo de quem desmaiou: uma mochila numa plaquinha redonda, que não se confunde com o losango.
static func mochila(em: CanvasItem, onde: Vector2, raio: float, forca := 1.0) -> void:
	em.draw_circle(onde, raio + 2.5, Color(0.08, 0.05, 0.03, forca), true, -1.0, true)
	em.draw_circle(onde, raio, Color(Caidos.COR, forca), true, -1.0, true)
	var u := raio / 10.0
	for parte: Array in [[Rect2(-5, -4, 10, 10), "#4a2d18"], [Rect2(-4, -3, 8, 8), "#9a6a3c"], [Rect2(-6, -7, 12, 4), "#3f5a2c"], [Rect2(-4, -3, 8, 3), "#c08a50"], [Rect2(-1, -1, 2, 3), "#ffe2a0"]]:
		var r: Rect2 = parte[0]
		em.draw_rect(Rect2(onde + r.position * u, r.size * u), Color(Color(parte[1] as String), forca))

# Um portal: a engrenagem com o redemoinho dentro. Desligado, sem ele.
static func portal(em: CanvasItem, onde: Vector2, raio: float, ligado: bool) -> void:
	var volta := PackedVector2Array()
	for k in 32:
		volta.append(onde + Vector2.from_angle(TAU * k / 32.0) * raio * (1.28 if k % 4 < 2 else 1.0))
	em.draw_circle(onde, raio * 1.28 + 2.0, Color(0.08, 0.05, 0.03), true, -1.0, true)
	em.draw_colored_polygon(volta, Color("#f0a440"))
	em.draw_circle(onde, raio * 0.72, Color("#25d9ae") if ligado else Color("#3a2a1c"), true, -1.0, true)
	if ligado:
		em.draw_arc(onde, raio * 0.36, 0.3, PI + 0.6, 10, Color("#0d4a45"), raio * 0.2, true)

const DO_AMIGO := Color("#8fd3ff")

# Quem joga, virado pra onde olha. O amigo é a mesma seta, azul.
static func seta(em: CanvasItem, onde: Vector2, pra: Vector2, tamanho: float, cor := Color("#fff4dc")) -> void:
	var lado := pra.orthogonal()
	for par: Array in [[tamanho + 3.0, Color("#2a1408", cor.a)], [tamanho, cor]]:
		var t: float = par[0]
		em.draw_colored_polygon(PackedVector2Array([onde + pra * t, onde - pra * t * 0.7 + lado * t * 0.72, onde - pra * t * 0.25, onde - pra * t * 0.7 - lado * t * 0.72]), par[1])
