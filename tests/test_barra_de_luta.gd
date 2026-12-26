extends RefCounted
# A barra de vida do ogro (tarefa L42): só com a luta acontecendo, e pra quem está nela.

func test_so_aparece_na_luta_e_desce_com_a_vida() -> bool:
	Jogo.semente = 12345
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Jogo.covil.set_physics_process(false)
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	var j := Jogo.jogador
	var o: Ogro = Jogo.fauna.criar("ogro", j.corpo.position + Vector3(8, 0, 0))
	o.set_physics_process(false)
	var b := p.barra.luta
	b.passar(1.0)
	var calmo := not b.visible
	o.atencao.ultimo = j.corpo.position
	o.atencao.enfurecer()
	b.passar(1.0)
	var brigando: bool = b.visible and is_equal_approx(b.quanto(), 1.0)
	o.vida = o.vida_cheia() * 0.25
	b.passar(1.0)
	var desceu := is_equal_approx(b.quanto(), 0.25)
	j.corpo.position += Vector3(-60, 0, 0)
	b.passar(1.0)
	var longe := not b.visible
	j.corpo.position += Vector3(60, 0, 0)
	b.passar(1.0)
	o.apanhar(9999.0, j.corpo.position)
	b.passar(0.1)
	b.passar(3.0)
	var acabou := not b.visible
	var certo: bool = calmo and brigando and desceu and longe and acabou
	if not certo:
		print("calmo ", calmo, ", brigando ", brigando, ", desceu ", desceu, ", longe ", longe, ", acabou ", acabou)
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return certo
