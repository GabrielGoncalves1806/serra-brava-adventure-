extends RefCounted
# Tocha e lampião no chão e na parede (tarefa K4).

const Y := 34

var c: Construcao
var j: Jogador

func _montar() -> void:
	var m := Mundo.new()
	for x in range(100, 140):
		for z in range(100, 140):
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.PEDRA
	for z in range(100, 140):  # um paredão em x = 122
		for y in range(Y, Y + 5):
			m.blocos[Mundo.indice(Vector3i(122, y, z))] = Mundo.Bloco.PEDRA
	Jogo.mundo = m
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	c = Construcao.new()
	c.montar(m)
	Jogo.construcao = c
	Engine.get_main_loop().root.add_child(c)
	j = Jogador.new()
	j.montar(m)
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	j._pular_pra(Vector3(119.5, Y, 120.5))

func _limpar() -> void:
	var m := Jogo.mundo
	c.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.jogador = null
	j.free()
	m.free()

func _mirar(bloco: Vector3i, face: Vector3i) -> Dictionary:
	j.alvo = {"bloco": bloco, "normal": face, "objeto": null}
	return j.alvo

func test_no_chao_e_na_parede_pelo_clique() -> bool:
	_montar()
	j.inventario.adicionar(&"tocha", 3)
	var certo := j.acoes.colocar(_mirar(Vector3i(118, Y - 1, 121), Vector3i.UP), j) == ""
	var chao := c.em(Vector3i(118, Y, 121))
	certo = certo and chao != null and chao.tipo == "tocha" and chao.giro < 4 and not Jogo.mundo.barra(Vector3i(118, Y, 121))
	certo = certo and j.acoes.colocar(_mirar(Vector3i(122, Y + 1, 121), Vector3i.LEFT), j) == ""
	var parede := c.em(Vector3i(121, Y + 1, 121))
	certo = certo and parede != null and parede.giro >= 4 and Construcao.LADOS[parede.giro - 4] == Vector3i.RIGHT and j.inventario.contar(&"tocha") == 1
	# no teto não prende, e não gasta
	Jogo.mundo.definir_bloco(Vector3i(118, Y + 3, 118), Mundo.Bloco.PEDRA)
	certo = certo and j.acoes.colocar(_mirar(Vector3i(118, Y + 3, 118), Vector3i.DOWN), j) != "" and j.inventario.contar(&"tocha") == 1
	_limpar()
	return certo

func test_tirou_o_apoio_ela_cai() -> bool:
	_montar()
	c.colocar(&"tocha", Vector3i(121, Y + 1, 121), 4 + Construcao.LADOS.find(Vector3i.RIGHT))
	c.colocar(&"lampiao", Vector3i(121, Y + 1, 124), 4 + Construcao.LADOS.find(Vector3i.RIGHT))
	Jogo.mundo.definir_bloco(Vector3i(122, Y + 1, 121), Mundo.Bloco.AR)
	var certo := c.em(Vector3i(121, Y + 1, 121)) == null and c.em(Vector3i(121, Y + 1, 124)) != null
	var caiu := Jogo.drops.lista()
	certo = certo and caiu.size() == 1 and caiu[0].id == &"tocha"
	_limpar()
	return certo

func test_salva_na_parede_e_pega_com_e() -> bool:
	_montar()
	var p := Vector3i(121, Y + 1, 121)
	c.colocar(&"tocha", p, 4 + Construcao.LADOS.find(Vector3i.RIGHT))
	c.carregar(JSON.parse_string(JSON.stringify(c.salvar())))
	var certo := c.em(p) != null and c.em(p).giro == 4 + Construcao.LADOS.find(Vector3i.RIGHT)
	certo = certo and c.em(p).texto_acao() == "Pegar tocha"
	c.em(p).interagir(j)
	certo = certo and c.em(p) == null and j.inventario.contar(&"tocha") == 1 and Jogo.drops.lista().is_empty()
	_limpar()
	return certo

func test_lampiao_alumia_mais_que_tocha() -> bool:
	_montar()
	c.colocar(&"tocha", Vector3i(110, Y, 110), 0)
	c.colocar(&"lampiao", Vector3i(114, Y, 110), 0)
	var alcance := {}
	for tipo: String in ["tocha", "lampiao"]:
		var e: Estrutura = c.todas().filter(func(x: Estrutura) -> bool: return x.tipo == tipo)[0]
		alcance[tipo] = e.find_children("*", "OmniLight3D", true, false).map(func(l: OmniLight3D) -> float: return l.omni_range).max()
	_limpar()
	return alcance["lampiao"] > alcance["tocha"] * 1.2 and alcance["tocha"] >= 7.0

func test_cristal_so_no_fundo_e_vira_lampiao() -> bool:
	var certo := true
	for semente: int in [1, 777, 12345, 99147]:
		var t := Terreno.da(semente)
		var andar := [0, 0, 0]
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			if o["tipo"] is String and o["tipo"] == "cristal_luz":
				andar[t.cavernas.vazios.get(Mundo.indice(o["pos"]), 0)] += 1
		if andar[0] > 0 or andar[2] < 8 or andar[1] > andar[2]:
			print("Semente ", semente, ": cristais por andar ", andar)
			certo = false
	var inv := Inventario.new()
	inv.adicionar(&"cristal", 2)
	inv.adicionar(&"lingote_ferro", 1)
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == "lampiao")[0]
	return certo and Craft.fabricar(receita, inv, [&"workshop"]) and inv.contar(&"lampiao") == 1

# O cristal é luz fria: não esquenta na neve como a tocha.
func test_lampiao_nao_esquenta() -> bool:
	return Dados.item(&"lampiao").has("light") and not Dados.item(&"lampiao").has("quente") and Dados.item(&"tocha").has("quente")
