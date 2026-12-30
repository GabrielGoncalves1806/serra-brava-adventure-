extends RefCounted
# Os dois cavam e constroem na mesma ilha, e a água corre: no fim os mundos são iguais, bloco a bloco, e nada caiu em dobro.

const Dois := preload("res://tests/dois_jogos.gd")
const Outro := preload("res://tests/segundo_jogo.gd")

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

func _agua(p: Principal) -> Agua:
	return p.get_children().filter(func(n: Node) -> bool: return n is Agua)[0]

func test_os_dois_mexem_e_os_mundos_ficam_iguais() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var m := Jogo.mundo
	# um terreiro de terra, pra todo mundo ter o que cavar
	var b := Vector3i.ZERO
	for x in range(100, 160, 4):
		for z in range(80, 160, 4):
			if b == Vector3i.ZERO and m.altura(x, z) > Mundo.NIVEL_AGUA + 3 and range(-5, 12).all(func(dx: int) -> bool: return range(-5, 12).all(func(dz: int) -> bool: return range(-4, 6).all(func(y: int) -> bool: return not m.ocupados.has(Vector3i(x + dx, m.altura(x, z) + y, z + dz))))):
				b = Vector3i(x, m.altura(x, z), z)  # sem árvore nem pedra no meio
	for x in range(-5, 12):
		for z in range(-5, 12):
			for y in range(-4, 5):
				m.definir_bloco(b + Vector3i(x, y, z), Mundo.Bloco.TERRA if y < 0 else Mundo.Bloco.AR)
	j.set_physics_process(false)
	j._pular_pra(Vector3(b) + Vector3(0.5, 0, 4.5))
	j.inventario.slots[0] = {"id": &"tocha", "n": 1}
	var fantasma := Pessoa.new()  # alguém que só aqui se vê
	fantasma.montar(m)
	p.add_child(fantasma)
	fantasma._pular_pra(Vector3(b) + Vector3(-1.5, 0, 0.5))
	Jogo.pessoas.append(fantasma)
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	var caiu := [0]
	dois.abrir("visita_e_mexe_nos_blocos", {"nome": "Ana", "x": b.x, "y": b.y, "z": b.z})
	# enquanto ele carrega, aqui já se mexe: uma vala, um bloco por vez
	var k := [0]
	certo.append(await dois.ate(func() -> bool:
		if Junto.gente.size() == 2 and k[0] < 40 and Engine.get_process_frames() % 6 == 0:
			m.definir_bloco(b + Vector3i(4 + k[0] % 4, -1 - k[0] / 32, k[0] / 4 % 8), Mundo.Bloco.AR)
			k[0] += 1
		return Junto.corpos.amigos.size() == 1))
	if certo[1]:
		while k[0] < 40:
			m.definir_bloco(b + Vector3i(4 + k[0] % 4, -1 - k[0] / 32, k[0] / 4 % 8), Mundo.Bloco.AR)
			k[0] += 1
		var id: int = Junto.corpos.amigos.keys()[0]
		var mochila := Junto.mochilas.de(id)
		mochila.slots[1] = {"id": &"tocha", "n": 1}
		mochila.slots[4] = {"id": &"tijolo_pedra", "n": 10}
		mochila.slots[8] = {"id": &"pedra", "n": 1}
		var a: Amigo = Junto.corpos.amigos[id]
		certo[1] = await dois.ate(func() -> bool: return a.onde_esta().distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.2)
		mochila.slots[12] = {"id": &"flecha", "n": 1}
		m.definir_bloco(b + Vector3i(5, 0, 3), Mundo.Bloco.AGUA)  # uma fonte em cima da vala, que enche e escorre
		var chao := b + Vector3i(0, -1, 2)
		certo.append(await dois.ate(func() -> bool:
			if m.bloco(chao) != Mundo.Bloco.AR and Engine.get_process_frames() % 25 == 0:
				j.acoes.golpear({"bloco": chao, "normal": Vector3i.UP, "objeto": null}, j)
			return mochila.no(20) == &"tocha"))
		certo.append(await dois.ate(func() -> bool: return _agua(p).parada() and Junto.mudancas.parada()))
		for d: Drop in Jogo.drops.get_children().filter(func(n: Node) -> bool: return n is Drop):
			caiu[0] += d.n if d.id == &"terra" else 0
		caiu[0] += j.inventario.contar(&"terra")
		mochila.adicionar(&"carvao_pedra", 1)
		var dele: Dictionary = await dois.contou()
		certo.append(m.corrente.size() > 10 and dele.get("blocos") == str(hash(m.blocos)) and dele.get("corrente") == Outro._corrente())
		certo.append(dele.get("fila") == ["", "", "", "", ""] and dele.get("na_hora") == true and range(5).all(func(n: int) -> bool: return m.bloco(b + Vector3i(2, 0, n)) == Mundo.Bloco.TIJOLO))
		certo.append(dele.get("em_cima") == "" and dele.get("parecia") == true and dele.get("recusou") == "Tem alguém em cima" and dele.get("voltou") == true)
		certo.append(dele.get("tijolos") == 5.0 and mochila.contar(&"tijolo_pedra") == 5 and dele.get("tem") == JSON.parse_string(JSON.stringify(MochilasNaRede.retratar(mochila))))
		certo.append(dele.get("cavou") == true and caiu[0] == 1)  # os dois cavaram o mesmo: caiu uma terra só
		if certo.has(false):
			dele.erase("tem")
			print("blocos: ", certo, " caiu ", caiu, " corrente ", Outro._corrente(), " blocos ", hash(m.blocos), " ", dele)
	else:
		print("blocos: ", certo)
	Jogo.pessoas.erase(fantasma)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

# A mudança chega antes da ilha em que ela fica: vale quando a ilha se levantar.
func test_mudou_numa_ilha_que_aqui_nem_nasceu() -> bool:
	var p := _abrir()
	var info: Dictionary = Ilhas.lista(777)[0]
	var c := Vector3i(int(info["centro"].x), 25, int(info["centro"].y))
	var certo := [not Jogo.arquipelago.prontas.has(info["id"])]
	Jogo.mando = false
	Junto.mudancas._mudaram(PackedInt64Array([Mundo.indice(c), Mundo.Bloco.TIJOLO, 0]))  # e antes até de a daqui estar de pé
	Junto.mudancas.montou()
	Junto.mudancas._mudaram(PackedInt64Array([Mundo.indice(c + Vector3i.UP), Mundo.Bloco.AGUA, 5]))
	Jogo.arquipelago.garantir(info["id"])
	certo.append(Jogo.mundo.bloco(c) == Mundo.Bloco.TIJOLO and Jogo.mundo.agua(c + Vector3i.UP) == 5)
	for torto: Array in [[-5, 1, 0], [1 << 30, 1, 0], [Mundo.indice(c), 999, 0], [Mundo.indice(c), -1, 0]]:
		Jogo.mundo.por_de_fora(torto[0], torto[1], torto[2])
	certo.append(Jogo.mundo.bloco(c) == Mundo.Bloco.TIJOLO)
	Junto.mudancas.esquecer()
	Jogo.mando = true
	if certo.has(false):
		print("ilha: ", certo)
	_fechar(p)
	return not certo.has(false)
