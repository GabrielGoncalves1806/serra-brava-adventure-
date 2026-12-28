extends Control
class_name MalesNaTela
# Do lado da vida (no dedo, um embaixo do outro, que do lado já é a dica): um redondo pra cada mal (Males) que está valendo, com o relógio por cima. O que ainda está colorido é o que falta.

const LADO := 34.0
const VAO := 6.0
const COR := {&"fogo": Color("#d8431c"), &"lento": Color("#2f86c4"), &"veneno": Color("#4d9a26")}
const COR_DA_LAMA := Color("#7a5a34")
const AVISO := {
	&"fogo": "Você pegou fogo! Só a água apaga",
	&"veneno": "Veneno: a vida não volta sozinha. O curativo tira na hora",
	&"gelo": "Gelo no pé: anda devagar. Chegar perto do fogo derrete",
	&"teia": "Teia no pé: bata nela pra se soltar",
	&"lama": "Lama mole: na beira da poça se anda devagar",
}

var mostra: Array[StringName] = []
var _males: Males
var _disse := {}

func _init(males: Males) -> void:
	_males = males
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	mostra.assign(Males.MALES.keys().filter(func(qual: StringName) -> bool: return _males.tem(qual)))
	visible = not mostra.is_empty()
	for qual in mostra:
		var por: StringName = _males.veio if qual == &"lento" else qual
		if AVISO.has(por) and not _disse.has(por):
			_disse[por] = true
			Eventos.aviso.emit(AVISO[por])
	if visible:
		size = Vector2.ONE * LADO + _pra() * (mostra.size() - 1)
		queue_redraw()

func _pra() -> Vector2:
	return (Vector2.DOWN if Toque.usando else Vector2.RIGHT) * (LADO + VAO)

func ocupa() -> Rect2:
	return get_global_rect()

func _draw() -> void:
	for k in mostra.size():
		var meio := Vector2.ONE * LADO / 2.0 + _pra() * k
		var raio := LADO / 2.0
		var cor: Color = COR_DA_LAMA if mostra[k] == &"lento" and _males.veio == &"lama" else COR[mostra[k]]
		draw_circle(meio, raio, Estilo.BURACO, true, -1.0, true)
		draw_circle(meio, raio - 2.0, cor, true, -1.0, true)
		_figura(mostra[k], meio, raio)
		RelogioDeEspera.desenhar(self, meio, Vector2.ONE * (raio - 1.0), 1.0 - _males.falta(mostra[k]), false)

# Pontos de -1 a 1, na medida do redondo.
func _forma(meio: Vector2, raio: float, pontos: Array, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pontos.map(func(q: Vector2) -> Vector2: return meio + q * raio)), cor)

func _figura(qual: StringName, meio: Vector2, raio: float) -> void:
	match qual:
		&"fogo":
			_forma(meio, raio, [Vector2(.02, -.82), Vector2(.3, -.3), Vector2(.46, -.42), Vector2(.56, .2), Vector2(.3, .66), Vector2(-.3, .66), Vector2(-.56, .2), Vector2(-.42, -.3), Vector2(-.22, -.12)], Color("#ff9a2e"))
			_forma(meio, raio, [Vector2(.02, -.2), Vector2(.3, .26), Vector2(.18, .62), Vector2(-.18, .62), Vector2(-.3, .26)], Color("#ffe27a"))
		&"lento":
			if _males.veio == &"lama":
				_forma(meio, raio, [Vector2(-.62, .44), Vector2(-.44, -.02), Vector2(-.1, -.36), Vector2(.3, -.24), Vector2(.52, .06), Vector2(.66, .44)], Color("#c39a5e"))
				return
			for c: Array in [[Vector2(-.36, .1), .62, -.35], [Vector2(.36, .1), .62, .35], [Vector2(0, -.06), .84, 0.0]]:
				var pra := func(q: Vector2) -> Vector2: return c[0] + (q * c[1]).rotated(c[2])
				_forma(meio, raio, [Vector2(0, -.9), Vector2(.3, -.35), Vector2(.22, .75), Vector2(0, .75)].map(pra), Color("#a9e2ff"))
				_forma(meio, raio, [Vector2(0, -.9), Vector2(0, .75), Vector2(-.22, .75), Vector2(-.3, -.35)].map(pra), Color("#f0fbff"))
		&"veneno":
			for c: Array in [[Vector2(-.2, .2), .42], [Vector2(.36, -.16), .27], [Vector2(-.12, -.52), .19]]:
				draw_circle(meio + c[0] * raio, c[1] * raio, Color("#c6f27a"), true, -1.0, true)
				draw_circle(meio + (c[0] + Vector2(-.32, -.32) * c[1]) * raio, c[1] * raio * .32, Color.WHITE, true, -1.0, true)
