extends PanelContainer
class_name CartaoReceita

const SEGURA_S := 0.45
const REPETE_S := 0.15

signal pedido(receita: Dictionary)

var receita: Dictionary
var botao := Button.new()
var motivo := Label.new()
var origem := Label.new()  # de quem vem o que falta, do que só se ganha lutando
var _materiais: Dictionary = {}  # id -> Label
var _numeros := MarginContainer.new()  # os do que ela faz, com seta pro que ele usa hoje
var _perto_de := &"?"
var _segurou := 0.0
var _varios := false  # já fez segurando: soltar não faz mais um

func _init(r: Dictionary) -> void:
	receita = r
	mouse_filter = Control.MOUSE_FILTER_PASS  # o arrasto do dedo passa pra lista, que rola
	botao.mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("panel", Estilo.placa())
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	linha.add_child(_icone(StringName(r["saida"]), Tamanhos.lado(44)))
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nome := Label.new()
	nome.text = Dados.nome(StringName(r["saida"])) + (" × %d" % r["qtd"] if int(r["qtd"]) > 1 else "")
	nome.add_theme_font_size_override("font_size", Tamanhos.letra(18))
	meio.add_child(nome)
	if Toque.usando:  # letra grande em tela estreita: quebra a linha em vez de empurrar os filtros pra fora
		for l: Label in [nome, motivo]:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if r["desc"] != "":
		var desc := Label.new()
		desc.text = r["desc"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.modulate.a = 0.65
		desc.add_theme_font_size_override("font_size", 18 if Toque.usando else 16)
		meio.add_child(desc)
	_numeros.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.add_child(_numeros)
	var custo := HFlowContainer.new()
	custo.add_theme_constant_override("h_separation", 14)
	for id: String in r["custo"]:
		var par := HBoxContainer.new()
		par.add_child(_icone(StringName(id), Tamanhos.lado(20)))
		_materiais[id] = Label.new()
		_materiais[id].add_theme_font_size_override("font_size", 20 if Toque.usando else 16)
		par.add_child(_materiais[id])
		custo.add_child(par)
	meio.add_child(custo)
	motivo.modulate = Color("#ffb4a2")
	motivo.add_theme_font_size_override("font_size", 20 if Toque.usando else 16)
	meio.add_child(motivo)
	origem.modulate = Estilo.OURO
	origem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	origem.add_theme_font_size_override("font_size", 18 if Toque.usando else 15)
	meio.add_child(origem)
	linha.add_child(meio)
	botao.text = "Fabricar"
	botao.focus_mode = Control.FOCUS_NONE
	botao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Tamanhos.botao(botao, 150.0)
	botao.button_down.connect(func() -> void:
		_segurou = 0.0
		_varios = false
		set_process(true))
	botao.pressed.connect(func() -> void:
		if not _varios:
			pedido.emit(receita))
	set_process(false)
	linha.add_child(botao)
	add_child(linha)

# Segurar faz um atrás do outro, até soltar, rolar ou faltar material.
func _process(dt: float) -> void:
	if not botao.is_pressed():
		set_process(false)
		return
	_segurou += dt
	if _segurou >= SEGURA_S:
		_segurou -= REPETE_S
		_varios = true
		pedido.emit(receita)

func parar() -> void:
	_varios = true
	set_process(false)

func _por_numeros() -> void:
	var saida := StringName(receita["saida"])
	var usa := Ficha.em_uso(saida, Jogo.jogador)
	if usa == _perto_de:
		return
	_perto_de = usa
	for c in _numeros.get_children():
		_numeros.remove_child(c)
		c.queue_free()
	var tira := FichaDoItem.tira(saida, Jogo.jogador)
	_numeros.visible = tira != null
	if tira != null:
		_numeros.add_child(tira)

func atualizar(inv: Inventario, estacoes: Array, nos_baus: Dictionary = {}) -> void:
	_por_numeros()
	var vem: Array[String] = []
	for id: String in _materiais:
		var na_mochila := inv.contar(StringName(id))
		var tem := Craft.tem(StringName(id), inv, nos_baus)
		var precisa := int(receita["custo"][id])
		_materiais[id].text = "%d/%d %s" % [tem, precisa, Dados.nome(StringName(id))]
		if tem > na_mochila:
			_materiais[id].text += ("\n" if Toque.usando else " ") + "(%d na mochila, %d no baú)" % [na_mochila, tem - na_mochila]  # no dedo, embaixo: a tela estreita não cresce
		_materiais[id].modulate = Color.WHITE if tem >= precisa else Color("#ff8a75")
		if tem < precisa and Origem.so_de_briga(StringName(id)):
			var frase := Origem.frase(StringName(id))
			vem.append("%s: %s" % [Dados.nome(StringName(id)), "d" + frase.substr(1) if frase.begins_with("De ") or frase.begins_with("Do ") else frase])
	origem.text = "\n".join(vem)
	origem.visible = not vem.is_empty()
	motivo.text = Craft.motivo(receita, inv, estacoes, nos_baus)
	motivo.visible = motivo.text != ""
	botao.disabled = motivo.visible

func _icone(id: StringName, lado: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Dados.icone(id)
	t.custom_minimum_size = Vector2(lado, lado)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MarcaDeNivel.por(t, id)
	return t
