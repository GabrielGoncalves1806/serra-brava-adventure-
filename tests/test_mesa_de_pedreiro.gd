extends RefCounted
# A mesa de pedreiro (L23): cedo, barata, e a única que faz peça de casa.

const PECAS := ["fundacao", "piso", "piso_escada", "parede", "parede_porta", "parede_janela", "telhado"]
const CEDO := ["graveto", "cipo", "pedra", "madeira", "terra"]

func _receita(id: String) -> Dictionary:
	for r: Dictionary in Dados.receitas():
		if r["id"] == id:
			return r
	return {}

func test_a_mesa_sai_no_comeco() -> bool:
	var r := _receita("mesa_pedreiro")
	return not r.is_empty() and r["estacao"] == "" and r["requer_objetivo"] == "" and r["custo"].keys().all(func(id: String) -> bool: return id in CEDO)

func test_peca_so_na_mesa_e_so_com_madeira_e_pedra() -> bool:
	var certo := true
	for id: String in PECAS:
		var r := _receita(id)
		if r.is_empty() or r["estacao"] != "mason" or r["requer_objetivo"] != "" or r["desc"] == "" or not r["custo"].keys().all(func(c: String) -> bool: return c in ["madeira", "pedra"]):
			print("receita errada: ", id)
			certo = false
			continue
		var inv := Inventario.new()
		for c: String in r["custo"]:
			inv.adicionar(StringName(c), int(r["custo"][c]))
		certo = certo and Craft.motivo(r, inv, []) == "Precisa de uma mesa de pedreiro perto"
		certo = certo and Craft.fabricar(r, inv, [&"mason"]) and inv.contar(StringName(id)) == 1 and inv.contar(&"madeira") == 0
	return certo and Craft.visiveis([], &"mason").size() >= PECAS.size()

# Um cômodo: fundação, quatro paredes e telhado, com o que se junta em uns minutos.
func test_casa_pequena_e_barata() -> bool:
	var soma := {}
	for par: Array in [["fundacao", 1], ["parede", 2], ["parede_porta", 1], ["parede_janela", 1], ["telhado", 1]]:
		var custo: Dictionary = _receita(par[0]).get("custo", {"madeira": 999})
		for c: String in custo:
			soma[c] = soma.get(c, 0) + int(custo[c]) * par[1]
	print("   um cômodo: ", soma)
	return soma["madeira"] <= 25 and soma["pedra"] <= 12

func test_a_mesa_abre_perto() -> bool:
	var m := Mundo.new()
	m.blocos[Mundo.indice(Vector3i(60, 39, 60))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	var certo := Jogo.construcao.pode_colocar(&"mesa_pedreiro", Vector3i(60, 40, 60)) == ""
	Jogo.construcao.colocar(&"mesa_pedreiro", Vector3i(60, 40, 60), 0)
	certo = certo and Jogo.construcao.estacoes_perto(Vector3(62, 40, 60)) == [&"mason"] and Jogo.construcao.em(Vector3i(60, 40, 60)).texto_acao() == "Usar mesa de pedreiro"
	Jogo.construcao.free()
	Jogo.construcao = null
	m.free()
	return certo
