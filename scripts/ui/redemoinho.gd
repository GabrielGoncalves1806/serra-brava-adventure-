extends Control
class_name Redemoinho
# O redemoinho do portal na tela inteira: fecha da beirada pro meio e abre do meio pra beirada. Só triângulos chapados, com as cores da boca do portal.

const BRACOS := 24
const ANEIS := 9
const TORCE := 1.9      # rad que um braço dá do meio até a beirada
const GIRA := 1.1       # rad por segundo
const CORES: Array[Color] = [Color("#0d4a45"), Color("#159a86"), Color("#25d9ae"), Color("#7bffc0"), Color("#0f6c60"), Color("#1fb99a"), Color("#ffe14a"), Color("#12806f")]

var _fechado := 0.0
var _giro := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# quanto: 0 = nada na tela, 1 = toda coberta.
func mostrar(quanto: float, dt: float) -> void:
	_fechado = smoothstep(0.0, 1.0, quanto)
	if not Opcoes.pegar("fogo_reduzido"):
		_giro += GIRA * dt
	queue_redraw()

func _draw() -> void:
	if _fechado <= 0.0:
		return
	var meio := size / 2.0
	var fora := meio.length() * 1.05
	var furo := fora * (1.0 - _fechado)
	if furo <= 0.5:
		draw_rect(Rect2(Vector2.ZERO, size), CORES[0])
	var aneis: Array[PackedVector2Array] = []
	for a in ANEIS + 1:
		var parte := float(a) / ANEIS
		var raio := lerpf(furo, fora, parte * parte * 0.4 + parte * 0.6)
		var linha := PackedVector2Array()
		for b in BRACOS + 1:
			linha.append(meio + Vector2.from_angle(TAU * (b + 0.5 * (a % 2)) / BRACOS + _giro + TORCE * raio / fora) * raio)
		aneis.append(linha)
	var pontos := PackedVector2Array()
	var cores := PackedColorArray()
	for a in ANEIS:
		for b in BRACOS:
			for metade: Array in [[aneis[a][b], aneis[a + 1][b], aneis[a + 1][b + 1]], [aneis[a][b], aneis[a + 1][b + 1], aneis[a][b + 1]]]:
				var cor := CORES[(b + a / 3) % CORES.size()].darkened(0.09 * ((a * 5 + b * 3 + cores.size()) % 4))
				pontos.append_array(PackedVector2Array(metade))
				cores.append_array(PackedColorArray([cor, cor, cor]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(pontos.size())), pontos, cores)
