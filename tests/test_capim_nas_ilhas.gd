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

# Na Leve, a mata de fora já desenha tanto quanto o celular aguenta.
func test_na_leve_a_mata_de_fora_fica_sem() -> bool:
	var tudo := _mundo_com("farol")
	var m: Mundo = tudo[0]
	var t: Trecho = tudo[1]
	var r := _relva(m)
	for f: Array in Relva.FLORES:
		r._malhas.append(Modelos.tingida("flor", {f[0]: f[1]}))
	for nome: String in ["junco", "nenufar", "samambaia"]:
		r._malhas.append(Modelos.malha(nome))
	var de_mata := []
	var outros := [Vector2i(8, 8)]  # um de casa
	for x in t.lado.x / 16:
		for z in t.lado.y / 16:
			var c := t.origem / 16 + Vector2i(x, z)
			var mata := m.bioma(Vector3(c.x * 16 + 8, 0, c.y * 16 + 8)) == Terreno.Bioma.MATA
			(de_mata if mata else outros).append(c)
	for x in 16:
		for z in 16:
			if m.bioma(Vector3(x * 16 + 8, 0, z * 16 + 8)) == Terreno.Bioma.MATA and outros[-1] != Vector2i(x, z) and outros.size() < 80:
				outros.append(Vector2i(x, z))  # e a mata de casa, que segue como era
	var a_vista := func(lista: Array) -> Array: return lista.map(func(c: Vector2i) -> bool: return r._tufos[c].all(func(g: MultiMeshInstance3D) -> bool: return g.visible))
	r.ver_ate(24.0, 0.6)
	for c: Vector2i in de_mata + outros:
		r._refazer(c)
	var certo := [de_mata.size() > 3, a_vista.call(de_mata).count(true) == 0, a_vista.call(outros).count(false) == 0]
	r.ver_ate(80.0, 1.0)  # trocou de qualidade no meio do jogo
	certo.append(a_vista.call(de_mata).count(false) == 0)
	r.ver_ate(24.0, 0.6)
	certo.append(a_vista.call(de_mata).count(true) == 0)
	r.ver_ate(80.0, 1.0)
	r.free()
	m.free()
	if certo.has(false):
		print(certo)
	return not certo.has(false)
