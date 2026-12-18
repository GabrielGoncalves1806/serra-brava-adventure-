extends RefCounted

func test_adicionar_e_contar() -> bool:
	var inv := Inventario.new()
	if inv.adicionar("p", 5) != 0:
		return false
	if inv.contar("p") != 5:
		return false
	return true

func test_adicionar_nao_coube() -> bool:
	var inv := Inventario.new()
	if inv.adicionar("a", 24) != 0:
		return false
	if inv.adicionar("b", 1) != 1:
		return false
	return inv.contar("a") == 24

func test_remover() -> bool:
	var inv := Inventario.new()
	inv.adicionar("a", 5)
	if not inv.remover("a", 2):
		return false
	if inv.contar("a") != 3:
		return false
	if inv.remover("a", 5):
		return false
	return true

func test_cabe() -> bool:
	var inv := Inventario.new()
	if not inv.cabe("a", 1):
		return false
	inv.adicionar("a", 24)
	if inv.cabe("a", 1):
		return false
	return true

func test_mover() -> bool:
	var inv := Inventario.new()
	inv.adicionar("a", 3)
	inv.mover(0, 1)
	if inv.contar("a") != 3:
		return false
	return true
