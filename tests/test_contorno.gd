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
			certo = certo and cinta.size.y < 1.1 and cinta.size.y > 0.8 and toda.encloses(cinta) and cinta.position.y >= antes
			certo = certo and is_equal_approx(cinta.size.x, o.caixa().size.x + 0.008)
			antes = cinta.position.y
		certo = certo and antes > 11.0
		if not certo:
			print("   ", tipo)
		o.free()
	return certo

func test_o_resto_continua_inteiro() -> bool:
	var certo := true
	for tipo: String in ["tronco", "pedra", "poste", "bau", "fornalha"]:
		var o := _objeto(tipo)
		certo = certo and _mirar(o, 10).is_equal_approx(o.caixa().grow(0.004))
		o.free()
	return certo
