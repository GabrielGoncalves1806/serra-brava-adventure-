extends RefCounted
# Tocha presa só faz sombra onde o aparelho aguenta (L26).

func _luz(p: Vector3i) -> OmniLight3D:
	return Jogo.construcao.em(p).find_children("*", "OmniLight3D", true, false)[0]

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
