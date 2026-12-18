extends RefCounted

const TAM := 128

func test_usa_o_enum_do_mundo() -> bool:
	var constantes := (load("res://scripts/mundo/gerador.gd") as GDScript).get_script_constant_map()
	return not constantes.has("Bloco")

# Em terra: 3 de TERRA em cima, PEDRA em tudo abaixo. No mar: AGUA em cima de PEDRA.
func test_colunas_sem_buraco() -> bool:
	for semente in [12345, 777]:
		var blocos := Gerador.gerar(semente)
		for x in TAM:
			for z in TAM:
				if not _coluna_certa(blocos, x, z):
					return false
	return true

func _coluna_certa(blocos: PackedByteArray, x: int, z: int) -> bool:
	var topo := 63
	while topo > 0 and _id(blocos, x, topo, z) == Mundo.Bloco.AR:
		topo -= 1
	var no_mar := _id(blocos, x, topo, z) == Mundo.Bloco.AGUA
	if no_mar and topo != Mundo.NIVEL_AGUA or not no_mar and topo <= Mundo.NIVEL_AGUA:
		print("Altura errada em x=", x, " z=", z, ": ", topo)
		return false
	for y in range(topo + 1):
		var esperado := Mundo.Bloco.PEDRA
		if no_mar and y == topo:
			esperado = Mundo.Bloco.AGUA
		elif not no_mar and y > topo - 3:
			esperado = Mundo.Bloco.TERRA
		if _id(blocos, x, y, z) != esperado:
			print("Bloco errado em ", Vector3i(x, y, z), ": veio ", _id(blocos, x, y, z), ", esperado ", esperado)
			return false
	return true

func _id(blocos: PackedByteArray, x: int, y: int, z: int) -> int:
	return blocos[x + z * TAM + y * TAM * TAM]
