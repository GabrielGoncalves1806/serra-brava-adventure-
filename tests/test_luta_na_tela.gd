extends RefCounted
# O número que sobe e a barra de quem briga (tarefa L92): o número é o que a vida perdeu, e a barra não entrega quem está atrás da parede.

const PE := Vector3(128.5, 50, 128.5)
var p: Principal
var j: Jogador
var t: LutaNaTela

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(-4, 5):
		for z in range(-8, 5):
			for y in range(-1, 5):
				Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 128 + z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	j._pular_pra(PE)
	t = p.barra.find_children("*", "LutaNaTela", true, false)[0]

func _fechar() -> void:
	p.free()
	Opcoes.mudar("numero_do_golpe", true)
	Jogo.tempo = 0.0

func _bicho(especie: String, onde: Vector3) -> Animal:
	var a := Jogo.fauna.criar(especie, onde)
	a.set_physics_process(false)
	return a

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print(lista)
	return not lista.has(false)

func test_o_numero_e_o_que_a_vida_perdeu() -> bool:
	await _abrir()
	var certo := []
	for caso: Array in [[&"espada_bronze", 1.0, 14.0, "6"], [&"espada_bronze", Golpe.FORTE, 14.0, "9"], [&"machado4", 1.0, 14.0, "3,5"], [&"espada_ferro", 1.0, 0.0, "4,5"]]:
		j.inventario.slots[0] = {"id": caso[0], "n": 1}
		j.selecionar(0)
		j.estamina = caso[2]
		var a := _bicho("ogro", PE + Vector3(0, 0, -2))
		var antes := a.vida
		t.numeros.clear()
		j.acoes.golpear({"bloco": Vector3i(PE), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, j, caso[1])
		certo.append(t.numeros.size() == 1 and t.numeros[0]["texto"] == caso[3] and Ficha.por_extenso(antes - a.vida) == caso[3])
		Jogo.fauna.sumir(a)
	certo.append(t.numeros[0]["cor"] == LutaNaTela.FRACO)  # sem fôlego
	t.passar(LutaNaTela.DURA_S + 0.01)
	certo.append(t.numeros.is_empty())
	_fechar()
	return _certo(certo)

func test_desliga_nas_opcoes_e_a_barra_fica() -> bool:
	await _abrir()
	Opcoes.mudar("numero_do_golpe", false)
	var a := _bicho("javali", PE + Vector3(0, 0, -2))
	j.acoes.golpear({"bloco": Vector3i(PE), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, j)
	t.passar(0.01)
	var certo := [t.numeros.is_empty(), t._vistos == [a]]
	_fechar()
	return _certo(certo)

func test_a_barra_e_so_de_quem_briga_e_se_ve() -> bool:
	await _abrir()
	var certo := []
	var a := _bicho("lobo", PE + Vector3(0, 0, -5))
	certo.append(not t.com_barra(a))  # calmo
	a.atencao.ultimo = PE
	a.atencao.enfurecer()
	certo.append(t.com_barra(a))
	for x in range(-4, 5):
		for y in range(0, 4):
			Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 126), Mundo.Bloco.PEDRA)
	certo.append(not t.com_barra(a))  # atrás da parede
	for x in range(-4, 5):
		for y in range(0, 4):
			Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 126), Mundo.Bloco.AR)
	var o := _bicho("ogro", PE + Vector3(2, 0, -4))
	o.atencao.ultimo = PE
	o.atencao.enfurecer()
	certo.append(not t.com_barra(o))  # a dele é a do alto
	var c := _bicho("coelho", PE + Vector3(-2, 0, -3))
	certo.append(not t.com_barra(c))
	Eventos.acertou.emit(c, 1.0, 1.0, false)
	certo.append(t.com_barra(c))
	t.passar(LutaNaTela.FICA_S + 0.1)
	certo.append(not t.com_barra(c))
	a.apanhar(999.0, PE)
	certo.append(not t.com_barra(a))
	t.passar(0.3)
	t.queue_redraw()
	await Engine.get_main_loop().process_frame  # desenha com um que acabou de sair do mundo
	_fechar()
	return _certo(certo)
