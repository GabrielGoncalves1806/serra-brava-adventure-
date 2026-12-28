extends RefCounted
# As etiquetas dos itens (tarefa Q12): todo item tem, só da lista, e nenhuma sobra.

const DE_UM_SO := ["minerio/", "triturado/", "lingote/"]  # cada metal tem um só de cada: o nome é que serve, pra um filtro de amanhã

func test_todo_item_tem_e_so_da_lista() -> bool:
	var certo := not Dados.etiquetas.is_empty()
	for id: String in Dados.itens:
		var tem: Array = Dados.itens[id].get("tags", [])
		if tem.is_empty():
			print(id, ": sem etiqueta")
			certo = false
		for t: String in tem:
			if not t in Dados.etiquetas or not t.get_slice("/", 0) in Dados.etiquetas:
				print(id, ": ", t, " não está na lista")
				certo = false
			if t.contains("/") and t.get_slice("/", 0) in tem:
				print(id, ": ", t, " já diz a geral")
				certo = false
	return certo

func test_nenhuma_sobra_nem_repete() -> bool:
	var certo := true
	for t: String in Dados.etiquetas:
		var quantos := Dados.com_tag(t).size()
		if Dados.etiquetas.count(t) != 1 or quantos == 0 or quantos == 1 and not DE_UM_SO.any(func(de: String) -> bool: return t.begins_with(de)):
			print(t, ": ", quantos, " item")
			certo = false
	return certo

func test_a_especifica_vale_a_geral() -> bool:
	return Dados.tags(&"ferro") == (["minerio", "minerio/ferro", "metal", "metal/ferro"] as Array[String]) and Dados.tem_tag(&"machado2", "ferramenta") and Dados.tem_tag(&"machado2", "ferramenta/machado") \
		and not Dados.tem_tag(&"machado2", "ferramenta/picareta") and Dados.com_tag("metal/ferro") == ([&"ferro", &"lingote_ferro", &"ferro_triturado"] as Array[StringName]) \
		and Dados.tags(&"nao_existe").is_empty() and not Dados.tem_tag(&"", "minerio")

# O que é de um jeito no jogo tem a etiqueta daquele jeito.
func test_a_etiqueta_diz_a_verdade() -> bool:
	var certo := true
	for id: String in Dados.itens:
		var item: Dictionary = Dados.itens[id]
		var deve := {"acessorio": item.has("acessorio"), "luz": item.has("light"), "combustivel": item.has("queima"), "planta/semente": item.has("seed"), "planta/adubo": item.has("aduba"),
			"arma/flecha": item.has("flecha"), "roupa/armadura": item.get("tool", "") == "armor", "escudo": item.get("tool", "") == "shield", "arma/espada": item.get("tool", "") == "sword",
			"ferramenta/machado": item.get("tool", "") == "axe", "ferramenta/picareta": item.get("tool", "") == "pick", "planta/muda": Pomar.MUDAS.has(StringName(id)), "trofeu": Trofeus.tem(StringName(id)) and id.begins_with("trofeu_")}
		for t: String in deve:
			if Dados.tem_tag(StringName(id), t) != deve[t]:
				print(id, ": ", t, " devia ser ", deve[t])
				certo = false
		if item.has("food") and not (Dados.tem_tag(StringName(id), "comida") or Dados.tem_tag(StringName(id), "remedio")):
			print(id, ": é de comer")
			certo = false
	return certo
