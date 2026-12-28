extends RefCounted
# Tarefa P6: fabricar gasta a mochila e depois os baús perto. A regra que não pode furar: nenhum item some nem dobra.

const CHAO := Vector3i(128, 50, 128)

var p: Principal
var j: Jogador

func _abrir() -> void:
	Jogo.semente = 12345
	Jogo.concluidos = []
	Salvar.caminho = "user://save_despensa.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Salvar.automatico = false
	Jogo.fauna.set_physics_process(false)
	Jogo.receitas = Descobertas.todas()
	j = p.jogador
	for x in range(110, 147):
		for z in range(110, 147):
			Jogo.mundo.definir_bloco(Vector3i(x, CHAO.y - 1, z), Mundo.Bloco.TERRA)
			for y in 4:
				Jogo.mundo.definir_bloco(Vector3i(x, CHAO.y + y, z), Mundo.Bloco.AR)
	j.corpo.position = Vector3(CHAO) + Vector3(0.5, 0, 0.5)
	for k in j.inventario.slots.size():
		j.inventario.slots[k] = null

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)
	Jogo.concluidos = []
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save_despensa.json"))

# Um baú que a pessoa pôs, a `x` blocos dela.
func _bau(x: int, z := 0, tem := {}) -> Bau:
	var celula := CHAO + Vector3i(x, 0, z)
	Jogo.construcao.colocar(&"bau", celula, 0)
	var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(celula))
	for id: String in tem:
		bau.inserir(StringName(id), tem[id])
	return bau

func _dar(tem: Dictionary) -> void:
	for id: String in tem:
		j.inventario.adicionar(StringName(id), tem[id])

func _receita(id: String) -> Dictionary:
	return Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == id)[0]

# Tudo o que existe: mochila, todo baú, toda máquina e o que está solto no chão.
func _soma() -> Dictionary:
	var tudo := {}
	var mais := func(id: StringName, n: int) -> void: tudo[String(id)] = tudo.get(String(id), 0) + n
	for quem: Variant in [j] + Jogo.pessoas.filter(func(q: Variant) -> bool: return q != j and q is Jogador):
		for s: Variant in quem.inventario.slots:
			if s != null:
				mais.call(s["id"], s["n"])
	for e: Estrutura in Jogo.construcao.todas():
		var peca := Jogo.fabrica.peca(e)
		if peca != null and peca.has_method("conteudo"):
			for id: StringName in peca.conteudo():
				mais.call(id, peca.conteudo()[id])
	for d in Jogo.drops.lista():
		mais.call(d.id, d.n)
	return tudo

# O de antes, menos o preço, mais o que saiu: tem que bater com o de agora, item por item.
func _fecha(antes: Dictionary, receita: Dictionary, vezes := 1) -> bool:
	var devia := antes.duplicate()
	for id: String in receita["custo"]:
		devia[id] = devia.get(id, 0) - int(receita["custo"][id]) * vezes
	if receita["exige"] != null:
		devia[receita["exige"]] = devia.get(receita["exige"], 0) - vezes
	devia[receita["saida"]] = devia.get(receita["saida"], 0) + int(receita["qtd"]) * vezes
	var agora := _soma()
	for id: String in devia.keys() + agora.keys():
		if devia.get(id, 0) != agora.get(id, 0):
			print("   ", id, ": devia ter ", devia.get(id, 0), " e tem ", agora.get(id, 0))
			return false
	return true

func _diz(certo: Array) -> bool:
	var falhou := range(certo.size()).filter(func(i: int) -> bool: return not certo[i])
	if not falhou.is_empty():
		print("   falhou: ", falhou, " de ", certo)
	return falhou.is_empty()

func test_gasta_a_mochila_e_depois_o_bau_mais_perto() -> bool:
	_abrir()
	var longe := _bau(5, 0, {"teia": 5, "cipo": 5})
	var perto := _bau(2, 0, {"teia": 1})
	_dar({"cipo": 3})
	var curativo := _receita("curativo")  # 2 teias e 1 cipó, sem mesa
	var antes := _soma()
	var somado := Despensa.contar(Despensa.baus(j))
	var certo := [somado == {&"teia": 6, &"cipo": 5}, j.interacao.fabricar(curativo) == "", _fecha(antes, curativo),
		j.inventario.contar(&"cipo") == 2, longe.slots.contar(&"cipo") == 5,  # tinha na mochila: o baú não se mexe
		perto.slots.contar(&"teia") == 0, longe.slots.contar(&"teia") == 4, j.inventario.contar(&"curativo") == 1]
	_fechar()
	return _diz(certo)

func test_a_fogueira_tambem_puxa() -> bool:
	_abrir()
	var prato := _receita("espeto_cogumelo")
	var tem := {}
	for id: String in prato["custo"]:
		tem[id] = int(prato["custo"][id])
	_bau(3, 0, tem)
	var certo := [j.interacao.fabricar(prato) != ""]  # sem fogueira perto
	Jogo.construcao.colocar(&"fogueira", CHAO + Vector3i(0, 0, 2), 0)
	var antes := _soma()
	certo.append_array([j.interacao.fabricar(prato) == "", _fecha(antes, prato)])
	_fechar()
	return _diz(certo)

func test_so_ate_oito_metros_e_so_de_bau() -> bool:
	_abrir()
	var curativo := _receita("curativo")
	_bau(10, 0, {"teia": 5, "cipo": 5})
	var antes := _soma()
	var certo := [Despensa.baus(j).is_empty(), j.interacao.fabricar(curativo) != "", _soma() == antes]
	# uma máquina do lado, cheia: não é despensa
	var tabua := _receita("tabua")
	Jogo.construcao.colocar(&"serraria", CHAO + Vector3i(2, 0, 2), 0)
	var serraria: Maquina = Jogo.fabrica.peca(Jogo.construcao.em(CHAO + Vector3i(2, 0, 2)))
	serraria.inserir(&"madeira", 20)
	certo.append_array([Despensa.baus(j).is_empty(), Craft.motivo(tabua, j.inventario, [&"workshop"], Despensa.contar(Despensa.baus(j))) != ""])
	j.corpo.position += Vector3(3, 0, 0)  # chegou a 7 m do baú
	certo.append_array([Despensa.baus(j).size() == 1, j.interacao.fabricar(curativo) == ""])
	_fechar()
	return _diz(certo)

func test_bau_do_mundo_so_depois_que_alguem_abre() -> bool:
	_abrir()
	var lugar: Vector3i = Terreno.da(Jogo.semente).ruinas.baus[0]["pos"]
	var e := Jogo.construcao.em(lugar)
	var bau: Bau = Jogo.fabrica.peca(e)
	bau.inserir(&"teia", 2)
	bau.inserir(&"cipo", 1)
	j.corpo.position = e.position + Vector3(1.2, 0, 0)
	var curativo := _receita("curativo")
	var antes := _soma()
	var certo := [Despensa.baus(j).is_empty(), j.interacao.fabricar(curativo) != "", _soma() == antes]
	p.tela_maquina.abrir(e)
	p.tela_maquina.fechar()
	certo.append_array([bau.aberto, Despensa.baus(j).size() == 1, j.interacao.fabricar(curativo) == "", _fecha(antes, curativo)])
	var outro := Bau.new()
	outro.carregar(JSON.parse_string(JSON.stringify(bau.salvar())))
	var fechado := Bau.new()
	fechado.carregar(Bau.new().salvar())
	certo.append_array([outro.aberto, not fechado.aberto, not Bau.new().salvar().has("aberto")])
	_fechar()
	return _diz(certo)

func test_quando_nao_cabe_nada_sai_de_lugar_nenhum() -> bool:
	_abrir()
	var curativo := _receita("curativo")
	var bau := _bau(2, 0, {"teia": 5, "cipo": 5})
	for k in Inventario.TAMANHO:
		j.inventario.slots[k] = {"id": &"pedra", "n": Inventario.PILHA}
	var antes := _soma()
	var certo := [j.interacao.fabricar(curativo) != "", _soma() == antes, bau.slots.contar(&"teia") == 5]
	# metade na mochila, e a saída continua sem lugar
	j.inventario.slots[0] = {"id": &"teia", "n": 50}
	antes = _soma()
	certo.append_array([j.interacao.fabricar(curativo) != "", _soma() == antes])
	_fechar()
	return _diz(certo)

func test_mochila_cheia_com_lugar_na_pilha_puxa_do_bau() -> bool:
	_abrir()
	var curativo := _receita("curativo")
	var bau := _bau(2, 0, {"teia": 5, "cipo": 5})
	for k in Inventario.TAMANHO:
		j.inventario.slots[k] = {"id": &"pedra", "n": Inventario.PILHA}
	j.inventario.slots[3] = {"id": &"curativo", "n": 1}
	var antes := _soma()
	var certo := [j.interacao.fabricar(curativo) == "", _fecha(antes, curativo), j.inventario.contar(&"curativo") == 2, bau.slots.contar(&"teia") == 3]
	_fechar()
	return _diz(certo)

# Jogar junto: a tela do outro pode estar velha, mas quem confere é o pedido, na hora.
func test_dois_no_mesmo_bau_so_um_leva() -> bool:
	_abrir()
	var outro := Jogador.new()
	outro.montar(Jogo.mundo)
	p.add_child(outro)
	Jogo.pessoas.append(outro)
	outro.corpo.position = j.corpo.position + Vector3(0, 0, 1)
	for k in outro.inventario.slots.size():
		outro.inventario.slots[k] = null
	var curativo := _receita("curativo")
	var bau := _bau(2, 0, {"teia": 2, "cipo": 1})  # dá pra um só
	var via_que_dava := Craft.motivo(curativo, outro.inventario, [], Despensa.contar(Despensa.baus(outro))) == ""
	var antes := _soma()
	var certo := [via_que_dava, j.interacao.fabricar(curativo) == "", outro.interacao.fabricar(curativo).begins_with("Falta"),
		_fecha(antes, curativo), bau.slots.contar(&"teia") == 0, outro.inventario.contar(&"curativo") == 0]
	Jogo.pessoas.erase(outro)
	_fechar()
	return _diz(certo)

func test_um_atras_do_outro_a_conta_fecha() -> bool:
	_abrir()
	var curativo := _receita("curativo")
	_bau(2, 0, {"teia": 5, "cipo": 2})
	_bau(-2, 0, {"teia": 4})
	_dar({"cipo": 2, "teia": 1})
	var antes := _soma()
	var vezes := 0
	while j.interacao.fabricar(curativo) == "" and vezes < 20:
		vezes += 1
	var certo := [vezes == 4, _fecha(antes, curativo, vezes)]  # 10 teias dão 5, mas 4 cipós dão 4
	_fechar()
	return _diz(certo)

func test_a_ferramenta_antiga_pode_estar_no_bau() -> bool:
	_abrir()
	var machado := _receita("machado2")
	var tem := {"machado1": 1}
	for id: String in machado["custo"]:
		tem[id] = int(machado["custo"][id])
	_bau(2, 0, tem)
	var antes := _soma()
	var certo := [Craft.fabricar(machado, j.inventario, [&"workshop"], Despensa.baus(j)), _fecha(antes, machado), j.inventario.contar(&"machado2") == 1]
	_fechar()
	return _diz(certo)

func test_o_pedido_confere_o_que_pede() -> bool:
	_abrir()
	_bau(2, 0, {"teia": 5, "cipo": 5})
	var nada := func(_pedido: Dictionary) -> String: return "executou"
	var certo := [Pedidos.aplicar({"tipo": &"fabricar", "quem": j, "item": j.mao(), "receita": "curativo"}, nada) == "executou",
		Pedidos.aplicar({"tipo": &"fabricar", "quem": j, "item": j.mao(), "receita": "nao_existe"}, nada) == "Pedido inválido",
		Pedidos.aplicar({"tipo": &"fabricar", "quem": j, "item": &"pedra", "receita": "curativo"}, nada) == "Item errado"]
	Jogo.receitas.erase("curativo")  # não conhece: não fabrica
	certo.append(Pedidos.aplicar({"tipo": &"fabricar", "quem": j, "item": j.mao(), "receita": "curativo"}, nada) == "Pedido inválido")
	_fechar()
	return _diz(certo)

func test_o_cartao_diz_quanto_ha_em_cada_lugar() -> bool:
	_abrir()
	_bau(2, 0, {"teia": 12})
	_dar({"teia": 3, "cipo": 1})
	var c := CartaoReceita.new(_receita("curativo"))
	Engine.get_main_loop().root.add_child(c)
	c.atualizar(j.inventario, [], Despensa.contar(Despensa.baus(j)))
	var teia: String = c._materiais["teia"].text
	var cipo: String = c._materiais["cipo"].text
	var certo := [teia.begins_with("15/2"), teia.ends_with("(12 no baú)"), not teia.contains("\n"), not teia.contains("mochila"), cipo.begins_with("1/1"), not cipo.contains("baú"), not c.botao.disabled]
	c.free()
	_fechar()
	return _diz(certo)
