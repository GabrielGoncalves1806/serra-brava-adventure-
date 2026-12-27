extends VBoxContainer
class_name CadernoDeBichos
# No Diário: um cartão por bicho que solta coisa rara. Vira sombra até a pessoa vencer o primeiro; aí mostra o que ele solta e com que chance, e o raro fica em sombra até cair.

const COMUM := 26
const RARO := 30

var _grade := GridContainer.new()
var _conta := Estilo.rotulo("")

func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.columns = 2
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	add_child(_conta)
	add_child(Jornada.texto("Um em cada %d nasce dourado, e esse solta o raro na certa." % Dourado.UM_EM, Tamanhos.letra(14), Color("#ffd75a")))
	add_child(_grade)

static func especies() -> Array:
	return Animal.ESPECIES.keys().filter(func(e: String) -> bool: return not Raros.de(e).is_empty())

static func nome(especie: String) -> String:
	return Animal.linha(especie).get("nome", especie.capitalize())

static func venceu(especie: String) -> bool:
	return Jogo.progressao != null and Jogo.progressao.feito("matou:" + especie)

static func achou(especie: String, id: String) -> bool:
	return Jogo.progressao != null and Jogo.progressao.feito("raro:%s:%s" % [especie, id])

func atualizar() -> void:
	for c in _grade.get_children():
		_grade.remove_child(c)
		c.queue_free()
	var vencidos := 0
	var achados := 0
	var raros := 0
	for e: String in especies():
		vencidos += int(venceu(e))
		for id: String in Raros.de(e):
			raros += 1
			achados += int(achou(e, id))
		_grade.add_child(_cartao(e))
	_conta.text = "Bichos vencidos: %d de %d · Raros achados: %d de %d" % [vencidos, especies().size(), achados, raros]

func _cartao(e: String) -> Control:
	var conhece := venceu(e)
	var cartao := PanelContainer.new()
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartao.mouse_filter = Control.MOUSE_FILTER_PASS
	var caixa := Estilo.caixa(Color("#3a2a1db0"), Estilo.BORDA_FRACA, 2, 8)
	caixa.set_content_margin_all(10)
	cartao.add_theme_stylebox_override("panel", caixa)
	var lados := _fila(12)
	cartao.add_child(lados)
	lados.add_child(_figura("ui_" + e, Tamanhos.lado(56), conhece))
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 4)
	lados.add_child(coluna)
	coluna.add_child(Jornada.texto(nome(e) if conhece else "???", Tamanhos.letra(18), Estilo.OURO if conhece else Estilo.FRACO))
	if not conhece:
		coluna.add_child(Jornada.texto("Vença o primeiro pra saber o que ele solta", Tamanhos.letra(13), Estilo.FRACO))
		return cartao
	var comuns := _comuns(e)
	if comuns.get_child_count() > 0:
		coluna.add_child(comuns)
	for id: String in Raros.de(e):
		var ja := achou(e, id)
		var linha := _fila(8)
		linha.add_child(_figura(id, Tamanhos.lado(RARO), ja))
		linha.add_child(Jornada.texto(Dados.nome(StringName(id)), Tamanhos.letra(14), Saque.COR[Raros.raridade(StringName(id))] if ja else Estilo.CREME))
		var chance := Jornada.texto(Raros.por_cento(Raros.de(e)[id]), Tamanhos.letra(15), Saque.COR[Raros.raridade(StringName(id))])
		chance.autowrap_mode = TextServer.AUTOWRAP_OFF
		chance.size_flags_horizontal = Control.SIZE_SHRINK_END
		linha.add_child(chance)
		coluna.add_child(linha)
	return cartao

# O que sai sempre, com quantos; de quem sorteia uma coisa só, um "ou" entre elas.
func _comuns(e: String) -> Control:
	var linha := HFlowContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("h_separation", 4)
	var info := Animal.linha(e)
	var tem := {"carne": info["carne"], "pele": info["pele"]}
	tem.merge(info.get("solta", {}))
	for id: String in tem:
		if tem[id] > 0:
			linha.add_child(_figura(id, Tamanhos.lado(COMUM), true))
			linha.add_child(_curto(str(int(tem[id])) + "  "))
	var ja := {}
	for id: String in info.get("sorteia", []):
		if not ja.has(id):
			if not ja.is_empty():
				linha.add_child(_curto("ou"))
			ja[id] = true
			linha.add_child(_figura(id, Tamanhos.lado(COMUM), true))
	return linha

func _curto(oque: String) -> Label:
	var l := Jornada.texto(oque, Tamanhos.letra(13), Estilo.CREME)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _fila(folga: int) -> HBoxContainer:
	var f := HBoxContainer.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_constant_override("separation", folga)
	return f

func _figura(qual: String, lado: int, as_claras: bool) -> TextureRect:
	var f := FichaDoNo._figura(qual, lado)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not as_claras:
		f.modulate = Color(0.05, 0.03, 0.02, 0.9)
	return f
