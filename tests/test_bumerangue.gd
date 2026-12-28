extends RefCounted
# O bumerangue (tarefa X6): vai, bate uma vez em cada um, volta pra mão, e traz o que achou.

const DT := 1.0 / 60.0
const CHAO := Vector3i(128, 40, 128)
var p: Principal
var j: Jogador

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

# Um corredor no céu, com a frente em +X.
func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	for a in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	j = p.jogador
	j.set_physics_process(false)
	j.set_process(false)
	for x in range(-4, 24):
		for z in range(-5, 6):
			for y in range(-1, 9):
				Jogo.mundo.definir_bloco(CHAO + Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == -1 else Mundo.Bloco.AR)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j._pular_pra(Vector3(CHAO) + Vector3(0.5, 0, 0.5))
	_olha(0.0)
	j.inventario.slots[0] = {"id": &"bumerangue", "n": 1}
	j.selecionar(0)
	j._physics_process(DT)

func _olha(sobe: float) -> void:
	j.camera_rig._yaw = -PI / 2.0
	j.camera_rig._pitch = sobe
	j.camera_rig.rotation = Vector3(sobe, -PI / 2.0, 0)
	j.camera_rig.position = j.corpo.position + Jogador.OLHOS

func _fechar() -> void:
	Input.action_release("quebrar")
	p.free()
	Jogo.pausar(false)

# Um aperto, e o tempo até ele voltar. Devolve [segundos, o mais longe que foi].
func _joga() -> Array:
	Input.action_press("quebrar")
	j._physics_process(DT)
	Input.action_release("quebrar")
	var s := DT
	var longe := 0.0
	while j.bumerangue.fora() and s < 6.0:
		j._physics_process(DT)
		s += DT
		longe = maxf(longe, j.bumerangue.ponto.x - j.corpo.position.x)
	return [s, longe]

func _espera() -> void:
	for k in 25:
		j._physics_process(DT)

func _bicho(especie: String, x: float, z := 0.5) -> Animal:
	var a := Jogo.fauna.criar(especie, Vector3(CHAO) + Vector3(x, 0, z))
	a.set_physics_process(false)
	return a

func test_vai_ate_o_fim_e_volta_pra_mao() -> bool:
	await _abrir()
	var foi := _joga()
	var certo := [not j.bumerangue.fora(), foi[1] > Bumerangue.ALCANCE - 1.0, foi[1] < Bumerangue.ALCANCE + 1.5, foi[0] > 1.0, foi[0] < 3.0, j.inventario.contar(&"bumerangue") == 1, j.bumerangue.numero == 1]
	# quem anda também recebe
	_espera()
	Input.action_press("quebrar")
	j._physics_process(DT)
	Input.action_release("quebrar")
	certo.append(j.bumerangue.fora() and not j.boneco.mao_vazia)
	j.bumerangue.desenhar(DT)
	certo.append(j.boneco.mao_vazia and j.de_perto.mao_vazia)
	j._pular_pra(Vector3(CHAO) + Vector3(0.5, 0, 4.5))
	for k in 240:
		j._physics_process(DT)
	j.bumerangue.desenhar(DT)
	certo.append_array([not j.bumerangue.fora(), not j.boneco.mao_vazia])
	_fechar()
	return _certo(certo, foi)

func test_bate_uma_vez_em_cada_um_do_bando() -> bool:
	await _abrir()
	var perto := _bicho("lobo", 5.0)
	var atras := _bicho("lobo", 6.5, 0.9)
	var longe := _bicho("lobo", 12.0)
	var fora := _bicho("lobo", 5.0, 3.6)
	var cheia := perto.vida
	var foi := _joga()
	var dano: float = Dados.item(&"bumerangue")["dano"]
	var certo := [is_equal_approx(cheia - perto.vida, dano), is_equal_approx(cheia - atras.vida, dano), longe.vida == cheia, fora.vida == cheia, foi[1] < 9.5]
	var vidas := [perto.vida, atras.vida, longe.vida, fora.vida]
	_fechar()
	return _certo(certo, [foi, cheia, vidas])

func test_bloco_para_a_ida_e_ele_volta() -> bool:
	await _abrir()
	for y in range(0, 5):
		for z in range(-5, 6):
			Jogo.mundo.definir_bloco(CHAO + Vector3i(6, y, z), Mundo.Bloco.PEDRA)
	var atras := _bicho("lobo", 8.0)
	var cheia := atras.vida
	var foi := _joga()
	var certo := [foi[1] < 5.8, foi[1] > 4.5, atras.vida == cheia, not j.bumerangue.fora()]
	_fechar()
	return _certo(certo, foi)

func test_traz_item_flecha_e_fruta() -> bool:
	await _abrir()
	# num degrau alto, onde a mão não chega
	for z in range(-1, 2):
		Jogo.mundo.definir_bloco(CHAO + Vector3i(9, 3, z), Mundo.Bloco.PEDRA)
	var d := Jogo.drops.soltar(&"cristal", 2, Vector3(CHAO) + Vector3(9.5, 4.2, 0.5))
	for k in 30:
		d._physics_process(DT)
	_olha(atan2(4.4 - 1.62, 9.0))
	_joga()
	for k in 40:
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			d._physics_process(DT)
	var certo := [j.inventario.contar(&"cristal") == 2, Jogo.progressao.feito("trouxe")]
	# cogumelo no chão
	_olha(-0.24)
	_espera()
	_planta("cogumelo", CHAO + Vector3i(6, 0, 0))
	_joga()
	certo.append(j.inventario.contar(&"cogumelo") == 1)
	_fechar()
	return _certo(certo)

func _planta(tipo: String, onde: Vector3i) -> void:
	var o := ObjetoMundo.new()
	o.configurar(tipo, onde)
	o.fincar(Jogo.mundo)
	Jogo.mundo.add_child(o)

# Na árvore ele bate no tronco, e não na caixa em volta dela (tarefa O20).
func test_passa_do_lado_do_tronco_e_bate_nele() -> bool:
	var longes := []
	for lado: float in [0.0, 0.48]:
		await _abrir()
		_planta("arvore_mata", CHAO + Vector3i(5, 0, 0))
		j._pular_pra(Vector3(CHAO) + Vector3(0.5, 0, 0.5 + lado))
		_olha(0.0)
		j._physics_process(DT)
		longes.append(_joga()[1])
		_fechar()
	return _certo([longes[0] > 4.3 and longes[0] < 5.0, longes[1] > 9.0], longes)

func test_segurando_sai_de_novo_e_trocar_de_item_nao_perde() -> bool:
	await _abrir()
	Input.action_press("quebrar")
	for k in 400:
		j._physics_process(DT)
	Input.action_release("quebrar")
	var vezes := j.bumerangue.numero
	for k in 200:
		j._physics_process(DT)
	var certo := [vezes >= 2, vezes <= 5, not j.bumerangue.fora()]
	Input.action_press("quebrar")
	j._physics_process(DT)
	Input.action_release("quebrar")
	j.selecionar(3)
	for k in 240:
		j._physics_process(DT)
	certo.append_array([not j.bumerangue.fora(), j.inventario.contar(&"bumerangue") == 1])
	# e desmaiar com ele no ar também não
	j.selecionar(0)
	Input.action_press("quebrar")
	j._physics_process(DT)
	Input.action_release("quebrar")
	j.renascer()
	certo.append_array([not j.bumerangue.fora(), j.inventario.contar(&"bumerangue") == 1])
	_fechar()
	return _certo(certo, vezes)

# Parado na frente de um bicho só: mais devagar que a espada de cobre, mais que o arco com flecha de pedra.
func test_fica_entre_a_espada_e_o_arco() -> bool:
	await _abrir()
	var a := _bicho("ogro", 4.0)
	var antes := a.vida
	Input.action_press("quebrar")
	for k in 600:
		j._physics_process(DT)
	Input.action_release("quebrar")
	var por_s := (antes - a.vida) / 10.0
	var espada := Acoes.dano_em_bicho(&"espada_cobre") * Golpe.por_segundo(&"espada_cobre")
	var arco := Flechas.dano(&"flecha", 1.0) / (Arco.PUXA_S + Arco.ENTRE_S)
	_fechar()
	return _certo([por_s < espada * 0.85, por_s > arco], [por_s, espada, arco])

func test_ficha_receita_e_quest() -> bool:
	var n := Ficha.numeros(&"bumerangue")
	var certo := [Ficha.tipo(&"bumerangue") == "bumerangue", n.size() == 2, n[0]["valor"] == float(Dados.item(&"bumerangue")["dano"]), n[1]["valor"] == Bumerangue.ALCANCE]
	certo.append(Dados.receitas().any(func(r: Dictionary) -> bool: return r["id"] == "bumerangue" and r["custo"].has("gosma")))
	certo.append(Caminhos.no("bumerangue")["condicoes"] == ["fabricou:bumerangue", "trouxe"])
	return _certo(certo)
