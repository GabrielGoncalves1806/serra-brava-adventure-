extends CanvasLayer
class_name NomeDoAmigo
# A plaquinha em cima da cabeça de cada amigo: o nome e a vida. Fica embaixo dos botões, encolhe com a distância e some com um menu aberto.

const ALTO := 2.14            # m do pé até embaixo dela
const DEITADO := 1.0          # o mesmo, de quem dorme ou rola
const PERTO := 9.0            # m: até aqui, no tamanho inteiro
const LONGE := 40.0           # e daqui em diante, no menor
const MENOR := 0.62
const SOME := Vector2(55.0, 70.0)
const FOLGA := Vector2(12, 6)
const BARRA := 7.0
const VIDA := Color("#d9534a")
const POUCA := Color("#ff7a4d")
const POUCO := 30.0           # de vida: daqui pra baixo ela pisca

var na_tela: Array[Dictionary] = []  # {onde, nome, vida, tamanho, forca}: o que se desenha agora
var _papel := Control.new()
var _placa := Estilo.placa()
var _ha := 0.0

func _ready() -> void:
	layer = 0
	process_priority = 100  # depois de os bonecos e a câmera andarem, senão ela chega um quadro atrasada e treme
	_papel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papel.draw.connect(_desenhar)
	add_child(_papel)
	Junto.corpos.mudou.connect(_acordar)
	_acordar()

# Sem ninguém na ilha isto não gasta quadro nenhum.
func _acordar() -> void:
	set_process(not Junto.corpos.amigos.is_empty())
	if not is_processing():
		na_tela.clear()
		_papel.queue_redraw()

func _process(dt: float) -> void:
	_ha += dt
	var tinha := not na_tela.is_empty()
	na_tela.clear()
	var camera := get_viewport().get_camera_3d()
	if camera != null and not Jogo.pausado:
		for id: int in Junto.corpos.amigos:
			var d := medir(Junto.corpos.amigos[id], camera)
			if not d.is_empty():
				d["forca"] *= 0.45 if Junto.calado(id) else 1.0  # parou de responder
				na_tela.append(d)
	if tinha or not na_tela.is_empty():
		_papel.queue_redraw()

# {} = não se vê: atrás da câmera, longe demais, ou ele ainda não chegou.
static func medir(a: Amigo, camera: Camera3D) -> Dictionary:
	if not is_instance_valid(a) or not a.visible:
		return {}
	var cabeca := a.boneco.position + Vector3.UP * (DEITADO if a.dormindo or a.rolamento.ativo() else ALTO)
	var longe := camera.global_position.distance_to(cabeca)
	var forca := 1.0 - smoothstep(SOME.x, SOME.y, longe)
	if forca <= 0.0 or camera.is_position_behind(cabeca):
		return {}
	return {"onde": camera.unproject_position(cabeca), "nome": a.nome, "vida": a.status.vida, "forca": forca,
		"tamanho": lerpf(1.0, MENOR, clampf(inverse_lerp(PERTO, LONGE, longe), 0.0, 1.0))}

func _desenhar() -> void:
	var letra := ThemeDB.fallback_font
	for d in na_tela:
		var t: float = d["tamanho"]
		var corpo := roundi(Tamanhos.letra(16) * t)
		var largo := maxf(letra.get_string_size(d["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x, 72.0 * t)
		var folga := FOLGA * t
		var alto := letra.get_height(corpo)
		var tudo := Vector2(largo + folga.x * 2.0, alto + BARRA * t + folga.y * 2.0 + 2.0)
		var canto: Vector2 = (d["onde"] as Vector2) - Vector2(tudo.x / 2.0, tudo.y)
		_placa.bg_color.a = 0.82 * d["forca"]
		_placa.border_color.a = 0.7 * d["forca"]
		_papel.draw_style_box(_placa, Rect2(canto, tudo))
		_papel.draw_string(letra, canto + folga + Vector2(0, letra.get_ascent(corpo)), d["nome"], HORIZONTAL_ALIGNMENT_CENTER, largo, corpo, Color(Estilo.CREME, d["forca"]))
		var trilho := Rect2(canto + Vector2(folga.x, folga.y + alto + 2.0), Vector2(largo, BARRA * t))
		_papel.draw_rect(trilho, Color(Estilo.BURACO, d["forca"]))
		var cor := VIDA if d["vida"] > POUCO else VIDA.lerp(POUCA, 0.5 + 0.5 * sin(_ha * 9.0))
		_papel.draw_rect(Rect2(trilho.position, trilho.size * Vector2(clampf(d["vida"] / 100.0, 0.0, 1.0), 1.0)), Color(cor, d["forca"]))
