extends RefCounted
# Os acessórios que mudam o jeito de andar (tarefa O2): bota de mola, capa de morcego, garra de escalada, nadadeira e chapéu de pena.

const DT := 1.0 / 60.0
const CHAO := Vector3i(128, 40, 128)
const LUGAR := Inventario.ACESSORIOS[0]

var p: Principal
var j: Jogador

# Uma arena no céu: chão de pedra de 24 × 9, sem nada em cima.
func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)
	j.set_process(false)
	for x in range(-4, 20):
		for z in range(-4, 5):
			for y in range(-1, 20):
				Jogo.mundo.definir_bloco(CHAO + Vector3i(x, y, z), Mundo.Bloco.PEDRA if y == -1 else Mundo.Bloco.AR)
	j.camera_rig.usar(CameraRig.Modo.TERCEIRA)
	j.camera_rig._yaw = -PI / 2.0  # a frente é +X
	j.camera_rig.rotation = Vector3(0, -PI / 2.0, 0)

func _fechar() -> void:
	_solta()
	p.free()
	Jogo.pausar(false)

func _solta() -> void:
	for acao in ["pular", "mover_frente", "correr"]:
		Input.action_release(acao)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _veste(id: StringName) -> void:
	j.inventario.slots[LUGAR] = {"id": id, "n": 1} if id != &"" else null
	Eventos.inventario_mudou.emit()

func _parede(x: int, alto: int, tipo := Mundo.Bloco.PEDRA) -> void:
	for z in range(-4, 5):
		for y in range(0, 20):
			Jogo.mundo.definir_bloco(CHAO + Vector3i(x, y, z), tipo if y < alto else Mundo.Bloco.AR)

func _em(p_: Vector3) -> void:
	_solta()
	j._pular_pra(Vector3(CHAO) + p_)
	j.estamina = j.estamina_max
	_anda(0.1)

# Passa o tempo com estas teclas apertadas. Devolve o ponto mais alto, contado do chão.
func _anda(segundos: float, teclas: Array = []) -> float:
	for acao: String in ["pular", "mover_frente", "correr"]:
		if acao in teclas:
			Input.action_press(acao)
		else:
			Input.action_release(acao)
	var topo := j.corpo.position.y
	for k in roundi(segundos / DT):
		j._physics_process(DT)
		topo = maxf(topo, j.corpo.position.y)
	return topo - CHAO.y

func test_a_mola_sobe_dois_blocos_e_nao_tres() -> bool:
	await _abrir()
	var certo := []
	for id: StringName in [&"", &"bota_de_mola"]:
		for alto in [1, 2, 3]:
			_veste(id)
			_parede(3, alto)
			_em(Vector3(1.5, 0, 0.5))
			_anda(1.5, ["pular", "mover_frente"])
			certo.append((j.corpo.position.x > CHAO.x + 3.0) == (alto <= (1 if id == &"" else 2)))
	_parede(3, 0)
	_em(Vector3(1.5, 0, 0.5))
	var topo := _anda(0.8, ["pular"])
	certo.append(topo > 2.1 and topo < 2.6)
	_fechar()
	return _certo(certo, topo)

func _no_ar(alto: float) -> void:
	_em(Vector3(0.5, 0, 0.5))
	j._pular_pra(Vector3(CHAO) + Vector3(0.5, alto, 0.5))
	_anda(DT)

# Cai de 12 m: quanto tempo leva; e em quantos metros pra frente se vai nos primeiros 0,8 s.
func _queda(teclas: Array) -> Vector2:
	_no_ar(12)
	_anda(0.8, teclas + ["mover_frente"])
	var foi := j.corpo.position.x - CHAO.x - 0.5
	_no_ar(12)
	for k in 900:
		_anda(DT, teclas)
		if j.corpo.no_chao:
			return Vector2(k * DT, foi)
	return Vector2(INF, 0)

func test_a_capa_plana_so_com_o_pulo_apertado() -> bool:
	await _abrir()
	var sem := _queda(["pular"])
	_veste(&"capa_de_morcego")
	var solto := _queda([])
	var com := _queda(["pular"])
	var certo := [absf(sem.x - solto.x) < 0.05, sem.x < 1.2, com.x > 3.0 and com.x < 7.0, com.y > sem.y * 1.2]
	# chegou no chão planando, com a tecla ainda apertada: não quica
	certo.append(_anda(0.5, ["pular"]) < 0.1)
	_anda(0.05)
	certo.append(_anda(0.5, ["pular"]) > 1.0)
	# soltou no meio: cai
	_no_ar(14)
	_anda(1.0, ["pular"])
	var y := j.corpo.position.y
	certo.append(j.acessorios.planando())
	_anda(0.5)
	certo.append(not j.acessorios.planando() and y - j.corpo.position.y > 2.5)
	# planando a câmera desce com ele, sem tranco: nenhum passo muda a queda de uma vez
	_no_ar(18)
	_anda(0.9)
	var pior := 0.0
	for k in 30:
		var v := j.corpo.velocidade_y
		_anda(DT, ["pular"])
		pior = maxf(pior, absf(j.corpo.velocidade_y - v))
	certo.append(pior < 1.5)
	_fechar()
	return _certo(certo, [sem, solto, com, pior])

func test_a_garra_sobe_parede_gastando_folego() -> bool:
	await _abrir()
	var certo := []
	_parede(3, 8)
	_em(Vector3(1.5, 0, 0.5))
	_anda(4.0, ["pular", "mover_frente"])
	certo.append(j.corpo.position.x < CHAO.x + 3.0)  # sem ela, não
	_veste(&"garra_de_escalada")
	_em(Vector3(1.5, 0, 0.5))
	_anda(1.5, ["mover_frente"])
	certo.append(j.corpo.position.y < CHAO.y + 0.1 and not j.acessorios.agarrado())  # só encostar não sobe
	_anda(2.0, ["pular", "mover_frente"])
	var meio := j.corpo.position.y - CHAO.y
	for k in 120:  # e o boneco não sai de cima do corpo
		j._mover_boneco(j.corpo.position, DT)
	certo.append(j.boneco.corpo.position.length() < 0.3)
	certo.append_array([meio > 3.0, meio < 8.0, j.acessorios.agarrado(), j.estamina < j.estamina_max - 3.0])
	var antes := j.corpo.position.y
	_anda(1.0, ["mover_frente"])  # parou de subir: escorrega devagar
	certo.append(antes - j.corpo.position.y > 0.4 and antes - j.corpo.position.y < 2.0 and j.acessorios.agarrado())
	certo.append(_anda(4.0, ["pular", "mover_frente"]) >= 8.0 and j.corpo.position.x > CHAO.x + 3.0)  # passou por cima
	# muito alta: acaba o fôlego, e cai
	_parede(3, 19)
	_em(Vector3(1.5, 0, 0.5))
	var topo := _anda(12.0, ["pular", "mover_frente"])
	certo.append(topo > 9.0 and topo < 18.0)
	# de costas pra parede não pega
	_em(Vector3(1.5, 0, 0.5))
	certo.append(_anda(2.0, ["pular"]) < 1.5)
	# e teto continua sendo teto
	for x in range(0, 4):
		for z in range(-4, 5):
			Jogo.mundo.definir_bloco(CHAO + Vector3i(x, 4, z), Mundo.Bloco.PEDRA)
	_em(Vector3(1.5, 0, 0.5))
	certo.append(_anda(3.0, ["pular", "mover_frente"]) < 2.3)
	_fechar()
	return _certo(certo, [meio, topo])

func test_a_nadadeira_nada_depressa_e_cansa_menos() -> bool:
	await _abrir()
	var feito := {}
	for id: StringName in [&"", &"nadadeira"]:
		_veste(id)
		_solta()
		j._pular_pra(Vector3(330.5, Nado.BOIA, 40.5))
		j.estamina = j.estamina_max
		var de := j.corpo.position
		_anda(3.0, ["mover_frente"])
		feito[id] = Vector2(Vector2(j.corpo.position.x - de.x, j.corpo.position.z - de.z).length(), j.estamina_max - j.estamina)
	var certo := [feito[&"nadadeira"].x > feito[&""].x * 2.0, feito[&"nadadeira"].y < feito[&""].y * 0.4, feito[&"nadadeira"].y > 0.0]
	# em terra não muda nada
	_em(Vector3(0.5, 0, 0.5))
	_anda(1.0, ["mover_frente"])
	certo.append(absf(j.corpo.position.x - CHAO.x - 0.5 - j.velocidade_andar) < 0.2)
	_fechar()
	return _certo(certo, feito)

func test_a_pena_corre_mais_e_cansa_menos() -> bool:
	await _abrir()
	var feito := {}
	for id: StringName in [&"", &"chapeu_de_pena"]:
		_veste(id)
		_em(Vector3(-3.0, 0, 0.5))
		var de := j.corpo.position.x
		_anda(1.5, ["mover_frente", "correr"])
		feito[id] = Vector2(j.corpo.position.x - de, j.estamina_max - j.estamina)
	var certo := [feito[&"chapeu_de_pena"].x > feito[&""].x * 1.12, feito[&"chapeu_de_pena"].y < feito[&""].y * 0.75]
	_fechar()
	return _certo(certo, feito)

func test_os_cinco_aparecem_e_o_mesmo_canto_so_uma_vez() -> bool:
	await _abrir()
	var certo := []
	for id: StringName in [&"bota_de_mola", &"capa_de_morcego", &"garra_de_escalada", &"nadadeira", &"chapeu_de_pena"]:
		_veste(id)
		certo.append(j.boneco.enfeites.a_vista() == [id])
		certo.append(ResourceLoader.exists("res://assets/icones/%s.png" % id) and Ficha.numeros(id).size() > 0 and Ficha.serve(id) != "")
	j.inventario.slots[LUGAR + 1] = {"id": &"bota_de_mola", "n": 1}
	_veste(&"nadadeira")
	certo.append(j.boneco.enfeites.a_vista() == [&"nadadeira"] and j.inventario.usa(&"bota_de_mola"))
	_fechar()
	return _certo(certo)

# Na escada de corda (tarefa T3) quem segura são os degraus: nem a garra crava e cansa, nem a capa abre.
func test_na_escada_de_corda_a_garra_e_a_capa_ficam_quietas() -> bool:
	await _abrir()
	_parede(3, 12)
	Jogo.construcao.colocar(&"escada_corda", CHAO + Vector3i(2, 11, 0), 4 + Construcao.LADOS.find(Vector3i.RIGHT))
	var certo := []
	for id: StringName in [&"garra_de_escalada", &"capa_de_morcego"]:
		_veste(id)
		_em(Vector3(2.5, 0, 0.5))
		_anda(1.2, ["mover_frente", "pular"])
		certo.append_array([j.corpo.escada != null, j.corpo.position.y > CHAO.y + 2.5, not j.acessorios.agarrado(), not j.acessorios.planando(), j.estamina == j.estamina_max])
	_fechar()
	return _certo(certo)
