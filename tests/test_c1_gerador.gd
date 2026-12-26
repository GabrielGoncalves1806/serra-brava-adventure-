extends RefCounted

const TAM := Mundo.TAM.x
const MINERIOS := [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.CARVAO]

func test_usa_o_enum_do_mundo() -> bool:
	var constantes := (load("res://scripts/mundo/gerador.gd") as GDScript).get_script_constant_map()
	return not constantes.has("Bloco")

# Em terra: 3 da cobertura do bioma em cima, PEDRA (ou minério) em tudo abaixo. Na água: AGUA em cima de PEDRA.
# O tijolo das ruínas vem por cima do terreno: só o que está no plano delas é pulado.
func test_colunas_sem_buraco() -> bool:
	for semente in [12345, 777]:
		var blocos := Gerador.gerar(semente)
		var vazios := Terreno.da(semente).cavernas.vazios
		var ruinas := Terreno.da(semente).ruinas.blocos
		var chao := Terreno.da(semente).topo
		for x in TAM:
			for z in TAM:
				if not _coluna_certa(blocos, x, z, vazios, Terreno.da(semente).cavernas.rampas, ruinas, chao[x + z * TAM]):
					return false
	return true

func _coluna_certa(blocos: PackedByteArray, x: int, z: int, vazios: Dictionary, rampas: Dictionary, ruinas: Dictionary, chao: int) -> bool:
	var topo := 63
	while topo > 0 and (_id(blocos, x, topo, z) == Mundo.Bloco.AR or topo > chao and ruinas.has(Mundo.indice(Vector3i(x, topo, z)))):  # parede; o piso fica na altura do chão
		topo -= 1
	var no_mar := _id(blocos, x, topo, z) == Mundo.Bloco.AGUA
	if no_mar and topo != Mundo.NIVEL_AGUA or not no_mar and topo < Mundo.NIVEL_AGUA and not rampas.has(x + z * TAM):  # a margem do rio fica rente à água
		print("Altura errada em x=", x, " z=", z, ": ", topo)
		return false
	for y in range(topo + 1):
		if vazios.has(Mundo.indice(Vector3i(x, y, z))):
			continue  # caverna
		if ruinas.has(Mundo.indice(Vector3i(x, y, z))):
			continue
		var esperado := Mundo.Bloco.PEDRA
		if no_mar and y == topo:
			esperado = Mundo.Bloco.AGUA
		elif not no_mar and y > topo - 3:
			if not _id(blocos, x, y, z) in [Mundo.Bloco.TERRA, Mundo.Bloco.PEDRA, Mundo.Bloco.NEVE, Mundo.Bloco.LAMA]:
				return false
			continue
		if _id(blocos, x, y, z) != esperado and not (esperado == Mundo.Bloco.PEDRA and _id(blocos, x, y, z) in MINERIOS):
			print("Bloco errado em ", Vector3i(x, y, z), ": veio ", _id(blocos, x, y, z), ", esperado ", esperado)
			return false
	return true

func _id(blocos: PackedByteArray, x: int, y: int, z: int) -> int:
	return blocos[x + z * TAM + y * TAM * TAM]

func test_ninguem_nasce_preso() -> bool:
	var certo := true
	for semente in [1, 2, 3, 12345, 777, 99999]:
		var m := Mundo.new()
		m.iniciar(Gerador.gerar(semente))
		var alturas := PackedInt32Array()
		for i in TAM * TAM:
			alturas.append(m.altura(i % TAM, i / TAM))
		m.free()
		var visto := {Vector2i(Mundo.MEIO, Mundo.MEIO): true}
		var fila: Array[Vector2i] = [Vector2i(Mundo.MEIO, Mundo.MEIO)]
		while not fila.is_empty():
			var a: Vector2i = fila.pop_back()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var b := a + d
				if b.x >= 0 and b.y >= 0 and b.x < TAM and b.y < TAM and not visto.has(b) \
						and alturas[b.x + b.y * TAM] <= alturas[a.x + a.y * TAM] + 1:
					visto[b] = true
					fila.append(b)
		if visto.size() < TAM * TAM * 0.95:
			print("Semente ", semente, ": só alcança ", visto.size(), " posições")
			certo = false
	return certo
