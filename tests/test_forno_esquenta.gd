extends RefCounted
# Fornalha acesa esquenta quem está perto (tarefa L66). Apagada, não.

func test_so_acesa_e_so_de_perto() -> bool:
	Jogo.semente = 777
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.fabrica]:
		no.set_process(false)
		no.set_physics_process(false)
	var j := p.jogador
	var t := Terreno.da(777)
	var pico := 0
	for i in t.topo.size():
		if t.topo[i] > t.topo[pico]:
			pico = i
	var c := Vector3i(pico % Mundo.TAM.x, t.topo[pico] + 1, pico / Mundo.TAM.x)
	Jogo.construcao.colocar(&"fornalha", c, 0)
	var e := Jogo.construcao.em(c)
	var m: Maquina = Jogo.fabrica.peca(e)
	j.corpo.position = Vector3(c) + Vector3(2.5, 0, 0.5)
	var certo := [Frio.aqui(j.corpo.position), _muda(j) < 0.0]
	m.inserir(&"cobre", 10, &"entra")
	m.inserir(&"madeira", 5, &"fogo")
	Jogo.fabrica.passo(0.1)
	certo.append_array([Jogo.fabrica.trabalhando(e), _muda(j) > 0.0])
	j.corpo.position.x += 6.0
	certo.append(_muda(j) < 0.0)
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func _muda(j: Jogador) -> float:
	j.status.calor = 50.0
	Frio.passar(j, 1.0)
	return j.status.calor - 50.0
