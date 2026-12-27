extends RefCounted

func test_acoes_existem() -> bool:
	var esperadas = [
		"mover_frente", "mover_tras", "mover_esquerda", "mover_direita",
		"correr", "usar", "colocar", "interagir", "inventario",
		"largar", "camera", "pular", "defender",
	]
	for nome in esperadas:
		if not InputMap.has_action(nome):
			print("Acao ausente no InputMap: ", nome)
			return false
	return true

# "Girar" era só da visão de cima, que saiu (tarefa W47): nem a ação, nem a linha na tela de controles. O giro da construção fica.
func test_girar_da_visao_de_cima_saiu() -> bool:
	return not InputMap.has_action("girar") and not "girar" in Teclas.todas() and InputMap.has_action("girar_peca") and "girar_peca" in Teclas.todas()
