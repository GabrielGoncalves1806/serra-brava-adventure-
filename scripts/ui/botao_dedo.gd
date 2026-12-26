extends Button
class_name BotaoDedo
# Botão grande do celular: o desenho em cima e o nome embaixo. Serve pras abas e pros filtros.

# traços numa folha de 30 × 30, como os do DesenhoToque
const TRACOS := {
	"oficina": [[5, 26, 17, 13], [12, 8, 17, 3.5, 27, 13.5, 22.5, 18, 12, 8]],
	"jornada": [[8, 27, 8, 4], [8, 5, 25, 5, 20, 10.5, 25, 16, 8, 16]],
	"diario": [[15, 9, 9, 6, 3, 7.5, 3, 23, 9, 21.5, 15, 24.5, 21, 21.5, 27, 23, 27, 7.5, 21, 6, 15, 9, 15, 24.5]],
	"fechar": [[8, 8, 22, 22], [22, 8, 8, 22]],
	"todos": [[5, 5, 13, 5, 13, 13, 5, 13, 5, 5], [17, 5, 25, 5, 25, 13, 17, 13, 17, 5], [5, 17, 13, 17, 13, 25, 5, 25, 5, 17], [17, 17, 25, 17, 25, 25, 17, 25, 17, 17]],
	"largar": [[15, 4, 15, 19], [9, 13, 15, 19, 21, 13], [5, 25, 25, 25]],
}
const LETRA := 18

var _desenho: String  # nome do traço, ou do item
var _nome: String
var _figura: Texture2D  # do item; guardada aqui, senão some e o Godot pinta de branco

func _init(desenho: String, nome: String, largura := 124.0) -> void:
	_desenho = desenho
	_nome = nome
	tooltip_text = nome
	if _tracos(desenho).is_empty():
		_figura = Dados.icone(StringName(desenho))
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(largura, Tamanhos.ALVO)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _draw() -> void:
	var cor := Estilo.OURO if button_pressed else Estilo.CREME
	var lado := 38.0
	var folha := Rect2((size.x - lado) / 2.0, size.y / 2.0 - 34.0, lado, lado)
	if _figura != null:
		draw_texture_rect(_figura, folha, false)
	tracar(self, _desenho, folha, cor)
	draw_string(ThemeDB.fallback_font, Vector2(0, size.y / 2.0 + 28.0), _nome, HORIZONTAL_ALIGNMENT_CENTER, size.x, LETRA, cor)

static func _tracos(desenho: String) -> Array:
	return TRACOS.get(desenho, DesenhoToque.TRACOS.get(desenho, []))

static func tracar(onde: Control, desenho: String, folha: Rect2, cor: Color) -> void:
	for linha: Array in _tracos(desenho):
		var pontos := PackedVector2Array()
		for k in range(0, linha.size(), 2):
			pontos.append(folha.position + Vector2(linha[k], linha[k + 1]) / 30.0 * folha.size)
		onde.draw_polyline(pontos, cor, 3.5, true)
