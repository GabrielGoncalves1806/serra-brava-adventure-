extends Control
class_name BarraDeLuta
# A vida de quem é grande, no alto da tela, enquanto a briga dura. Serve pra qualquer bicho com `chefe` (o nome dele) em ESPECIES.

const LARGO := 420.0
const ALTO := 16.0
const BARRA_Y := 33.0      # o nome fica em cima, com folga pra borda que acende
const LONGE := 32.0       # m: mais que isto, não é com você
const FICA_S := 1.6       # depois que ele cai
const COR := Color("#d9442f")
const FURIA := Color("#ff8a1f")
const PERDEU := Color("#ffe2b0")

var _quem: Animal
var _nome := Label.new()
var _vida := 1.0
var _atras := 1.0         # a parte que acabou de perder, sumindo
var _fica := 0.0
var _jogador: Jogador

func _init(jogador: Jogador) -> void:
	_jogador = jogador
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(LARGO, 50)
	size = custom_minimum_size
	_nome.size = Vector2(LARGO, 24)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.add_theme_font_size_override("font_size", 19)
	Estilo.contorno(_nome)
	add_child(_nome)
	visible = false

func quanto() -> float:
	return _vida

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	if not is_instance_valid(_quem) or _quem.vida <= 0 or _quem.is_queued_for_deletion():
		if _quem != null:  # caiu, ou foi embora
			_quem = null
			_vida = 0.0
			_fica = FICA_S
		_fica -= dt
	if _quem == null:
		_quem = _achar()
		if _quem != null:
			_nome.text = _quem.dados()["chefe"]
			_vida = _quem.vida / _quem.vida_cheia()
			_atras = _vida
	elif not _na_briga(_quem):
		_quem = null
		_fica = 0.0
	visible = _quem != null or _fica > 0
	if not visible:
		return
	if _quem != null:
		_vida = _quem.vida / _quem.vida_cheia()
	_atras = maxf(_vida, move_toward(_atras, _vida, dt * 0.35))
	var tela := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	position = Vector2((tela.x - LARGO) / 2.0, 16.0)
	queue_redraw()

func _na_briga(a: Animal) -> bool:
	return a.atencao != null and a.atencao.fase == Atencao.Fase.BRAVO and a.corpo.position.distance_to(_jogador.corpo.position) < LONGE

func _achar() -> Animal:
	for a in Jogo.fauna.bichos if Jogo.fauna != null else []:
		if a.dados().has("chefe") and _na_briga(a):
			return a
	return null

func _draw() -> void:
	var onde := Rect2(0, BARRA_Y, LARGO, ALTO)
	draw_rect(onde.grow(3), Color(0.06, 0.05, 0.05, 0.75))
	draw_rect(Rect2(onde.position, Vector2(LARGO * _atras, ALTO)), PERDEU)
	var olho: PontoFraco = _quem.ponto if _quem != null else null
	if olho != null and olho.aberto:  # é agora: a barra inteira acende
		draw_rect(onde.grow(5), Color("#ffd166"), false, 4.0)
	draw_rect(Rect2(onde.position, Vector2(LARGO * _vida, ALTO)), FURIA if _quem != null and _quem.get("furia") == true else COR)
	if olho != null:
		_olho(Vector2(-18.0, onde.get_center().y), olho.aberto)
	draw_rect(Rect2(onde.position, Vector2(LARGO * _vida, ALTO * 0.35)), Color(1, 1, 1, 0.16))

# Do lado da barra: fechado, golpe não entra; aberto, é a hora.
func _olho(meio: Vector2, aberto: bool) -> void:
	draw_circle(meio, 14.0, Color(0.06, 0.05, 0.05, 0.85), true, -1.0, true)
	if aberto:
		draw_circle(meio, 9.5, Color("#ffc23f"), true, -1.0, true)
		draw_rect(Rect2(meio - Vector2(1.6, 7.0), Vector2(3.2, 14.0)), Color("#1a0d08"))
	else:
		draw_line(meio - Vector2(8.5, 0), meio + Vector2(8.5, 0), Color("#a9a49a"), 3.0, true)
