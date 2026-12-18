extends RefCounted

func _montar() -> Construcao:
	Jogo.mundo = Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			Jogo.mundo.definir_bloco(Vector3i(x, 0, z), Mundo.Bloco.TERRA)
	Jogo.jogador = null
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(Jogo.mundo)
	return Jogo.construcao

func _limpar() -> void:
	Jogo.construcao.free()
	Jogo.drops.free()
	Jogo.mundo.free()

func test_onde_pode_e_onde_nao_pode() -> bool:
	var c := _montar()
	var p := Vector3i(60, 1, 60)
	var certo := c.pode_colocar(&"fogueira", p) == "" and c.pode_colocar(&"fogueira", p + Vector3i(0, 3, 0)) != ""
	c.colocar(&"fogueira", p, 0)
	certo = certo and c.pode_colocar(&"cerca", p) != "" and Jogo.mundo.barra(p)
	_limpar()
	return certo

func test_estacoes_so_de_perto() -> bool:
	var c := _montar()
	c.colocar(&"fogueira", Vector3i(60, 1, 60), 0)
	c.colocar(&"oficina", Vector3i(75, 1, 75), 0)
	var certo := c.estacoes_perto(Vector3(62, 1, 60)) == [&"fire"] and c.estacoes_perto(Vector3(52, 1, 75)).is_empty()
	_limpar()
	return certo

func test_quebrar_devolve_o_item_e_libera_o_lugar() -> bool:
	var c := _montar()
	var p := Vector3i(60, 1, 60)
	c.colocar(&"fornalha", p, 1)
	c.quebrar(p)
	var certo := c.em(p) == null and not Jogo.mundo.barra(p) and Jogo.drops.lista()[0].id == &"fornalha"
	_limpar()
	return certo

func test_cercas_se_ligam() -> bool:
	var c := _montar()
	var p := Vector3i(60, 1, 60)
	c.colocar(&"cerca", p, 0)
	var sozinha: AABB = c.em(p)._malha.mesh.get_aabb()
	c.colocar(&"cerca", p + Vector3i.RIGHT, 0)
	var ligada: AABB = c.em(p)._malha.mesh.get_aabb()
	c.quebrar(p + Vector3i.RIGHT)
	var certo := ligada.size.x > sozinha.size.x + 0.3 and c.em(p)._malha.mesh.get_aabb().is_equal_approx(sozinha)
	_limpar()
	return certo

func test_salvar_e_carregar() -> bool:
	var c := _montar()
	c.colocar(&"fornalha", Vector3i(60, 1, 60), 3)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	c.colocar(&"cerca", Vector3i(62, 1, 60), 0)
	c.carregar(salvo)
	var certo := c.em(Vector3i(60, 1, 60)).giro == 3 and c.em(Vector3i(62, 1, 60)) == null \
		and Jogo.mundo.barra(Vector3i(60, 1, 60)) and not Jogo.mundo.barra(Vector3i(62, 1, 60))
	_limpar()
	return certo
