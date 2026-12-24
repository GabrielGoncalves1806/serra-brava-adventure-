extends RefCounted
# Tudo em que se bate tem som de golpe e de quebra, e todo som da lista tem arquivo.

func test_tudo_que_apanha_tem_som() -> bool:
	var certo := true
	for tipo: String in ObjetoMundo.TIPOS.keys() + Estrutura.ESTRUTURAS.keys():
		var dados: Dictionary = Estrutura.ESTRUTURAS.get(tipo, ObjetoMundo.TIPOS.get(tipo, {}))
		if not dados.has("vida"):
			continue
		var material: String = Sons.MATERIAL.get(tipo, tipo)
		for nome: String in ["golpe_" + material, "quebra_" + ("pedra" if material == "metal" else material)]:
			if not Sons.LISTA.has(nome):
				print(tipo, " não tem som: ", nome)
				certo = false
	return certo

func test_todo_som_tem_arquivo() -> bool:
	var certo := true
	for nome: String in Sons.LISTA:
		for i in int(Sons.LISTA[nome][0]):
			if not ResourceLoader.exists("res://assets/sons/%s_%d.wav" % [nome, i + 1]):
				print("falta ", nome, "_", i + 1)
				certo = false
	for tipo: String in Engenho.SOM:
		if not ResourceLoader.exists("res://assets/sons/%s.ogg" % Engenho.SOM[tipo][0]):
			print("falta o laço de ", tipo)
			certo = false
	return certo

# Bate de verdade em cada construção, com o som ligado.
func test_bater_em_cada_construcao() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var y := 45
	var certo := true
	for x in range(60, 68):
		for z in range(60, 68):
			Jogo.mundo.definir_bloco(Vector3i(x, y - 1, z), Mundo.Bloco.TERRA)
	for tipo: String in Estrutura.ESTRUTURAS:
		Jogo.construcao.colocar(StringName(tipo), Vector3i(62, y, 62), 0)
		var e := Jogo.construcao.em(Vector3i(62, y, 62))
		await Engine.get_main_loop().process_frame
		var golpes := 0
		while Jogo.construcao.em(Vector3i(62, y, 62)) != null and golpes < 40:
			e.golpear(&"machado4", p.jogador)
			golpes += 1
		certo = certo and golpes < 40
	p.free()
	return certo
