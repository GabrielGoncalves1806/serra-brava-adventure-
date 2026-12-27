extends Control
class_name LutaNaTela
# Por cima do mundo, na briga: quanto cada golpe tirou, subindo de onde pegou, e uma barra curta de vida em quem está brigando.
# O grandão tem a dele no alto da tela (BarraDeLuta), então aqui só ganha o número.

const DURA_S := 0.9
const SOBE := 0.75       # m
const LONGE := 16.0      # m: mais que isto, a barra só atrapalha
const FICA_S := 4.0      # a barra de quem apanhou e não está brigando (fugiu, desistiu)
const OLHA_A_CADA := 0.2
const LARGO := 58.0
const ALTO := 7.0
const COR := Color("#fff4dc")
const FORTE := Color("#ffd166")
const FRACO := Color("#a9a49a")  # sem fôlego: metade
const PERDEU := Color("#ffe2b0")
const LETRA := 25.0       # px do número parado
const DESENHADA := 64     # px em que a fonte se desenha, sempre o mesmo: cada tamanho novo é outra folha de letras, de 5 MB, que o motor nunca joga fora

var numeros: Array[Dictionary] = []  # {onde, texto, cor, tamanho, t, lado}
var _apanhou: Dictionary = {}  # id do bicho -> segundos que a barra ainda fica
var _atras: Dictionary = {}    # id -> a parte da barra que acabou de perder
var _vistos: Array = []  # sem tipo: um deles pode ter acabado de sair do mundo
var _olha_em := 0.0
var _jogador: Jogador

func _init(jogador: Jogador) -> void:
	_jogador = jogador
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Eventos.acertou.connect(_acertou)

func _acertou(bicho: Animal, dano: float, forca: float, cansado: bool) -> void:
	_apanhou[bicho.get_instance_id()] = FICA_S
	_olha_em = 0.0
	if not Opcoes.pegar("numero_do_golpe"):
		return
	var alto: float = minf(bicho.dados()["caixa"].y, 1.9)
	numeros.append({"onde": bicho.corpo.position + Vector3.UP * alto, "texto": Ficha.por_extenso(dano), "t": 0.0,
		"cor": FRACO if cansado else FORTE if forca > 1.0 else COR, "tamanho": 1.35 if forca > 1.0 else 1.0, "lado": randf_range(-0.35, 0.35)})

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	var tinha := not numeros.is_empty() or not _vistos.is_empty()
	for n in numeros:
		n["t"] += dt
	numeros = numeros.filter(func(n: Dictionary) -> bool: return n["t"] < DURA_S)
	for id: int in _apanhou.keys():
		_apanhou[id] -= dt
		if _apanhou[id] <= 0:
			_apanhou.erase(id)
	_olha_em -= dt
	if _olha_em <= 0:
		_olha_em = OLHA_A_CADA
		_vistos = Array(Jogo.fauna.bichos).filter(com_barra) if Jogo.fauna != null else []
	if tinha or not numeros.is_empty() or not _vistos.is_empty():
		queue_redraw()

func com_barra(a: Animal) -> bool:
	if a.dados().has("chefe") or a.vida <= 0 or a.is_queued_for_deletion():
		return false
	var briga := a.atencao != null and a.atencao.fase == Atencao.Fase.BRAVO
	if not briga and not _apanhou.has(a.get_instance_id()):
		return false
	return a.corpo.position.distance_to(_jogador.corpo.position) < LONGE and Atencao.ve_daqui(_jogador.corpo.mundo, _jogador.corpo.position + Jogador.OLHOS, a.caixa().get_center())

func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dedo := 1.35 if Toque.usando else 1.0
	var vivos := {}
	for a in _vistos:
		if is_instance_valid(a) and not a.is_queued_for_deletion() and a.vida > 0:
			_barra(camera, a, dedo)
			vivos[a.get_instance_id()] = true
	for id: int in _atras.keys():
		if not vivos.has(id):
			_atras.erase(id)
	var fonte := ThemeDB.fallback_font
	for n in numeros:
		var p: float = n["t"] / DURA_S
		var onde: Vector3 = n["onde"] + Vector3.UP * SOBE * (1.0 - pow(1.0 - p, 2.0))
		if camera.is_position_behind(onde):
			continue
		var pulo := 1.0 + 0.45 * (1.0 - smoothstep(0.0, 0.18, p))
		var escala: float = LETRA * dedo * n["tamanho"] * pulo / DESENHADA
		var texto: String = n["texto"]
		var aqui := camera.unproject_position(onde) + Vector2(n["lado"] * 60.0 * dedo - fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, DESENHADA).x * escala / 2.0, 0)
		aqui.y = maxf(aqui.y, size.y * 0.16)  # colado no bicho, a cabeça dele passa do alto da tela
		var some := 1.0 - smoothstep(0.6, 1.0, p)
		draw_set_transform(aqui, 0.0, Vector2.ONE * escala)
		draw_string_outline(fonte, Vector2.ZERO, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, DESENHADA, roundi(7.0 * DESENHADA / (LETRA * n["tamanho"])), Color(0.07, 0.04, 0.02, 0.85 * some))
		draw_string(fonte, Vector2.ZERO, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, DESENHADA, Color(n["cor"], some))
	draw_set_transform(Vector2.ZERO)

func _barra(camera: Camera3D, a: Animal, dedo: float) -> void:
	var onde := a.position + Vector3.UP * (float(a.dados()["caixa"].y) + 0.2)
	if camera.is_position_behind(onde):
		return
	var id := a.get_instance_id()
	var vida := a.vida / a.vida_cheia()
	_atras[id] = maxf(vida, move_toward(_atras.get(id, vida), vida, get_process_delta_time() * 0.8))
	var escala := dedo * clampf(6.0 / camera.global_position.distance_to(onde), 0.62, 1.1)
	var cabe := Vector2(LARGO, ALTO) * escala
	var meio := camera.unproject_position(onde)
	meio.y = maxf(meio.y, size.y * 0.13)
	var r := Rect2((meio - cabe / 2.0).round(), cabe)
	draw_rect(r.grow(2), Color(0.06, 0.05, 0.05, 0.75))
	draw_rect(Rect2(r.position, Vector2(cabe.x * _atras[id], cabe.y)), PERDEU)
	draw_rect(Rect2(r.position, Vector2(cabe.x * vida, cabe.y)), BarraDeLuta.COR)
