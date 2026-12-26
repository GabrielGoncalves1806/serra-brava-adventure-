extends RefCounted
# As espadas (tarefa L2): dano e alcance vêm dos dados, uma gasta a outra, e nenhuma corta nem minera.

const PE := Vector3i(64, 31, 64)  # onde o jogador está
const ESPADAS: Array[StringName] = [&"espada_cobre", &"espada_bronze", &"espada_ferro"]

func _receita(id: StringName) -> Dictionary:
	for r: Dictionary in Dados.receitas():
		if r["id"] == String(id):
			return r
	return {}

func test_golpes_pra_matar_cada_bicho() -> bool:
	# coelho, cervo, javali, lobo; sem contar o golpe forte da espada (test_dano conta)
	var tabela := {&"": [2, 3, 17, 15], &"machado1": [1, 2, 7, 6], &"machado4": [1, 1, 5, 5], &"picareta2": [1, 2, 7, 6], &"enxada": [2, 2, 12, 10],
		&"lanca": [1, 1, 4, 3], &"espada_cobre": [1, 1, 5, 4], &"espada_bronze": [1, 1, 3, 3], &"espada_ferro": [1, 1, 2, 2]}
	var certo := true
	for arma: StringName in tabela:
		var veio := ["coelho", "cervo", "javali", "lobo"].map(func(b: String) -> int:
			return ceili(Dados.const_("animais_vida")[b] / Acoes.dano_em_bicho(arma)))
		if veio != tabela[arma]:
			print("'", arma, "' mata em ", veio, ", era ", tabela[arma])
			certo = false
	return certo

func test_arma_nova_so_com_dados() -> bool:
	Dados.itens["arma_de_teste"] = {"n": "Teste", "tool": "sword", "tier": 9, "dano": 9.5, "alcance": 4.25}
	var certo := is_equal_approx(Acoes.dano_em_bicho(&"arma_de_teste"), 9.5) and is_equal_approx(Acoes.alcance_em_bicho(&"arma_de_teste"), 4.25)
	Dados.itens.erase("arma_de_teste")
	return certo

func test_cada_espada_gasta_a_anterior() -> bool:
	var inv := Inventario.new()
	var certo := true
	for i in 3:
		var r := _receita(ESPADAS[i])
		if r.is_empty():
			print("sem receita de ", ESPADAS[i])
			return false
		for id: String in r["custo"]:
			inv.adicionar(StringName(id), int(r["custo"][id]))
		if i > 0:
			inv.remover(ESPADAS[i - 1], 1)
			certo = certo and Craft.motivo(r, inv, []) != ""
			inv.adicionar(ESPADAS[i - 1], 1)
			certo = certo and Craft.superada(_receita(ESPADAS[i - 1]), inv)
		certo = Craft.fabricar(r, inv) and certo
		for k in 3:
			certo = certo and inv.contar(ESPADAS[k]) == int(k == i)
	return certo

func test_nao_corta_nem_minera() -> bool:
	var m := Mundo.new()
	m.definir_bloco(PE + Vector3i.DOWN, Mundo.Bloco.PEDRA)
	var j := Jogador.new()
	j.montar(m)
	j.corpo.position = Vector3(PE) + Vector3(0.5, 0, 0.5)
	Jogo.mundo = m
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	Jogo.drops = Drops.new()
	j.inventario.slots[0] = {"id": &"espada_ferro", "n": 1}
	j.selecionar(0)
	var certo := true
	for tipo: String in ["arvore", "pedra", "veio_cobre"]:
		var o := ObjetoMundo.new()
		o.configurar(tipo, PE + Vector3i(2, 0, 0))
		o.fincar(m)
		for i in 40:
			j.acoes.golpear({"bloco": o.celula, "normal": Vector3i.LEFT, "objeto": o}, j)
		if o.vida != ObjetoMundo.TIPOS[tipo]["vida"]:
			print("a espada tirou de ", tipo, ": ficou ", o.vida)
			certo = false
		o.arrancar()
	for bloco: int in [Mundo.Bloco.TERRA, Mundo.Bloco.PEDRA, Mundo.Bloco.NEVE]:
		var p := PE + Vector3i(0, 0, 2)
		m.definir_bloco(p, bloco)
		for i in 40:
			j.acoes.golpear({"bloco": p, "normal": Vector3i.UP, "objeto": null}, j)
		if m.bloco(p) != bloco:
			print("a espada quebrou o bloco ", bloco)
			certo = false
	var graveto := ObjetoMundo.new()
	graveto.configurar("graveto", PE + Vector3i(0, 0, -2))
	graveto.fincar(m)
	j.acoes.golpear({"bloco": graveto.celula, "normal": Vector3i.UP, "objeto": graveto}, j)
	certo = certo and j.inventario.contar(&"graveto") == 1
	Jogo.drops.free()
	Jogo.jogador = null
	j.free()
	m.free()
	return certo
