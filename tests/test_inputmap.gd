extends RefCounted

func test_acoes_existem() -> bool:
	var esperadas = [
		"mover_frente", "mover_tras", "mover_esquerda", "mover_direita",
		"correr", "usar", "colocar", "interagir", "inventario",
		"largar", "camera", "girar", "pular", "defender",
	]
	for nome in esperadas:
		if not InputMap.has_action(nome):
			print("Acao ausente no InputMap: ", nome)
			return false
	return true
