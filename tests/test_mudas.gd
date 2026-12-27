extends RefCounted
# Mudas: cai da árvore, planta, cresce, dá madeira e vai no save (tarefa L29).

const Q := Vector3i(150, 50, 150)  # o canto do campo de teste, no nível em que se pisa
const DIA := 240.0
const FASES := {
	&"muda_arvore": ["meia_arvore", "arvore"], &"muda_mata": ["meia_mata", "arvore_mata"], &"muda_pinheiro": ["meia_pinheiro", "pinheiro_neve"],
	&"muda_dourada": ["meia_dourada", "arvore_outono"], &"muda_bordo": ["meia_bordo", "bordo"],
	&"muda_brejo": ["meia_brejo", "arvore_brejo"], &"muda_arbusto": ["meia_arbusto", "arbusto"],
}

var p: Principal
var j: Jogador
var m: Mundo

# Um campo liso de 24 × 24, sem nada em cima nem nada da ilha.
func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	m = Jogo.mundo
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	p.objetos.terminar()
	for x in range(-2, 26):
		for z in range(-2, 26):
			for y in range(-6, 14):
				var o: ObjetoMundo = m.ocupados.get(Q + Vector3i(x, y, z))
				if o != null:
					o.destruido.emit(o)
					o.arrancar()
				m.blocos[Mundo.indice(Q + Vector3i(x, y, z))] = Mundo.Bloco.AR if y >= 0 else Mundo.Bloco.TERRA
	p.objetos._removidos.clear()
	_ir(Vector3i(12, 0, 12))
	Jogo.tempo = 1000.0
	await _quadros(2)

func _fechar() -> void:
	for acao: String in ["quebrar", "colocar"]:
		Input.action_release(acao)
	p.free()
	Toque.usando = false
	Jogo.tempo = 0.0

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _ir(c: Vector3i) -> void:
	j.corpo.position = Vector3(Q + c) + Vector3(0.5, 0, 0.5)

func _segurar(item: StringName, n := 50) -> void:
	j.inventario.slots[0] = null if item == &"" else {"id": item, "n": n}
	j.selecionar(0)

# Planta em cima do chão que fica em c, pelo caminho de verdade. "" ou o motivo.
func _plantar(item: StringName, c: Vector3i, face := Vector3i.UP) -> String:
	_segurar(item)
	_ir(c + Vector3i(2, 0, 0))
	var chao := Q + c - face
	return j.acoes.colocar({"bloco": chao, "normal": face, "objeto": m.ocupados.get(chao) as Peca}, j)

func _em(c: Vector3i) -> String:
	var o := p.objetos.em(Q + c)
	return o.tipo if o != null else ""

func _passar(dias: float) -> void:
	Jogo.tempo += dias * DIA
	Jogo.pomar.crescer()
	p.objetos.renascer()

func _derrubar(o: ObjetoMundo, com := &"machado4") -> Dictionary:
	for d: Drop in Jogo.drops.lista():
		d.free()
	for k in 60:
		if not is_instance_valid(o) or o.is_queued_for_deletion():
			break
		o.golpear(com, j)
	var tem := {}
	for d: Drop in Jogo.drops.lista():
		tem[d.id] = tem.get(d.id, 0) + d.n
	return tem

func test_cada_arvore_da_a_sua_muda() -> bool:
	var soma := 0
	for i in 20000:
		soma += Pomar.quantas()
	var certo := [soma > 21000 and soma < 25000]  # pouco mais de uma: quem replanta não fica no prejuízo
	await _abrir()
	for item: StringName in FASES:
		var tipo: String = FASES[item][1]
		var caiu := 0
		var outras := 0
		for k in 30:
			var c := Q + Vector3i(4, 0, 4)
			p.objetos._originais[Mundo.indice(c)] = {"tipo": tipo, "pos": c}
			p.objetos._removidos.erase(Mundo.indice(c))
			p.objetos._criar(Mundo.indice(c))
			var tem := _derrubar(p.objetos.em(c))
			caiu += tem.get(item, 0)
			for id: StringName in tem:
				outras += int(String(id).begins_with("muda_") and id != item)
		p.objetos._originais.erase(Mundo.indice(Q + Vector3i(4, 0, 4)))
		certo.append(caiu == 30 if item == &"muda_arbusto" else caiu > 15 and caiu < 55)
		certo.append(outras == 0)
	_fechar()
	return _certo(certo)

func test_onde_se_planta() -> bool:
	await _abrir()
	var certo := []
	var x := 1
	for id: int in [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA, Mundo.Bloco.LAMA, Mundo.Bloco.NEVE]:
		m.definir_bloco(Q + Vector3i(x, -1, 1), id)
		certo.append(_plantar(&"muda_arvore", Vector3i(x, 0, 1)) == "" and _em(Vector3i(x, 0, 1)) == "muda_arvore" and j.inventario.contar(&"muda_arvore") == 49)
		x += 2
	for id: int in [Mundo.Bloco.PEDRA, Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, Mundo.Bloco.RUINA]:
		m.definir_bloco(Q + Vector3i(x, -1, 1), id)
		certo.append(_plantar(&"muda_arvore", Vector3i(x, 0, 1)) != "" and _em(Vector3i(x, 0, 1)) == "" and j.inventario.contar(&"muda_arvore") == 50)
		x += 2
	# do lado de um bloco, na água, embaixo de bloco, onde já tem coisa
	certo.append(_plantar(&"muda_arvore", Vector3i(5, -1, 9), Vector3i.RIGHT) != "")
	m.definir_bloco(Q + Vector3i(5, 0, 9), Mundo.Bloco.AGUA)
	certo.append(_plantar(&"muda_arvore", Vector3i(5, 0, 9)) != "")
	m.definir_bloco(Q + Vector3i(9, 5, 9), Mundo.Bloco.TABUA)
	certo.append(_plantar(&"muda_arvore", Vector3i(9, 0, 9)) != "")
	certo.append(_plantar(&"muda_arbusto", Vector3i(9, 0, 9)) != "")
	Jogo.construcao.colocar(&"bau", Q + Vector3i(5, 0, 14), 0)
	certo.append(_plantar(&"muda_arvore", Vector3i(5, 0, 14)) != "")
	# entre dois troncos passa gente
	certo.append(_plantar(&"muda_arvore", Vector3i(2, 0, 2)) != "")
	certo.append(_plantar(&"muda_mata", Vector3i(1, 0, 3)) == "")
	# onde se acorda, não
	var comeco := Vector3i(m.comeco().floor())
	_segurar(&"muda_arvore")
	j.corpo.position = Vector3(comeco) + Vector3(2.5, 0, 0.5)
	certo.append(j.acoes.colocar({"bloco": comeco + Vector3i.DOWN, "normal": Vector3i.UP, "objeto": null}, j) != "")
	_fechar()
	return _certo(certo)

func test_perto_da_casa_arvore_nao() -> bool:
	await _abrir()
	Jogo.construcao.colocar(&"fundacao", Q + Vector3i(9, 0, 9), 0)  # ocupa de 8 a 12
	Jogo.construcao.colocar(&"parede_porta", Q + Vector3i(9, 1, 8), 0)
	var certo := []
	certo.append(_plantar(&"muda_arvore", Vector3i(10, 0, 5)) != "")
	certo.append(_plantar(&"muda_arvore", Vector3i(5, 0, 10)) != "")
	certo.append(_plantar(&"muda_arvore", Vector3i(10, 0, 4)) == "")
	certo.append(_plantar(&"muda_arbusto", Vector3i(10, 0, 6)) == "")
	certo.append(_plantar(&"muda_arvore", Vector3i(10, 1, 10)) != "" and _plantar(&"muda_arbusto", Vector3i(10, 1, 10)) != "")  # no piso
	# a casa que chegou depois da muda: ela espera, e só vira árvore se a casa sair
	certo.append(_plantar(&"muda_mata", Vector3i(18, 0, 10)) == "")
	Jogo.construcao.colocar(&"fundacao", Q + Vector3i(13, 0, 9), 0)
	_ir(Vector3i(1, 0, 20))
	_passar(4.0)
	certo.append(_em(Vector3i(18, 0, 10)) == "meia_mata" and _em(Vector3i(10, 0, 4)) == "arvore" and _em(Vector3i(10, 0, 6)) == "arbusto")
	Jogo.construcao.quebrar(Q + Vector3i(14, 0, 10))
	_passar(0.1)
	certo.append(_em(Vector3i(18, 0, 10)) == "arvore_mata")
	# e a casa montada do lado da árvore crescida não desfaz a árvore
	Jogo.construcao.colocar(&"fundacao", Q + Vector3i(13, 0, 9), 0)
	_passar(1.0)
	certo.append(_em(Vector3i(18, 0, 10)) == "arvore_mata")
	_fechar()
	return _certo(certo)

func test_um_aperto_uma_muda() -> bool:
	await _abrir()
	_segurar(&"muda_arvore")
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.6
	await _quadros(4)
	Input.action_press("colocar")
	for k in 40:
		j.camera_rig._yaw += 0.05  # varrendo o chão com o botão apertado
		await _quadros(1)
	Input.action_release("colocar")
	await _quadros(2)
	var certo := [j.inventario.contar(&"muda_arvore") == 49]
	Input.action_press("colocar")
	await _quadros(4)
	Input.action_release("colocar")
	certo.append(j.inventario.contar(&"muda_arvore") == 48)
	certo.append(FASES.keys().all(func(id: StringName) -> bool: return Toque.se_coloca(id) and Dados.icone(id) != null and Modelos.item(id) != null and Dados.nome(id).begins_with("Muda")))
	_fechar()
	return _certo(certo)

func test_cresce_e_da_a_mesma_madeira() -> bool:
	await _abrir()
	var certo := []
	var x := 2
	for item: StringName in FASES:
		var c := Vector3i(x, 0, 3)
		var final: String = FASES[item][1]
		_plantar(item, c)
		_ir(Vector3i(20, 0, 20))
		_passar(0.5)
		certo.append(_em(c) == item and not m.barra(Q + c))
		_passar(1.2)
		certo.append(_em(c) == FASES[item][0] and not m.barra(Q + c))
		_passar(1.0)
		certo.append(_em(c) == FASES[item][0])
		_passar(0.5)
		certo.append(_em(c) == final and m.barra(Q + c) == (item != &"muda_arbusto"))
		certo.append((p.objetos.copa_em(Q + c) == final) == (item != &"muda_arbusto"))  # é o que o mapa pergunta
		var tem := _derrubar(p.objetos.em(Q + c))
		for id: String in ObjetoMundo.TIPOS[final]["solta"]:
			certo.append(tem.get(StringName(id), 0) == ObjetoMundo.TIPOS[final]["solta"][id])
		certo.append(_em(c) == "" and p.objetos.copa_em(Q + c) == "" and not m.ocupados.has(Q + c))
		_passar(10.0)
		certo.append(_em(c) == "")  # plantada que se corta não volta sozinha
		x += 3
	_fechar()
	return _certo(certo)

func test_nao_prende_ninguem() -> bool:
	await _abrir()
	var c := Vector3i(6, 0, 6)
	_plantar(&"muda_arvore", c)
	_ir(c)
	_passar(5.0)
	var certo := [_em(c) == "meia_arvore"]
	_ir(c + Vector3i(1, 0, 0))
	_passar(0.1)
	certo.append(_em(c) == "meia_arvore")
	_ir(c + Vector3i(9, 0, 0))
	var bicho := Jogo.fauna.criar("cervo", Vector3(Q + c) + Vector3(0.5, 0, 0.5))
	_passar(0.1)
	certo.append(_em(c) == "meia_arvore")
	bicho.corpo.position += Vector3(6, 0, 0)
	# bloco posto em cima também segura
	m.definir_bloco(Q + c + Vector3i(1, 3, 0), Mundo.Bloco.TABUA)
	_passar(0.1)
	certo.append(_em(c) == "meia_arvore")
	m.definir_bloco(Q + c + Vector3i(1, 3, 0), Mundo.Bloco.AR)
	_passar(0.1)
	certo.append(_em(c) == "arvore")
	_fechar()
	return _certo(certo)

func test_muda_volta_pra_mao() -> bool:
	await _abrir()
	var c := Vector3i(6, 0, 6)
	_plantar(&"muda_brejo", c)
	_segurar(&"")
	p.objetos.em(Q + c).interagir(j)
	var certo := [_em(c) == "", j.inventario.contar(&"muda_brejo") == 1]
	_plantar(&"muda_brejo", c)
	_ir(c + Vector3i(5, 0, 0))
	_passar(2.0)
	var tem := _derrubar(p.objetos.em(Q + c), &"")
	certo.append(tem == {&"muda_brejo": 1})
	_passar(5.0)
	certo.append(_em(c) == "")
	_fechar()
	return _certo(certo)

func test_vai_e_volta_no_save() -> bool:
	await _abrir()
	_plantar(&"muda_arvore", Vector3i(2, 0, 2))
	_plantar(&"muda_arbusto", Vector3i(2, 0, 8))
	_ir(Vector3i(20, 0, 20))
	_passar(3.1)
	p.objetos.em(Q + Vector3i(2, 0, 8)).interagir(j)  # colheu: a fruta tem hora pra voltar
	_plantar(&"muda_mata", Vector3i(6, 0, 2))
	_ir(Vector3i(20, 0, 20))
	_passar(1.5)
	_plantar(&"muda_pinheiro", Vector3i(10, 0, 2))
	p.objetos.em(Q + Vector3i(2, 0, 8)).fruta_em = Jogo.tempo + 30.0
	var salvo: String = JSON.stringify(Jogo.pomar.salvar())
	var tudo := func() -> Array: return [_em(Vector3i(2, 0, 2)), _em(Vector3i(2, 0, 8)), _em(Vector3i(6, 0, 2)), _em(Vector3i(10, 0, 2))]
	var antes: Array = tudo.call()
	var certo := [antes == ["arvore", "arbusto", "meia_mata", "muda_pinheiro"]]
	Jogo.pomar.carregar({})  # partida de antes das mudas
	certo.append(tudo.call() == ["", "", "", ""] and not m.barra(Q + Vector3i(2, 0, 2)))
	Jogo.pomar.carregar(JSON.parse_string(salvo))
	certo.append(tudo.call() == antes and m.barra(Q + Vector3i(2, 0, 2)))
	certo.append(JSON.stringify(Jogo.pomar.salvar()) == salvo)
	certo.append(p.objetos.em(Q + Vector3i(2, 0, 8)).texto_acao() == "")
	# o lugar é contado do centro: o mapa pode crescer em volta
	certo.append(Jogo.pomar.salvar()["lista"].any(func(l: Array) -> bool: return l.has(Q.x + 2 - Mundo.MEIO)))
	_ir(Vector3i(20, 0, 20))
	_passar(1.6)
	certo.append(tudo.call() == ["arvore", "arbusto", "arvore_mata", "meia_pinheiro"])
	# lixo no arquivo não derruba a partida
	Jogo.pomar.carregar({"lista": [["nada", 1, 2, 3, 4, 5, 6], [], 7, ["muda_arvore", 9999, 0, 0, 0, 0, 0]]})
	certo.append(Jogo.pomar.salvar()["lista"].is_empty())
	_fechar()
	return _certo(certo)

func _da_ilha(c: Vector3i) -> void:
	p.objetos._originais[Mundo.indice(Q + c)] = {"tipo": "arvore", "pos": Q + c}
	p.objetos._removidos.erase(Mundo.indice(Q + c))
	p.objetos._criar(Mundo.indice(Q + c))
	_derrubar(p.objetos.em(Q + c))

func test_quem_renasce_sozinha() -> bool:
	await _abrir()
	Jogo.construcao.colocar(&"bau", Q + Vector3i(2, 0, 2), 0)
	_da_ilha(Vector3i(6, 0, 2))
	_da_ilha(Vector3i(20, 0, 20))
	_da_ilha(Vector3i(20, 0, 4))
	_plantar(&"muda_arvore", Vector3i(20, 0, 4))  # no toco
	_ir(Vector3i(2, 0, 20))
	_passar(3.1)
	var certo := [_em(Vector3i(6, 0, 2)) == "", _em(Vector3i(20, 0, 20)) == "arvore", _em(Vector3i(20, 0, 4)) == "arvore"]
	_derrubar(p.objetos.em(Q + Vector3i(20, 0, 4)))
	_passar(0.1)
	certo.append(_em(Vector3i(20, 0, 4)) == "")  # cortou a plantada: a da ilha não salta na hora
	_passar(10.0)
	certo.append(_em(Vector3i(6, 0, 2)) == "")  # perto de construção, nunca
	_fechar()
	return _certo(certo)
