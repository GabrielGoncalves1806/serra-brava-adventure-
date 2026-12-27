extends RefCounted
# Toda ilha tem mato (J14).

const SEMENTE := 12345

func _mundo_com(id: String) -> Array:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(SEMENTE), Gerador.rio(SEMENTE), Terreno.da(SEMENTE).bioma, Terreno.da(SEMENTE).topo)
	for info: Dictionary in Ilhas.lista(SEMENTE):
		if info["id"] == id:
			var t := Ilha.new(info, SEMENTE).levantar().trecho
			m.por_terra(t)
			return [m, t, info]
	return []

func _relva(m: Mundo) -> Relva:
	var r := Relva.new()
	r._mundo = m
	r._semente = SEMENTE
	return r

# O caminho curto dá a mesma altura que descer do céu, também onde mexeram.
func test_o_chao_e_o_mesmo_de_antes() -> bool:
	var tudo := _mundo_com("farol")
	var m: Mundo = tudo[0]
	var meio: Vector2i = tudo[2]["centro"]
	m.definir_bloco(Vector3i(meio.x, m.nasceu(meio.x, meio.y) + 1, meio.y), Mundo.Bloco.TERRA)
	m.definir_bloco(Vector3i(meio.x + 3, m.nasceu(meio.x + 3, meio.y), meio.y), Mundo.Bloco.AR)
	var r := _relva(m)
	var erros := 0
	var com_mato := 0
	for x in range(meio.x - 24, meio.x + 24):
		for z in range(meio.y - 24, meio.y + 24):
			var y := Mundo.TAM.y
			while y > 0 and m.bloco(Vector3i(x, y - 1, z)) == Mundo.Bloco.AR:
				y -= 1
			var quer := y if m.bloco(Vector3i(x, y - 1, z)) in Relva.COM_MATO and not m.tem_coisa(Vector3i(x, y, z)) else -1
			erros += int(r._chao(x, z) != quer)
			com_mato += int(quer >= 0)
	r.free()
	m.free()
	return erros == 0 and com_mato > 300

func test_quem_chega_pede_mato_em_qualquer_ilha() -> bool:
	var fonte := FileAccess.get_file_as_string("res://scripts/nucleo/principal.gd")
	return fonte.contains("relva.somar(ilha.trecho)") and not fonte.contains('ilha.info["id"] == "canion"')

# Não mais mato por pedaço do que o campo de casa já tem: é a conta do celular.
func test_nao_pesa_mais_que_em_casa() -> bool:
	var tudo := _mundo_com("farol")
	var m: Mundo = tudo[0]
	var t: Trecho = tudo[1]
	var r := _relva(m)
	var pior := [0, 0]
	for k in 2:
		var de := Vector2i(4, 4) if k == 0 else t.origem / Mundo.CHUNK
		for cx in 8:
			for cz in 8:
				var lugares: Array[Array] = [[], [], [], [], [], [], []]
				for x in range((de.x + cx) * 16, (de.x + cx + 1) * 16):
					for z in range((de.y + cz) * 16, (de.y + cz + 1) * 16):
						var y := r._chao(x, z)
						if y >= 0:
							r._plantar(x, y, z, lugares)
				pior[k] = maxi(pior[k], lugares.reduce(func(s: int, l: Array) -> int: return s + l.size(), 0))
	r.free()
	m.free()
	if pior[1] == 0 or pior[1] > pior[0] * 1.15:
		print("pior pedaço, casa e farol: ", pior)
	return pior[1] > 0 and pior[1] <= pior[0] * 1.15
