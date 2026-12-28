extends VBoxContainer
class_name Roleta
# A mesma roleta que o triturador tem na testa, na tela dele: a fatia "x2" é a chance, e embaixo ela vai escrita, com o que falta pra subir.

const LADO := 118
const OURO := Color("#ffc531")
const ESMALTE := Color("#24504a")
const LATAO := Color("#f0a440")

var _triturador: Triturador
var _dona: Estrutura
var _mostrador := Control.new()
var _texto: Label

func _init(triturador: Triturador, dona: Estrutura) -> void:
	_triturador = triturador
	_dona = dona
	custom_minimum_size.x = 240.0 if Toque.usando else 220.0
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 6)
	_mostrador.custom_minimum_size = Vector2.ONE * LADO
	_mostrador.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mostrador.draw.connect(_desenhar)
	add_child(_mostrador)
	_texto = Jornada.texto(dizer(), Tamanhos.letra(14), Estilo.CREME)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_texto)

func dizer() -> String:
	return Triturador.dizer(Jogo.fabrica.energia.rede(_dona))

func _process(_dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(_dona):  # a tela fechada guarda a última que abriu
		return
	_texto.text = dizer()
	_mostrador.queue_redraw()

func _desenhar() -> void:
	var meio := _mostrador.size / 2.0
	var raio := LADO / 2.0
	var chance := _triturador.chance
	_mostrador.draw_circle(meio, raio, LATAO, true, -1.0, true)
	_mostrador.draw_circle(meio, raio * 0.88, ESMALTE, true, -1.0, true)
	var pontos := PackedVector2Array([meio])
	for i in 25:
		pontos.append(meio + Vector2.UP.rotated(chance * TAU * (i / 24.0 - 0.5)) * raio * 0.84)
	_mostrador.draw_colored_polygon(pontos, OURO)
	var letra := _mostrador.get_theme_default_font()
	_mostrador.draw_string(letra, meio + Vector2(-raio * 0.4, -raio * 0.44), "x2", HORIZONTAL_ALIGNMENT_CENTER, raio * 0.8, 22, Color("#241c16"))
	var pra := Vector2.UP.rotated(-TrituradorVivo.grau(_triturador.ponteiro(), chance))
	_mostrador.draw_colored_polygon(PackedVector2Array([meio + pra * raio * 0.8, meio + pra.orthogonal() * 5.0 - pra * 14.0, meio - pra.orthogonal() * 5.0 - pra * 14.0]), Color("#e8402c"))
	_mostrador.draw_circle(meio, 7.0, LATAO, true, -1.0, true)
