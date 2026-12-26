extends Control
class_name ChavesNaTela
# Junto da vida, só dentro da dungeon: quantas chaves pequenas estão com a pessoa, e a mestra quando ela já tem.

const LADO := 40.0
const PULA_S := 0.45       # a chave que acabou de chegar, ou de se gastar

var jogador: Jogador
var _chaves := 0
var _mestra := false
var _pula := 0.0

func _init(dono: Jogador) -> void:
	jogador = dono
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("so_jogando")
	size = Vector2(150, LADO)
	position = Vector2(16.0, 166.0) if not Toque.usando else Vector2(48.0 + Toque.recuo() - 16.0 + 236.0, 38.0)  # embaixo das barras; no celular ali é o minimapa, e ela vai do lado
	visible = false

func _process(dt: float) -> void:
	var m := PlantaNaTela.de(jogador)
	visible = m != null and not Jogo.pausado
	if m == null:
		return
	if m.estado.chaves() != _chaves or m.estado.tem_mestra() != _mestra:
		_chaves = m.estado.chaves()
		_mestra = m.estado.tem_mestra()
		_pula = PULA_S
	_pula = maxf(0.0, _pula - dt)
	queue_redraw()

func _draw() -> void:
	var largo := 84.0 + (44.0 if _mestra else 0.0)
	draw_style_box(Estilo.placa(), Rect2(0, 0, largo, LADO))
	var salto := 1.0 + 0.35 * sin(_pula / PULA_S * PI)
	chave(self, Vector2(24, LADO / 2.0), 1.0 * salto, false, 1.0 if _chaves > 0 else 0.35)
	draw_string(ThemeDB.fallback_font, Vector2(42, LADO / 2.0 + 8), "× %d" % _chaves, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Estilo.CREME if _chaves > 0 else Color(Estilo.CREME, 0.45))
	if _mestra:
		chave(self, Vector2(104, LADO / 2.0), 1.2 * salto, true)

# Uma chave deitada na diagonal. A mestra é maior, com pedra vermelha.
static func chave(em: CanvasItem, meio: Vector2, tamanho: float, mestra: bool, forca := 1.0) -> void:
	var ouro := Color(Color("#ffcf5c") if not mestra else Color("#f0a53a"), forca)
	var breu := Color(0.09, 0.06, 0.05, forca)
	var d := Vector2(0.707, 0.707)
	var lado := Vector2(-0.707, 0.707)
	var olho := meio - d * 7.0 * tamanho
	var ponta := meio + d * 12.0 * tamanho
	for passo: Array in [[breu, 2.2], [ouro, 0.0]]:
		var mais: float = passo[1]
		em.draw_line(olho, ponta + d * mais * 0.5, passo[0], (3.6 + mais) * tamanho, true)
		for longe: float in [0.0, 4.6]:
			var dente := ponta - d * longe * tamanho
			em.draw_line(dente, dente - lado * (5.0 + mais * 0.4) * tamanho, passo[0], (2.8 + mais) * tamanho, true)
		em.draw_circle(olho, (6.0 + mais * 0.6) * tamanho, passo[0], true, -1.0, true)
	em.draw_circle(olho, 2.6 * tamanho, Color(Color("#d8452f"), forca) if mestra else breu, true, -1.0, true)
