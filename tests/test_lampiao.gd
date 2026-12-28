extends RefCounted
# O lampião na cintura: o que entra lá, a luz com as mãos ocupadas, acender e apagar em cada jeito de jogar, save e desmaio (tarefa L101).

const L := Inventario.CINTURA
const S := Inventario.SEGUNDA

var p: Principal
var j: Jogador

func _abrir(modo := -1) -> void:
	Opcoes.mudar("botoes", {})
	Toque.usando = modo >= 0
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Opcoes.mudar("modo_toque", maxi(modo, 0))
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	await _quadros(3)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Controle.usando = false
	Opcoes.mudar("modo_toque", 0)

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame
		await Engine.get_main_loop().process_frame

func _por(i: int, id: StringName, n := 1) -> void:
	j.inventario.slots[i] = {"id": id, "n": n} if id != &"" else null
	Eventos.inventario_mudou.emit()

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func test_na_cintura_entra_um_lampiao() -> bool:
	var inv := Inventario.do_jogador()
	var entram := []
	for id: String in Dados.itens:
		inv.preso = {"id": StringName(id), "n": 1}
		inv.slots[L] = null
		inv.clicar(L)
		if inv.slots[L] != null:
			entram.append(id)
	inv.slots[L] = null
	inv.preso = {"id": &"lampiao", "n": 3}
	inv.clicar(L)
	entram.sort()
	var certo := [entram == ["coracao_de_pedra", "ima_de_cobre", "lampiao", "lanterna_do_rei", "pe_de_coelho"], inv.slots[L] == {"id": &"lampiao", "n": 1}, inv.preso["n"] == 2, inv.contar(&"lampiao") == 0, inv.veste() == {"cintura": &"lampiao"}]
	inv.clicar(L)  # já tem um
	certo.append(inv.preso["n"] == 2 and inv.slots[L]["n"] == 1)
	return _certo(certo) and Bau.new().slots.slots.size() == Inventario.BAU

func test_shift_pendura_e_guarda() -> bool:
	var inv := Inventario.do_jogador()
	inv.slots[8] = {"id": &"lampiao", "n": 2}
	inv.slots[9] = {"id": &"tocha", "n": 4}
	inv.trocar_de_fileira(8)
	inv.trocar_de_fileira(9)  # tocha não tem lugar no corpo: vai pra barra
	var certo := [inv.no(L) == &"lampiao", inv.slots[8]["n"] == 1, inv.no(0) == &"tocha", inv.no(S) == &""]
	inv.trocar_de_fileira(L)
	return _certo(certo + [inv.slots[L] == null, inv.contar(&"lampiao") == 2])

func _luzes() -> int:
	return p.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree() and not l is DirectionalLight3D and (j.is_ancestor_of(l))).size()

# Com espada e escudo se enxerga. A da mão ganha, e nunca são duas: no celular fraco cada luz pesa.
func test_uma_luz_so_e_a_da_mao_ganha() -> bool:
	await _abrir()
	j.selecionar(0)
	_por(0, &"espada_ferro")
	_por(S, &"tocha")
	await _quadros(20)
	var com_tocha := _luzes()
	_por(S, &"escudo_ferro")
	await _quadros(20)
	var certo := [not j._tocha.visible, _luzes() == 0]
	_por(L, &"lampiao")
	await _quadros(20)
	certo.append_array([j._tocha.visible, j._tocha._luz.omni_range == Fogo.NA_CINTURA, _luzes() == com_tocha, j.lampiao.alumia, not j._tocha._luz.shadow_enabled])
	certo.append(Fogo.NA_CINTURA < Fogo.ALCANCE[&"tocha"])
	for id: StringName in [&"tocha", &"lampiao"]:
		_por(S, id)
		await _quadros(20)
		certo.append_array([j._tocha._luz.omni_range == Fogo.ALCANCE[id], _luzes() == com_tocha, not j.lampiao.alumia])
	_por(S, &"escudo_ferro")
	j.lampiao.trocar()
	await _quadros(20)
	certo.append_array([not j._tocha.visible, _luzes() == 0])
	_por(S, &"tocha")  # apagar o da cintura não apaga a tocha
	await _quadros(2)
	certo.append(j._tocha.visible)
	_fechar()
	return _certo(certo)

func test_sem_lampiao_o_comando_explica() -> bool:
	await _abrir()
	var ouvi := []
	var ouve := func(t: String) -> void: ouvi.append(t)
	Eventos.aviso.connect(ouve)
	j.lampiao.trocar()
	Eventos.aviso.disconnect(ouve)
	var certo := [ouvi == [Lampiao.NENHUM], j.lampiao.aceso]
	_fechar()
	return _certo(certo)

func test_acende_e_apaga_na_tecla_no_controle_e_no_dedo() -> bool:
	var certo := []
	for modo: int in [-1, 0, 1]:
		await _abrir(modo)
		if modo >= 0:
			certo.append(not p.toque.a_vista("lampiao"))
		_por(L, &"lampiao")
		await _quadros(2)
		for vez in 2:
			if modo < 0:
				for apertou: bool in [true, false]:
					var e: InputEvent = InputEventKey.new() if vez == 0 else InputEventJoypadButton.new()
					if vez == 0:
						e.physical_keycode = Teclas.da("lampiao")
					else:
						e.button_index = Teclas.da("lampiao", true)
					e.pressed = apertou
					Input.parse_input_event(e)
					await _quadros(2)
			else:
				certo.append(p.toque.a_vista("lampiao"))
				for encosta: bool in [true, false]:
					var e := InputEventScreenTouch.new()
					e.position = Engine.get_main_loop().root.get_final_transform() * p.toque.centro("lampiao")
					e.pressed = encosta
					Input.parse_input_event(e)
					await _quadros(2)
			certo.append(j.lampiao.aceso == (vez == 1))
			certo.append(j.boneco.cinto.aceso == j.lampiao.aceso)
		_fechar()
	return _certo(certo)

# Quem já tinha posto outra coisa no L, ou no direcional → do controle, continua com ela, e o lampião acha outro lugar.
func test_quem_ja_usava_a_tecla_nao_perde_nada() -> bool:
	var certo := []
	for caso: Array in [["teclas", {"rolar": KEY_L}, false], ["botoes_do_controle", {"mapa": JOY_BUTTON_DPAD_RIGHT}, true], ["botoes_do_controle", {"mapa": JOY_BUTTON_DPAD_RIGHT, "largar": JOY_BUTTON_DPAD_LEFT}, true]]:
		Opcoes.mudar(caso[0], caso[1])
		Teclas.aplicar()
		for acao: String in caso[1]:
			certo.append(Teclas.da(acao, caso[2]) == caso[1][acao])
		var usados := {}
		for acao: String in Teclas.todas(caso[2]):
			var c := Teclas.da(acao, caso[2])
			certo.append(c == Teclas.NENHUMA and acao == "defender" or c != Teclas.NENHUMA and not usados.has(c))
			usados[c] = true
		Opcoes.mudar(caso[0], {})
	Teclas.aplicar()
	return _certo(certo)

# A partida do dono: casaco vestido e lampião na segunda mão, gravados com dois lugares no corpo.
func test_save_novo_e_antigo() -> bool:
	await _abrir()
	_por(L, &"lampiao")
	j.lampiao.acender(false)
	var d: Dictionary = JSON.parse_string(JSON.stringify(j.salvar()))
	_por(L, &"")
	j.lampiao.acender(true)
	j.carregar(d)
	var certo := [j.inventario.no(L) == &"lampiao", not j.lampiao.aceso, not j.boneco.cinto.aceso, j.boneco.cinto.visible]
	d["corpo"] = [["casaco", 1], ["lampiao", 1]]
	d.erase("lampiao")
	j.carregar(d)
	certo.append_array([j.inventario.no(L) == &"", j.inventario.slots[S] == {"id": &"lampiao", "n": 1}, j.vestido(), j.lampiao.aceso, not j.boneco.cinto.visible])
	d.erase("corpo")  # de antes dos lugares do corpo
	j.carregar(d)
	certo.append(j.inventario.no(L) == &"" and j.inventario.no(S) == &"")
	_fechar()
	return _certo(certo)

func test_desmaiar_nao_tira_e_o_corpo_mostra() -> bool:
	await _abrir()
	_por(L, &"lampiao")
	_por(3, &"madeira", 10)
	j.renascer()
	var c: Caido = Jogo.caidos.lista[0]
	var certo := [j.inventario.no(L) == &"lampiao", c._boneco.cinto.visible, not c.tem.any(func(s: Dictionary) -> bool: return s["id"] == &"lampiao")]
	var d: Dictionary = JSON.parse_string(JSON.stringify(Jogo.caidos.salvar()))
	Jogo.caidos.carregar(d)
	certo.append(Jogo.caidos.lista[0]._boneco.cinto.visible)
	d["lista"][0].resize(6)  # corpo de partida antiga
	Jogo.caidos.carregar(d)
	certo.append(Jogo.caidos.lista.size() == 1 and not Jogo.caidos.lista[0]._boneco.cinto.visible)
	_fechar()
	return _certo(certo)

# Andando, correndo, pulando e rolando, com e sem casaco: ele não entra na coxa nem no tronco, e não passa pra baixo do chão.
func test_nao_atravessa_o_corpo_nem_o_chao() -> bool:
	var certo := true
	for casaco: bool in [false, true]:
		var b := Boneco.new()
		b.montar()
		Engine.get_main_loop().root.add_child(b)
		b.agasalhar(casaco)
		b.vestir({"cintura": &"lampiao"})
		b.rola = Rolamento.new(null)
		for k in 400:
			if k == 300:
				b.rola.numero += 1
			b.animar(1.0 / 60.0, k > 60, k > 180, 0.0, k > 240 and k < 280)
			var no_lampiao := b.cinto._coisa.global_transform
			var meio := no_lampiao * Vector3(0, 0.2, 0)
			for parte: Node3D in [b.pernas[0], b.tronco]:
				var caixa := (parte.get_child(0) as MeshInstance3D).get_aabb().grow(0.03)  # a largura dele
				if parte == b.tronco:
					caixa = AABB(Vector3(-0.21, -0.01, -0.12), Vector3(0.42, 0.6, 0.24))
				if not b.cambalhota.ativa() and caixa.has_point(parte.global_transform.affine_inverse() * meio):
					print("   quadro ", k, ", casaco ", casaco, ": dentro de ", parte.name)
					certo = false
			for y: float in [0.0, 0.5]:
				if (no_lampiao * Vector3(0, y, 0)).y < 0.0:
					print("   quadro ", k, ", casaco ", casaco, ": embaixo do chão")
					certo = false
		b.free()
	return certo
