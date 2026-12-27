extends RefCounted
# Tocha presa só faz sombra onde o aparelho aguenta (L26).

func _luz(p: Vector3i) -> OmniLight3D:
	return Jogo.construcao.em(p).find_children("*", "OmniLight3D", true, false)[0]

# O8: a luz nasce longe da parede, em todos os lados, e a própria tocha não entra na sombra dela.
func test_a_luz_sai_da_parede_e_a_tocha_nao_se_tapa() -> bool:
	var certo := true
	for id: String in ["tocha", "lampiao"]:
		for dir in range(0, 8):
			var e := Estrutura.new()
			e.giro = dir
			e.configurar(id, Vector3i.ZERO)
			Engine.get_main_loop().root.add_child(e)
			var luz: OmniLight3D = e.find_children("*", "OmniLight3D", true, false)[0]
			var p := luz.global_position - Vector3(0.5, 0, 0.5)
			certo = certo and e._malha.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and p.y > 0.3 and p.y < 1.3
			if dir >= 4:
				var da_parede := 0.5 - p.dot(Vector3(Construcao.LADOS[dir - 4]))
				certo = certo and da_parede > (0.55 if id == "tocha" else 0.4) and da_parede < 0.95
			else:
				certo = certo and Vector2(p.x, p.z).length() < 0.01
			if not certo:
				print(id, " ", dir, " ", p)
			e.free()
	return certo

func test_leve_sem_sombra_e_troca_na_hora() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	for x in range(60, 68):
		Jogo.mundo.definir_bloco(Vector3i(x, 44, 62), Mundo.Bloco.TERRA)
	var certo := true
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.ALTA])
	Jogo.construcao.colocar(&"tocha", Vector3i(61, 45, 62), 0)
	certo = certo and _luz(Vector3i(61, 45, 62)).shadow_enabled
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.LEVE])
	Jogo.construcao.colocar(&"lampiao", Vector3i(63, 45, 62), 0)
	certo = certo and not _luz(Vector3i(61, 45, 62)).shadow_enabled and not _luz(Vector3i(63, 45, 62)).shadow_enabled
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.MEDIA])
	certo = certo and _luz(Vector3i(61, 45, 62)).shadow_enabled and _luz(Vector3i(63, 45, 62)).shadow_enabled
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.ALTA])
	p.free()
	return certo
