extends RefCounted
# Os acessórios de luta e de sorte (tarefa O3): coração de pedra, luva de arqueiro, colar de presas e pé de coelho.

const DT := 1.0 / 60.0
const LUGAR := Inventario.ACESSORIOS[0]

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)
	j.set_process(false)

func _fechar() -> void:
	for acao in ["quebrar", "mover_frente"]:
		Input.action_release(acao)
	p.free()
	Jogo.pausar(false)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _veste(id: StringName) -> void:
	j.inventario.slots[LUGAR] = {"id": id, "n": 1} if id != &"" else null
	Eventos.inventario_mudou.emit()

func _leva(dano: float) -> float:
	j.status.vida = 100.0
	j.receber({"dano": dano}, j.corpo.position + Vector3.FORWARD)
	return 100.0 - j.status.vida

func test_o_coracao_segura_um_quinto_e_pesa() -> bool:
	await _abrir()
	var certo := []
	for armadura: StringName in [&"", &"armadura_ferro", &"armadura_escama"]:
		j.inventario.slots[Inventario.ARMADURA] = {"id": armadura, "n": 1} if armadura != &"" else null
		_veste(&"")
		var sem := _leva(20.0)
		_veste(&"coracao_de_pedra")
		certo.append(is_equal_approx(_leva(20.0), sem * 0.8) and is_equal_approx(j.inventario.defesa(), 1.0 - sem * 0.8 / 20.0))
	# e quem está com ele e a melhor armadura ainda cai: umas 10 porretadas do ogro
	certo.append(34.0 * (1.0 - j.inventario.defesa()) * 11.0 > 100.0)
	var andou := {}
	for id: StringName in [&"", &"coracao_de_pedra"]:
		_veste(id)
		j._pular_pra(Jogo.mundo.comeco())
		var de := j.corpo.position
		Input.action_press("mover_frente")
		for k in 30:
			j._physics_process(DT)
		andou[id] = Vector2(j.corpo.position.x - de.x, j.corpo.position.z - de.z).length()
	certo.append(andou[&"coracao_de_pedra"] < andou[&""] * 0.97 and andou[&"coracao_de_pedra"] > andou[&""] * 0.88)
	_fechar()
	return _certo(certo, andou)

func test_a_luva_puxa_mais_depressa() -> bool:
	await _abrir()
	j.inventario.slots[0] = {"id": &"arco", "n": 1}
	j.inventario.slots[1] = {"id": &"flecha", "n": 20}
	j.selecionar(0)
	var levou := {}
	for id: StringName in [&"", &"luva_de_arqueiro"]:
		_veste(id)
		Input.action_release("quebrar")
		for k in 60:
			j._physics_process(DT)
		Input.action_press("quebrar")
		for k in 120:
			j._physics_process(DT)
			if j.arco.puxada >= 1.0:
				levou[id] = k * DT
				break
	_fechar()
	return _certo([levou.has(&"") and levou.has(&"luva_de_arqueiro") and levou[&"luva_de_arqueiro"] < levou[&""] * 0.72 and levou[&"luva_de_arqueiro"] > levou[&""] * 0.5], levou)

func test_o_colar_morde_quem_ja_esta_ferido() -> bool:
	await _abrir()
	var certo := []
	var viu := []
	var anota := func(_b: Animal, dano: float, forca: float, _c: bool) -> void: viu.append([dano, forca])
	Eventos.acertou.connect(anota)
	for flecha: bool in [false, true]:
		for id: StringName in [&"", &"colar_de_presas"]:
			_veste(id)
			for quanto: float in [1.0, 0.4]:
				var a := Jogo.fauna.criar("javali", j.corpo.position + Vector3(2, 0, 0))
				a.vida = a.vida_cheia() * quanto
				var tinha := a.vida
				Acoes.acertar(a, 2.0, j.corpo.position, 1.0, false, j, &"flecha" if flecha else &"espada_cobre", flecha)
				var mais := id != &"" and quanto < 0.5
				certo.append(is_equal_approx(tinha - a.vida, 2.6 if mais else 2.0) and is_equal_approx(viu[-1][0], tinha - a.vida) and (viu[-1][1] > 1.0) == mais)
				Jogo.fauna.sumir(a)
	Eventos.acertou.disconnect(anota)
	_fechar()
	return _certo(certo, viu)

func test_os_quatro_aparecem_com_ficha_e_icone() -> bool:
	await _abrir()
	var certo := []
	for id: StringName in [&"coracao_de_pedra", &"luva_de_arqueiro", &"colar_de_presas", &"pe_de_coelho"]:
		_veste(id)
		certo.append(j.boneco.enfeites.a_vista() == [id])
		certo.append(ResourceLoader.exists("res://assets/icones/%s.png" % id) and Ficha.numeros(id).size() > 0 and Ficha.serve(id) != "")
	_veste(&"luva_de_arqueiro")
	certo.append(j.de_perto._mao.calca == &"luva_de_arqueiro" and j.esquerda._mao.calca == &"luva_de_arqueiro" and j.inventario.na_mao() == &"luva_de_arqueiro")
	_fechar()
	return _certo(certo)
