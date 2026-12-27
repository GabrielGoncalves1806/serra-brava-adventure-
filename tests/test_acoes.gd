extends RefCounted

const P := Vector3i(64, 30, 64)

# Um jogador de verdade, do lado do bloco e com o item na mão: ação sem ninguém não existe.
func _preparar(bloco: int, mao: StringName) -> Acoes:
	var m := Mundo.new()
	m.definir_bloco(P, bloco)
	var j := Jogador.new()
	j.montar(m)
	j.corpo.position = Vector3(P) + Vector3(-1.5, 1, 0.5)
	Jogo.mundo = m
	Jogo.jogador = j
	Jogo.drops = Drops.new()
	Jogo.inventario = j.inventario
	if mao != &"":
		j.inventario.adicionar(mao, 1)
	return j.acoes

func _limpar(a: Acoes) -> void:
	Jogo.drops.free()
	Jogo.jogador.free()
	Jogo.jogador = null
	a.mundo.free()

func _alvo() -> Dictionary:
	return {"bloco": P, "normal": Vector3i.UP, "objeto": null}

# Quantos golpes até quebrar (99 = não quebrou).
func _golpes(a: Acoes) -> int:
	for i in range(1, 99):
		a.golpear(_alvo())
		if not a.mundo.solido(P):
			return i
	return 99

func test_golpes_por_ferramenta_e_exigencia() -> bool:
	var certo := true
	for caso: Array in [
		[Mundo.Bloco.TERRA, &"", 3], [Mundo.Bloco.PEDRA, &"", 12], [Mundo.Bloco.PEDRA, &"picareta1", 9],
		[Mundo.Bloco.PEDRA, &"machado4", 12], [Mundo.Bloco.COBRE, &"", 99], [Mundo.Bloco.COBRE, &"picareta1", 99],
		[Mundo.Bloco.COBRE, &"picareta2", 9], [Mundo.Bloco.FERRO, &"picareta2", 99], [Mundo.Bloco.FERRO, &"picareta3", 10],
	]:
		var a := _preparar(caso[0], caso[1])
		var n := _golpes(a)
		if n != caso[2]:
			print(caso, " levou ", n)
			certo = false
		if n < 99 and Jogo.drops.lista().size() != 1:
			print(caso, " não soltou item")
			certo = false
		_limpar(a)
	return certo

func test_bloco_parado_recupera() -> bool:
	var a := _preparar(Mundo.Bloco.TERRA, &"")
	a.golpear(_alvo())
	a.golpear(_alvo())
	Jogo.tempo += 5.01  # 5 justos, somados num relógio quebrado que outro teste deixou, dão 4,9999999
	a.golpear(_alvo())
	var certo := a.mundo.solido(P) and is_equal_approx(a.vida_restante(_alvo()), 2.0 / 3.0)
	_limpar(a)
	return certo

func test_colocar_gasta_um_e_nao_sobrepoe() -> bool:
	var a := _preparar(Mundo.Bloco.PEDRA, &"")
	Jogo.inventario.adicionar(&"terra", 2)
	var certo := a.colocar(_alvo()) == "" and a.mundo.bloco(P + Vector3i.UP) == Mundo.Bloco.TERRA
	certo = certo and a.colocar(_alvo()) != "" and Jogo.inventario.contar(&"terra") == 1
	_limpar(a)
	return certo

func test_nao_cava_embaixo_de_objeto() -> bool:
	var a := _preparar(Mundo.Bloco.TERRA, &"")
	var o := ObjetoMundo.new()
	o.configurar("graveto", P + Vector3i.UP)
	o.fincar(a.mundo)
	var certo := _golpes(a) == 99
	o.free()
	_limpar(a)
	return certo
