extends Control
class_name MiraDoArco
# O anel que enche enquanto se puxa o arco, em volta de onde se mira: a cruz, o cursor ou o dedo. Dourado = força toda.

const RAIO := 22.0
const NO_DEDO := 74.0  # por fora do dedo
const CHEIA := Color("#ffd166")
const ENCHE := Color("#fff4dc")

var _jogador: Jogador
var _tinha := false

func _init(jogador: Jogador) -> void:
	_jogador = jogador
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(_dt: float) -> void:
	var tem := _jogador.arco.puxando()
	if tem or _tinha:
		queue_redraw()
	_tinha = tem

func onde() -> Vector2:
	if Toque.apontando:
		return Toque.mira
	if _jogador.camera_rig.modo == CameraRig.Modo.CIMA:
		return Toque.mira if Toque.usando else get_viewport().get_mouse_position()
	return size / 2.0

func _draw() -> void:
	var p := _jogador.arco.puxada
	if p <= 0.0:
		return
	var raio := NO_DEDO if Toque.apontando else RAIO * (1.4 if Toque.usando else 1.0)
	raio *= lerpf(1.25, 1.0, p)
	var grosso := 7.0 if Toque.usando else 4.0
	draw_arc(onde(), raio, 0, TAU, 48, Color(0.07, 0.04, 0.02, 0.55), grosso + 3.0, true)
	draw_arc(onde(), raio, -PI / 2.0, -PI / 2.0 + TAU * p, 48, CHEIA if p >= 1.0 else ENCHE, grosso, true)
