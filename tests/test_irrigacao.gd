extends RefCounted
# Bomba e calha (tarefa A8): canteiro com água cresce 1,8 vez mais rápido.

const Y := Mundo.NIVEL_AGUA + 1

var c: Construcao
var f: Fabrica

func _montar() -> void:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			var molhado := absi(z - 65) <= 1
			m.blocos[Mundo.indice(Vector3i(x, Y - 2, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = Vector2i.RIGHT
	Jogo.tempo = 1000.0
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	c = Construcao.new()
	c.montar(m)
	Jogo.construcao = c
	f = Fabrica.new()
	f.montar(c)
	Jogo.fabrica = f

func _limpar() -> void:
	f.free()
	c.free()
	Jogo.fabrica = null
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _por(id: StringName, x: int, z: int, y := Y) -> Estrutura:
	c.colocar(id, Vector3i(x, y, z), 0)
	return c.em(Vector3i(x, y, z))

func _andar(segundos: float) -> void:
	for i in int(segundos * 20):
		Jogo.tempo += 0.05
		f.passo(0.05)

# Bomba ligada em (60, 63), calha subindo o mapa em z = 62, 61, 60.
func _horta() -> Estrutura:
	var roda := _por(&"roda_agua", 65, 65, Y - 1)
	var bomba := _por(&"bomba", 60, 63)
	f.ligar(roda, bomba)
	for z in [62, 61, 60]:
		_por(&"calha", 60, z)
	return bomba

func test_bomba_so_na_beira() -> bool:
	_montar()
	var certo := c.pode_colocar(&"bomba", Vector3i(60, Y, 63)) == "" and c.pode_colocar(&"bomba", Vector3i(60, Y, 62)) != ""
	# o cano que puxa (−z dela) fica pra água
	for caso: Array in [[Vector3i(60, Y, 63), Vector3i.BACK], [Vector3i(60, Y, 67), Vector3i.FORWARD]]:
		var e := c.encaixe(&"bomba", caso[0], 2, Vector3(60, Y, 55))
		certo = certo and Esteira.DIRECOES[e["dir"]] == -caso[1] and e["p"] == caso[0]
	_limpar()
	return certo

func test_irrigada_cresce_mais_rapido() -> bool:
	_montar()
	_horta()
	var com := _por(&"canteiro", 61, 60)
	var sem := _por(&"canteiro", 63, 60)
	var colado := _por(&"canteiro", 62, 60)  # encosta no canteiro, não na calha
	for e: Estrutura in [com, sem, colado]:
		e.plantar("milho", Jogo.tempo)
	_andar(44.0)
	var certo := absf(com.crescimento() - 44.0 * 1.8 / 88.0) < 0.01 and absf(sem.crescimento() - 0.5) < 0.01
	certo = certo and f.energia.molhado(com) and not f.energia.molhado(sem) and not f.energia.molhado(colado) and absf(colado.crescimento() - 0.5) < 0.01
	_andar(5.0)
	certo = certo and com.crescimento() >= 1.0 and sem.crescimento() < 0.6
	if not certo:
		print("com=", com.crescimento(), " sem=", sem.crescimento(), " colado=", colado.crescimento())
	_limpar()
	return certo

func test_sem_energia_ou_sem_calha_volta_ao_normal() -> bool:
	_montar()
	var bomba := _horta()
	var e := _por(&"canteiro", 61, 60)
	e.plantar("milho", Jogo.tempo)
	_andar(10.0)
	var antes := e.crescimento()
	f.soltar(bomba, c.em(Vector3i(65, Y, 65)))
	_andar(8.8)
	var certo := absf(e.crescimento() - antes - 0.1) < 0.01 and not f.energia.molhado(e) and not f.energia.molhado(c.em(Vector3i(60, Y, 62)))
	f.ligar(bomba, c.em(Vector3i(65, Y, 65)))
	_andar(0.1)
	certo = certo and f.energia.molhado(e)
	c.quebrar(Vector3i(60, Y, 61))
	_andar(0.1)
	certo = certo and not f.energia.molhado(e) and f.energia.molhado(c.em(Vector3i(60, Y, 62)))
	_limpar()
	return certo

func test_agua_sobe_e_desce_um_degrau() -> bool:
	_montar()
	_horta()
	for x in range(55, 60):
		Jogo.mundo.blocos[Mundo.indice(Vector3i(x, Y, 60))] = Mundo.Bloco.TERRA
	_por(&"calha", 59, 60, Y + 1)
	_por(&"calha", 58, 60, Y + 1)
	var alto := _por(&"canteiro", 57, 60, Y + 1)
	Jogo.mundo.blocos[Mundo.indice(Vector3i(60, Y - 1, 59))] = Mundo.Bloco.AR
	Jogo.mundo.blocos[Mundo.indice(Vector3i(60, Y - 2, 59))] = Mundo.Bloco.PEDRA
	var fundo := _por(&"calha", 60, 59, Y - 1)
	_andar(0.1)
	var certo := f.energia.molhado(alto) and f.energia.molhado(fundo)
	# dois degraus de uma vez, não
	Jogo.mundo.blocos[Mundo.indice(Vector3i(61, Y, 61))] = Mundo.Bloco.TERRA
	Jogo.mundo.blocos[Mundo.indice(Vector3i(61, Y + 1, 61))] = Mundo.Bloco.TERRA
	var longe := _por(&"calha", 61, 61, Y + 2)
	_andar(0.1)
	certo = certo and not f.energia.molhado(longe)
	_limpar()
	return certo
