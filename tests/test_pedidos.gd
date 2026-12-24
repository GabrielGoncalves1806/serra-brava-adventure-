extends RefCounted
# Quebrar e colocar são pedidos: recusado, não muda o mundo nem gasta nada.

const PE := Vector3i(64, 31, 64)  # onde o jogador está

func _preparar() -> Jogador:
	var m := Mundo.new()
	m.definir_bloco(PE + Vector3i.DOWN, Mundo.Bloco.PEDRA)
	var j := Jogador.new()
	j.montar(m)
	j.corpo.position = Vector3(PE) + Vector3(0.5, 0, 0.5)
	Jogo.mundo = m
	Jogo.jogador = j
	Jogo.inventario = j.inventario
	Jogo.drops = Drops.new()
	j.inventario.adicionar(&"terra", 3)
	return j

func _limpar(j: Jogador) -> void:
	var m := j.corpo.mundo
	Jogo.drops.free()
	Jogo.jogador = null
	j.free()
	m.free()

func _alvo(j: Jogador, desvio: Vector3i, bloco := Mundo.Bloco.TERRA) -> Dictionary:
	j.corpo.mundo.definir_bloco(PE + desvio, bloco)
	return {"bloco": PE + desvio, "normal": Vector3i.UP, "objeto": null}

func test_perto_coloca_gastando_um_e_quebra() -> bool:
	var j := _preparar()
	var alvo := _alvo(j, Vector3i(2, -1, 0))
	var certo := j.acoes.colocar(alvo, j) == "" and j.inventario.contar(&"terra") == 2
	certo = certo and Jogo.mundo.solido(PE + Vector3i(2, 0, 0))
	alvo["bloco"] = PE + Vector3i(2, 0, 0)
	for i in 3:
		certo = certo and j.acoes.golpear(alvo, j) == ""
	certo = certo and not Jogo.mundo.solido(PE + Vector3i(2, 0, 0))
	_limpar(j)
	return certo

func test_longe_e_recusado_e_nao_gasta() -> bool:
	var j := _preparar()
	var alvo := _alvo(j, Vector3i(8, -1, 0))
	var certo := j.acoes.colocar(alvo, j) != "" and j.inventario.contar(&"terra") == 3
	certo = certo and not Jogo.mundo.solido(PE + Vector3i(8, 0, 0))
	for i in 10:
		certo = certo and j.acoes.golpear(alvo, j) != ""
	certo = certo and Jogo.mundo.solido(alvo["bloco"]) and Jogo.drops.lista().is_empty()
	_limpar(j)
	return certo

# Quem pede diz com que item; quem atende confere. Pedido recusado nem chega a ser executado.
func test_item_que_nao_esta_na_mao_e_pedido_de_ninguem_nao_executam() -> bool:
	var j := _preparar()
	var alvo := _alvo(j, Vector3i(2, -1, 0))
	var vezes := [0]
	var executar := func(_p: Dictionary) -> String:
		vezes[0] += 1
		return ""
	var pedido := {"tipo": &"colocar", "celula": alvo["bloco"], "face": Vector3i.UP, "item": &"terra", "quem": j}
	var certo: bool = Pedidos.aplicar(pedido, executar) == "" and vezes[0] == 1
	for troca: Array in [["item", &"fogueira"], ["quem", null], ["tipo", &"voar"]]:
		var errado := pedido.duplicate()
		errado[troca[0]] = troca[1]
		if Pedidos.aplicar(errado, executar) == "" or vezes[0] != 1:
			print("aceitou ", troca)
			certo = false
	_limpar(j)
	return certo

# De cima dá pra mirar um bloco no limite cujo lugar vazio fica um pouco além. Sempre pôde.
func test_o_alcance_e_ate_o_bloco_mirado() -> bool:
	var j := _preparar()
	var alvo := _alvo(j, Vector3i(5, 3, 2))
	var ate := (Vector3(alvo["bloco"]) + Vector3.ONE * 0.5).distance_to(j.corpo.position + Vector3.UP)
	var problema := j.acoes.colocar(alvo, j)
	if ate > Jogador.ALCANCE or problema != "":
		print("bloco a %.2f m: %s" % [ate, problema])
	var certo := ate <= Jogador.ALCANCE and problema == "" and j.inventario.contar(&"terra") == 2
	_limpar(j)
	return certo
