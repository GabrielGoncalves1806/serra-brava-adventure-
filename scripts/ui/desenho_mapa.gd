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

# Pra onde ele olha, com o norte em cima. Na visão de cima a câmera não diz: vale o boneco.
static func frente(j: Jogador) -> Vector2:
	var pra := j.boneco.basis.z if j.camera_rig.modo == CameraRig.Modo.CIMA else Basis(Vector3.UP, j.camera_rig._yaw) * Vector3.FORWARD
	return Vector2(pra.x, pra.z).normalized()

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

# Quem joga, virado pra onde olha.
static func seta(em: CanvasItem, onde: Vector2, pra: Vector2, tamanho: float) -> void:
	var lado := pra.orthogonal()
	for par: Array in [[tamanho + 3.0, Color("#2a1408")], [tamanho, Color("#fff4dc")]]:
		var t: float = par[0]
		em.draw_colored_polygon(PackedVector2Array([onde + pra * t, onde - pra * t * 0.7 + lado * t * 0.72, onde - pra * t * 0.25, onde - pra * t * 0.7 - lado * t * 0.72]), par[1])
