extends RefCounted
# W8: com casa de bloco dá pra andar no telhado, mas bicho nenhum nasce em cima dela, nem dentro.

func test_ninguem_nasce_na_casa() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var m := Jogo.mundo
	var o := Vector3i(118, m.altura(124, 122), 116)
	for x in 13:
		for z in 13:
			for y in range(-6, 8):
				m.definir_bloco(o + Vector3i(x, y, z), Mundo.Bloco.AR if y >= 0 else Mundo.Bloco.GRAMA)
			if x in [0, 12] or z in [0, 12]:
				for y in 3:
					m.definir_bloco(o + Vector3i(x, y, z), Mundo.Bloco.TABUA)
			m.definir_bloco(o + Vector3i(x, 3, z), Formas.TELHA if x % 2 == 0 else int(Mundo.Bloco.TABUA))
	p.jogador._pular_pra(Vector3(20, 60, 20))
	Jogo.fauna.sorte.seed = 5
	var achou := 0
	var certo := true
	for i in 300:
		var onde: Variant = Jogo.fauna.lugar(Vector3(o) + Vector3(6.5, 0, 6.5), 0.5, 14.0, 0.0, 0.0, 9.0)
		if onde == null:
			continue
		achou += 1
		var c := Vector3i((onde as Vector3).floor()) - o
		if c.x >= 0 and c.x < 13 and c.z >= 0 and c.z < 13:
			print("   nasceu na casa, em ", c)
			certo = false
			break
	if achou < 40:
		print("   só achou ", achou, " lugares em volta")
	p.free()
	return certo and achou >= 40
