extends RefCounted
# L1: a receita da ferramenta que já se tem sai da lista. Quantos golpes cada uma leva está em test_regua.gd.

var p: Principal

func _abrir_mochila() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	for i in 3:
		await Engine.get_main_loop().process_frame
	Jogo.receitas = Descobertas.todas()
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1

func _cartao(id: String) -> CartaoReceita:
	for c in p.mochila.cartoes:
		if c.receita["id"] == id:
			return c
	return null

# Quais das receitas pedidas estão na lista, na ordem.
func _lista(ids: Array) -> Array:
	return ids.filter(func(id: String) -> bool: return _cartao(id) != null and _cartao(id).visible)

func _espera(tem: Array, ids: Array, quando: String) -> bool:
	if _lista(ids) == tem:
		return true
	print(quando, ": apareceu ", _lista(ids), ", era ", tem)
	return false

const PICARETAS := ["picareta1", "picareta2", "picareta3", "picareta4"]

func test_nao_tem_tem_e_tem_uma_melhor() -> bool:
	await _abrir_mochila()
	var inv := p.jogador.inventario
	var certo := _espera(PICARETAS, PICARETAS, "sem picareta")
	inv.adicionar(&"picareta1", 1)
	certo = _espera(["picareta2", "picareta3", "picareta4"], PICARETAS, "com a primitiva") and certo
	certo = _espera(["machado1"], ["machado1"], "picareta não esconde machado") and certo
	inv.remover(&"picareta1", 1)
	inv.adicionar(&"picareta3", 1)
	certo = _espera(["picareta4"], PICARETAS, "com a de cobre") and certo
	inv.remover(&"picareta3", 1)
	certo = _espera(PICARETAS, PICARETAS, "depois de perder") and certo
	var bau := Inventario.new()
	bau.adicionar(&"picareta4", 1)
	certo = _espera(PICARETAS, PICARETAS, "a que está no baú") and certo
	inv.adicionar(&"lanca", 1)
	inv.adicionar(&"enxada", 1)
	certo = _espera([], ["lanca", "enxada"], "lança e enxada na mochila") and certo
	p.free()
	return certo

func test_na_ponta_do_mouse_ainda_e_dele() -> bool:
	await _abrir_mochila()
	p.jogador.inventario.adicionar(&"picareta2", 1)
	p.mochila.slots[0].clicado.emit(false, false)
	var certo: bool = p.jogador.inventario.preso != null
	certo = _espera(["picareta3", "picareta4"], PICARETAS, "presa no mouse") and certo
	p.free()
	return certo

func test_fabricou_a_receita_some_na_hora() -> bool:
	await _abrir_mochila()
	var inv := p.jogador.inventario
	for par: Array in [[&"graveto", 3], [&"cipo", 2], [&"pedra", 2]]:
		inv.adicionar(par[0], par[1])
	var certo := _espera(["machado1", "machado2"], ["machado1", "machado2"], "antes de fabricar")
	_cartao("machado1").botao.pressed.emit()
	certo = certo and inv.contar(&"machado1") == 1
	certo = _espera(["machado2"], ["machado1", "machado2"], "depois de fabricar") and certo
	p.free()
	return certo
