extends Node3D
class_name Fachos
# O facho de luz de cada marcador à vista e de cada corpo de quem desmaiou, com o nome e a distância. Depois do jogador na cena: usa a câmera já no lugar.

const SOME := Vector2(7.0, 14.0)  # m: mais perto que o primeiro, nada; mais longe que o segundo, inteiro
const ALTURA := 40.0
const LARGURA := 0.5
const NO_FUNDO := 0.8             # até que pedaço da vista da câmera ele fica no lugar de verdade
const ACIMA := 0.05               # o nome sobe com a distância, pra não entrar no chão

var nomes := Control.new()
var _nos: Dictionary = {}         # id do marcador, ou da marca do corpo (negativo) -> MeshInstance3D
var _folha := QuadMesh.new()
var _na_tela: Array[Dictionary] = []  # {onde, nome, metros, cor, corpo}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var camada := CanvasLayer.new()
	camada.layer = 0  # embaixo dos botões
	nomes.set_anchors_preset(Control.PRESET_FULL_RECT)
	nomes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nomes.draw.connect(_escrever)
	camada.add_child(nomes)
	add_child(camada)
	Jogo.mapa.marcou.connect(_refazer)
	Jogo.caidos.mudou.connect(_refazer)
	_refazer()

func _todos() -> Array[Dictionary]:
	return Jogo.mapa.marcadores + Jogo.caidos.minhas()

func _cor(m: Dictionary) -> Color:
	return Mapa.CORES[m["cor"]] if m.has("cor") else Caidos.COR

func _refazer() -> void:
	for no: MeshInstance3D in _nos.values():
		no.free()
	_nos.clear()
	for m in _todos():
		if not m.get("a_vista", true):
			continue
		var no := MeshInstance3D.new()
		no.mesh = _folha
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3.ONE * 400)  # quem dá o tamanho é o shader
		var tinta := ShaderMaterial.new()
		tinta.shader = load("res://scripts/sistemas/facho.gdshader")
		tinta.set_shader_parameter("cor", _cor(m))
		no.material_override = tinta
		_nos[m["id"]] = no
		add_child(no)

# Onde desenhar, com que força e a quantos metros. Além do que a câmera alcança, ele chega mais perto na mesma direção.
func medir(lugar: Vector3, olho: Vector3, vista: float) -> Dictionary:
	var pra := lugar - olho
	var chao := Vector2(pra.x, pra.z).length()
	return {"onde": olho + pra.limit_length(vista * NO_FUNDO), "forca": clampf(inverse_lerp(SOME.x, SOME.y, chao), 0.0, 1.0), "metros": roundi(chao)}

func _process(_dt: float) -> void:
	nomes.visible = not Jogo.pausado and not _nos.is_empty()
	var camera := get_viewport().get_camera_3d()
	if not nomes.visible or camera == null:
		return
	_na_tela.clear()
	var olho := camera.global_position
	var tela := nomes.size
	for m in _todos():
		if not _nos.has(m["id"]):
			continue
		var d := medir(m["lugar"], olho, camera.far)
		var no: MeshInstance3D = _nos[m["id"]]
		var longe: float = d["onde"].distance_to(olho)
		no.visible = d["forca"] > 0.0
		no.position = d["onde"]
		no.material_override.set_shader_parameter("forca", d["forca"])
		no.material_override.set_shader_parameter("tamanho", Vector2(maxf(LARGURA, longe * 0.016), maxf(ALTURA, longe)))
		var alto: Vector3 = d["onde"] + Vector3.UP * (2.0 + longe * ACIMA)
		if not no.visible or camera.is_position_behind(alto):
			continue
		var ponto := camera.unproject_position(alto)
		if Rect2(Vector2.ZERO, tela).has_point(ponto):
			var no_meio := 1.0 - smoothstep(0.10, 0.28, ponto.distance_to(tela / 2.0) / tela.x)
			_na_tela.append({"onde": ponto, "nome": m["nome"], "metros": d["metros"], "cor": Color(_cor(m), d["forca"] * lerpf(0.55, 1.0, no_meio)), "corpo": not m.has("cor")})
	nomes.queue_redraw()

func _escrever() -> void:
	var letra := ThemeDB.fallback_font
	var tamanho := 20 if Toque.usando else 17
	for n: Dictionary in _na_tela:
		var cor: Color = n["cor"]
		var desce := 0.0
		if n["corpo"]:  # escrito embaixo, pra não encavalar com um marcador no mesmo rumo
			desce = 64.0
			DesenhoMapa.mochila(nomes, n["onde"], 11.0, cor.a)
		else:
			DesenhoMapa.losango(nomes, n["onde"], 7.0, cor)
		for linha: Array in [[n["nome"], -34.0, Color.WHITE], ["%d m" % n["metros"], -14.0, Estilo.CREME]]:
			var canto: Vector2 = n["onde"] + Vector2(-150, linha[1] + desce)
			nomes.draw_string_outline(letra, canto, linha[0], HORIZONTAL_ALIGNMENT_CENTER, 300, tamanho, 6, Color(0.07, 0.04, 0.02, 0.85 * cor.a))
			nomes.draw_string(letra, canto, linha[0], HORIZONTAL_ALIGNMENT_CENTER, 300, tamanho, Color(linha[2], cor.a))
