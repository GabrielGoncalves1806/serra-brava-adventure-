extends RefCounted
# A mesa de pedreiro: cedo, barata, e a única que corta bloco. A casa é de bloco (W7); as peças prontas saíram da lista, e quem tem não perde nada.

const PRONTAS := {"fundacao": {"madeira": 2, "pedra": 6}, "piso": {"madeira": 3}, "piso_escada": {"madeira": 5}, "parede": {"madeira": 3}, "parede_porta": {"madeira": 4},
	"parede_janela": {"madeira": 4}, "telhado": {"madeira": 4}}  # e o que cada uma custava
const CEDO := ["graveto", "cipo", "pedra", "madeira", "terra"]

func _receita(id: String) -> Dictionary:
	for r: Dictionary in Dados.receitas():
		if r["id"] == id:
			return r
	return {}

func _certo(nome: String, vale: bool, extra: Variant = "") -> bool:
	if not vale:
		print("   ", nome, " ", extra)
	return vale

func test_a_mesa_sai_no_comeco() -> bool:
	var r := _receita("mesa_pedreiro")
	return not r.is_empty() and r["estacao"] == "" and r["custo"].keys().all(func(id: String) -> bool: return id in CEDO)

# Tudo que é de obra se faz, na mesa ou na fornalha, tem explicação e gasta o que diz.
func test_tudo_que_se_assenta_se_faz() -> bool:
	var certo := true
	for item: StringName in Acoes.SOLTOS.keys() + [&"porta"]:
		if item in [&"terra", &"barro", &"pedra", &"areia", &"terra_vermelha"]:
			continue
		var r := _receita(String(item))
		certo = _certo("receita", not r.is_empty() and r["estacao"] in ["mason", "furn"] and r["desc"] != "" and Mochila._tem_uso(r) and Mochila.categoria(r) == "Construções", item) and certo
		if r.is_empty() or r["estacao"] == "furn":
			continue
		var inv := Inventario.new()
		for c: String in r["custo"]:
			inv.adicionar(StringName(c), int(r["custo"][c]))
		certo = _certo("fabrica", Craft.motivo(r, inv, []) == "Precisa de uma mesa de pedreiro perto" and Craft.fabricar(r, inv, [&"mason"]) and inv.contar(item) == int(r["qtd"]), item) and certo
	return certo

# Uma casa de 8 × 7 com piso, telhado, porta e quatro janelas sai com umas dez árvores.
func test_a_casa_simples_e_barata() -> bool:
	var quanto := {"bloco_tabua": 26 * 3 + 30, "telha": 64, "porta": 1, "janela": 4}
	var soma := {}
	for id: String in quanto:
		var r := _receita(id)
		for c: String in r["custo"]:
			soma[c] = soma.get(c, 0) + ceili(float(quanto[id]) / r["qtd"]) * int(r["custo"][c])
	return _certo("custo", soma["madeira"] <= 55 and soma["madeira"] >= 25 and soma.get("vidro", 0) == 2, soma)

# Cortar e juntar não faz material aparecer do nada.
func test_cortar_nao_rende() -> bool:
	var certo := true
	for n in 4:
		var inteiro: String = Acoes.quebra(Cortes.DE_QUE[n])[1]
		for v: int in [0, Cortes.ESCADA]:
			var r := _receita(Acoes.quebra(Cortes.numero(Cortes.DE_QUE[n], v))[1])
			certo = _certo("corte", r["custo"] == {inteiro: 1.0} and r["qtd"] == (2 if v == 0 else 1), r) and certo
	return certo

func test_as_prontas_sairam_da_lista_e_devolvem_o_material() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var certo := true
	var q := Vector3i(70, 45, 70)
	for x in range(-3, 9):
		for z in range(-3, 9):
			for y in range(0, 12):
				Jogo.mundo.blocos[Mundo.indice(q + Vector3i(x, y, z))] = Mundo.Bloco.AR
			Jogo.mundo.blocos[Mundo.indice(q + Vector3i(x, -1, z))] = Mundo.Bloco.TERRA
	for id: String in PRONTAS:
		certo = _certo("fora da lista", _receita(id).is_empty() and Dados.itens.has(id), id) and certo
		Jogo.construcao.colocar(StringName(id), q + Vector3i(1, 0, 1), 0)
		var antes := Jogo.drops.lista().size()
		var e := Jogo.construcao.no_canto(q + Vector3i(1, 0, 1))
		e.vida = 1
		e.golpear(&"")
		var caiu := {}
		for d: Drop in Jogo.drops.lista().slice(antes):
			caiu[String(d.id)] = caiu.get(String(d.id), 0) + d.n
		certo = _certo("devolve", caiu == PRONTAS[id], [id, caiu]) and certo
	p.free()
	return certo

# O barro do pântano vira tijolo, a pedra vira vidro, e o que já se fundia continua na mesma ordem.
func test_a_fornalha_faz_tijolo_e_vidro() -> bool:
	var saem := Maquina.receitas("fornalha").map(func(r: Dictionary) -> String: return r["sai"].keys()[0])
	var certo := _certo("ordem", saem.slice(0, 4) == ["bronze", "lingote_estanho", "lingote_ferro", "lingote_cobre"] and saem[-1] == "carvao" and saem.has("tijolo_barro") and saem.has("vidro"), saem)
	certo = _certo("o pântano solta barro", Acoes.quebra(Mundo.Bloco.LAMA)[1] == &"barro" and Acoes.SOLTOS[&"barro"] == Mundo.Bloco.LAMA) and certo
	return _certo("desenho", Modelos.item(&"barro").get_faces().size() > 0) and certo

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
