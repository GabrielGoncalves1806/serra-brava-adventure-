extends RefCounted
# O que está no chão é o mesmo pros dois: quem pega é um só, e a soma dá sempre a mesma.

const Dois := preload("res://tests/dois_jogos.gd")

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	Junto.sair()
	p.free()
	Jogo.em_rede = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func test_cinquenta_disputados() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var m := Jogo.mundo
	var chao := m.altura(128, 128)
	for x in range(-4, 5):
		for z in range(-4, 5):
			for y in range(-1, 4):
				m.definir_bloco(Vector3i(128 + x, chao + y, 128 + z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	var eu := Vector3(127.5, chao, 128.5)
	var ela := Vector3(129.3, chao, 128.5)
	j.set_physics_process(false)
	j._pular_pra(eu)
	Jogo.drops.soltar(&"tabua", 4, Vector3(131.5, chao + 1, 131.5)).realcar("raro")  # já estava lá, longe das mãos
	Jogo.drops.soltar(&"flecha", 1, Vector3(124.5, chao + 0.5, 131.5)).fincar(Vector3.DOWN, Vector3i(124, chao - 1, 131))
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_cata", {"nome": "Ana", "x": ela.x, "y": ela.y, "z": ela.z, "yaw": PI})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("itens: ", certo)
		dois.fechar()
		_fechar(p)
		return false
	var a: Amigo = Junto.corpos.amigos.values()[0]
	var mochila := a.inventario
	mochila.slots[8] = {"id": &"pedra", "n": 1}
	mochila.slots[6] = {"id": &"tijolo_pedra", "n": 3}
	certo.append(await dois.ate(func() -> bool: return dois.pronto() and a.corpo.position.distance_to(ela) < 0.1))
	var tinha := j.inventario.contar(&"ferro")
	for k in 50:
		Jogo.drops.soltar(&"ferro", 1, Vector3(127.0 + k % 10 * 0.28, chao + 1.0 + k / 10 * 0.3, 128.2 + k % 3 * 0.3))
		if k % 5 == 0:
			await dois.passar(0.05)
	certo.append(await dois.ate(func() -> bool: return Jogo.drops.lista().size() == 2))
	dois.passo_ms = 16
	mochila.adicionar(&"carvao_pedra", 1)
	var dele: Dictionary = await dois.contou()
	var meu := j.inventario.contar(&"ferro") - tinha
	certo.append(meu > 0 and mochila.contar(&"ferro") > 0 and meu + mochila.contar(&"ferro") == 50 and dele.get("ferro") == float(mochila.contar(&"ferro")))
	certo.append(dele.get("vistos", 0.0) > 10.0 and dele.get("avisos") == dele.get("ferro"))
	# o que ela largou está no chão dos dois, no mesmo lugar, e saiu da mochila dela
	certo.append(dele.get("na_mao") == 0.0 and mochila.contar(&"tijolo_pedra") == 0)
	var la := {}
	for i: Array in dele.get("no_chao", []):
		la[int(i[0])] = i
	var aqui := Jogo.drops.lista()
	certo.append(la.size() == 5 and aqui.size() == 5 and aqui.all(func(d: Drop) -> bool:
		var i: Array = la.get(d.numero, [])
		return not i.is_empty() and i[1] == String(d.id) and i[2] == float(d.n) and Vector3(i[3], i[4], i[5]).distance_to(d.position) < 0.6 and i[6] == d.fincado and i[7] == d.raridade))
	certo.append(aqui.filter(func(d: Drop) -> bool: return d.id == &"tijolo_pedra").all(func(d: Drop) -> bool: return d.position.z > ela.z + 0.5))  # pra onde ela olhava
	if certo.has(false):
		dele.erase("tem")
		print("itens: ", certo, " meu ", meu, " dela ", mochila.contar(&"ferro"), " ", dele, " aqui ", aqui.map(func(d: Drop) -> Array: return [d.numero, d.id, d.n, d.position, d.fincado]))
	dois.fechar()
	_fechar(p)
	return not certo.has(false)
