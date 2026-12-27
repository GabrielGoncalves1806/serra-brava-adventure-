extends RefCounted
# A caixa da mira cabe na tela (tarefa O10): em coisa alta da natureza é uma cinta na altura em que se mira; no resto, a coisa inteira.

func _objeto(tipo: String) -> ObjetoMundo:
	var o := ObjetoMundo.new() if not Estrutura.ESTRUTURAS.has(tipo) else Estrutura.new()
	o.configurar(tipo, Vector3i(5, 10, 5))
	return o

func _mirar(o: ObjetoMundo, y: int) -> AABB:
	var c := Contorno.new()
	c.mostrar({"bloco": Vector3i(5, y, 5), "normal": Vector3i.UP, "objeto": o})
	var caixa := AABB(c.position, c.scale)
	c.free()
	return caixa

func test_arvore_ganha_uma_cinta_na_altura_da_mira() -> bool:
	var certo := true
	for tipo: String in ["arvore", "arvore_mata", "pinheiro_neve", "arvore_brejo"]:
		var o := _objeto(tipo)
		var toda := o.caixa().grow(0.01)
		var antes := -INF
		for y in range(10, 14):
			var cinta := _mirar(o, y)
			certo = certo and cinta.size.y < 0.6 and cinta.size.y > 0.4 and toda.encloses(cinta) and cinta.position.y >= antes
			certo = certo and is_equal_approx(cinta.size.x, o.caixa().size.x + 0.008)
			antes = cinta.position.y
		certo = certo and antes > 11.0
		if not certo:
			print("   ", tipo)
		o.free()
	return certo

# Com a lente encostada na árvore a cinta some; a dois passos, aparece.
func test_colado_na_arvore_nao_sobra_risco() -> bool:
	var cena := Node3D.new()
	Engine.get_main_loop().root.add_child(cena)
	var camera := Camera3D.new()
	cena.add_child(camera)
	camera.make_current()
	var c := Contorno.new()
	cena.add_child(c)
	var o := _objeto("arvore_mata")
	var certo := true
	for caso: Array in [[0.8, false], [2.0, true]]:
		camera.global_position = o.position + Vector3(caso[0], 1.6, 0)
		c.mostrar({"bloco": Vector3i(5, 11, 5), "normal": Vector3i.UP, "objeto": o})
		certo = certo and c.visible == caso[1]
	o.free()
	cena.free()
	return certo

func test_o_resto_continua_inteiro() -> bool:
	var certo := true
	for tipo: String in ["tronco", "pedra", "poste", "bau", "fornalha"]:
		var o := _objeto(tipo)
		certo = certo and _mirar(o, 10).is_equal_approx(o.caixa().grow(0.004))
		o.free()
	return certo
