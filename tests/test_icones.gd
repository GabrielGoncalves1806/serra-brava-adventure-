extends RefCounted
# Todo item e toda quest têm um desenho que abre. Imagem quebrada não reprova sozinha: o jogo só mostra o lugar vazio.

func test_todo_desenho_abre() -> bool:
	var ruins := []
	var nomes := Dados.itens.keys() + Dados.objetivos().map(func(n: Dictionary) -> String: return n["icone"]) + Caminhos.RAMOS.values().map(func(r: Dictionary) -> String: return r["icone"])
	for nome: String in nomes:
		var figura := Dados.icone(StringName(nome))
		if figura == null or figura.get_width() < 64:
			ruins.append(nome)
	if not ruins.is_empty():
		print("   sem desenho: ", ruins)
	return ruins.is_empty()
