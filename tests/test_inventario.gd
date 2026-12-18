extends RefCounted

func test_empilha_ate_99_e_devolve_o_que_nao_coube() -> bool:
	var inv := Inventario.new()
	var certo: bool = inv.adicionar(&"madeira", 100) == 0 and inv.slots[0]["n"] == 99 and inv.slots[1]["n"] == 1
	certo = certo and inv.cabe(&"madeira", 24 * 99 - 100) and not inv.cabe(&"madeira", 24 * 99 - 99)
	return certo and inv.adicionar(&"madeira", 24 * 99) == 100 and inv.contar(&"madeira") == 24 * 99

func test_ferramenta_nao_empilha() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"machado1", 2)
	return inv.slots[0]["n"] == 1 and inv.slots[1]["n"] == 1

func test_remover_tudo_ou_nada() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"pedra", 5)
	return not inv.remover(&"pedra", 6) and inv.contar(&"pedra") == 5 \
		and inv.remover(&"pedra", 5) and inv.slots[0] == null

func test_mover_troca_itens_diferentes_e_junta_iguais() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"pedra", 3)
	inv.adicionar(&"madeira", 4)
	inv.mover(0, 1)
	var certo: bool = inv.slots[0]["id"] == &"madeira" and inv.slots[1]["id"] == &"pedra" and inv.slots[1]["n"] == 3
	inv.slots[5] = {"id": &"pedra", "n": 98}
	inv.mover(1, 5)
	return certo and inv.slots[5]["n"] == 99 and inv.slots[1]["n"] == 2

func test_mover_indice_invalido_nao_quebra() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"pedra", 3)
	inv.mover(0, 99)
	inv.mover(-1, 0)
	inv.mover(0, 0)
	return inv.contar(&"pedra") == 3
