extends RefCounted
# O que cada bicho faz ao levar uma flecha (tarefa L111). Num campo no céu; os passos são contados na mão. Quem atira não erra: é o pior caso.

const DT := 1.0 / 60.0
const Y := 51
const PE := Vector3(128.5, Y, 128.5)
const ENTRE := 1.25   # s entre um tiro e outro, com a força toda

var p: Principal
var j: Jogador
var _levou := 0.0

func _abrir(hora := 170.0) -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	Jogo.covil.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	Jogo.fauna.sorte.seed = 7
	Jogo.tempo = hora
	for x in range(94, 164):
		for z in range(86, 162):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
	j.set_physics_process(false)
	_por(PE)
	await Engine.get_main_loop().process_frame

# Outro caso na mesma partida: abrir uma nova custa segundos.
func _de_novo() -> void:
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	_pilar(0)
	Jogo.fauna.sorte.seed = 7

func _fechar() -> void:
	p.free()

func _por(onde: Vector3) -> void:
	j._pular_pra(onde)

func _pilar(alto: int) -> void:
	for y in 6:
		Jogo.mundo.definir_bloco(Vector3i(128, Y + y, 128), Mundo.Bloco.PEDRA if y < alto else Mundo.Bloco.AR)
	_por(PE + Vector3.UP * alto)

func _bicho(especie: String, longe: float, giro := 0.0, bando := 0) -> Animal:
	var a := Jogo.fauna.criar(especie, PE + Vector3.FORWARD.rotated(Vector3.UP, giro) * longe)
	a.set_physics_process(false)
	a.bando = bando
	a.casa = a.corpo.position
	return a

func _longe(a: Animal) -> float:
	return Fauna._distancia(a.corpo.position, j.corpo.position)

# Anda todo mundo; a cada ENTRE segundos, uma flecha no mais perto. Devolve quanto tempo o mais perto ficou a menos de `perto` m.
func _brigar(lista: Array, segundos: float, dano := 0.0, perto := 12.0) -> float:
	var ali := 0.0
	var tiro := ENTRE
	for i in int(segundos / DT):
		var vivos := lista.filter(func(a: Variant) -> bool: return is_instance_valid(a) and a.vida > 0 and not a.is_queued_for_deletion())
		if vivos.is_empty():
			break
		Jogo.tempo += DT
		tiro -= DT
		if tiro <= 0 and dano > 0:
			tiro = ENTRE
			vivos.sort_custom(func(a: Animal, b: Animal) -> bool: return _longe(a) < _longe(b))
			vivos[0].flechado(dano, j.corpo.position, Flechas.LEVE)
		for a: Animal in vivos:
			if a.vida > 0:
				a._physics_process(DT)
		if vivos.any(func(a: Animal) -> bool: return _longe(a) < perto):
			ali += DT
		_levou += 100.0 - j.status.vida
		j.status.vida = 100.0
	return ali

func test_o_lobo_flechado_vem_sozinho_e_o_goblin_traz_o_bando() -> bool:
	var certo := true
	await _abrir()
	for caso: Array in [["lobo", 1], ["goblin", 3]]:
		_de_novo()
		var bando := [_bicho(caso[0], 26.0, 0.0, 5), _bicho(caso[0], 26.0, 0.09, 5), _bicho(caso[0], 26.0, -0.09, 5)]
		bando[0].flechado(2.0, j.corpo.position, Flechas.LEVE)
		_brigar(bando, 1.5)
		var bravos := bando.filter(func(a: Animal) -> bool: return a.atencao.fase == Atencao.Fase.BRAVO).size()
		var veio := _longe(bando[0])
		if bravos != caso[1] or veio > 23.0:
			print(caso[0], ": ", bravos, " vieram, e o flechado está a ", veio, " m")
			certo = false
	_fechar()
	return certo

func test_no_chao_ele_chega_e_morde() -> bool:
	var certo := true
	await _abrir()
	for especie: String in ["lobo", "javali"]:
		_de_novo()
		var a := _bicho(especie, 24.0)
		a.vida = 1000.0
		_brigar([a], 14.0, 5.0)
		if a.ataque.acertos == 0:
			print(especie, " não chegou: está a ", _longe(a))
			certo = false
	_fechar()
	return certo

func test_cervo_flechado_ou_por_pouco_dispara() -> bool:
	var certo := true
	await _abrir(60.0)
	for raspou: bool in [false, true]:
		_de_novo()
		var a := _bicho("cervo", 14.0)
		if raspou:
			a.ouvir_flecha(a.corpo.position + Vector3.RIGHT * 2.0, j.corpo.position)
		else:
			a.flechado(1.0, j.corpo.position, Flechas.LEVE)
		_brigar([a], 4.0)
		if _longe(a) < 28.0:
			print("raspou: ", raspou, ", parou a ", _longe(a))
			certo = false
	_fechar()
	return certo

func test_flecha_do_lado_so_faz_o_calmo_olhar() -> bool:
	await _abrir()
	var a := _bicho("lobo", 26.0)
	a.ouvir_flecha(a.corpo.position + Vector3.RIGHT * 2.0, j.corpo.position)
	a._physics_process(DT)
	var certo := a.atencao.fase == Atencao.Fase.DESCONFIA
	_fechar()
	return certo

# Em cima de um pilar, ninguém fica embaixo servindo de alvo. (O goblin fica, e joga pedra: ver abaixo.)
func test_de_cima_do_pilar_eles_vao_embora() -> bool:
	var certo := true
	await _abrir()
	for especie: String in ["lobo", "javali"]:
		_de_novo()
		_pilar(4)
		var bando := [_bicho(especie, 9.0, 0.0, 5), _bicho(especie, 9.0, 0.3, 5)]
		for a: Animal in bando:
			a.vida = 1000.0
		var ali := _brigar(bando, 28.0, 5.0, 10.0)
		if ali > 11.0:
			print(especie, " ficou ", ali, " s embaixo do pilar")
			certo = false
	_fechar()
	return certo

# O ogro: nem do pilar, nem de fora da coleira, nem com a flecha mais forte sem errar nenhuma.
func test_o_ogro_nao_cai_de_longe_de_graca() -> bool:
	var certo := true
	await _abrir()
	for caso: Array in [["do pilar", 10.0, 5], ["de longe", 34.0, 0]]:
		_de_novo()
		if caso[2] > 0:
			_pilar(caso[2])
		var a := _bicho("ogro", caso[1])
		a.quintal = 6.0
		var menor := a.vida
		for k in 8:
			_brigar([a], 10.0, 8.0)
			menor = minf(menor, a.vida)
		if menor < a.vida_cheia() * 0.6 or a.vida < a.vida_cheia() * 0.75:
			print(caso[0], ": em 80 s foi a ", menor, " e terminou com ", a.vida, " de ", a.vida_cheia())
			certo = false
	_fechar()
	return certo

# E quem desceu pra brigar, briga: com a pessoa ao alcance, ele não foge da flecha.
func test_o_ogro_no_chao_continua_vindo() -> bool:
	await _abrir()
	var a := _bicho("ogro", 14.0)
	a.quintal = 6.0
	var antes := a.vida
	_brigar([a], 20.0, 5.0)
	var certo := a.vida < antes - 60.0 and a.ataque.acertos > 0
	if not certo:
		print("vida ", a.vida, " de ", antes, ", acertou ", a.ataque.acertos, ", está a ", _longe(a))
	_fechar()
	return certo

# O bando não cai de graça de cima de um pilar (tarefa L113): quem sobe leva pedra, e o escudo segura.
func test_goblin_joga_pedra_em_quem_subiu() -> bool:
	await _abrir()
	var tirou := []
	for escudo: bool in [false, true]:
		_de_novo()
		_pilar(4)
		j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_ferro", "n": 1} if escudo else null
		j.escudo.erguido = escudo
		j.escudo._ha = 1.0
		j.estamina = 1000.0
		j.camera_rig._yaw = 0.0
		var bando := [_bicho("goblin", 8.0, 0.0, 5), _bicho("goblin", 8.0, 0.25, 5), _bicho("goblin", 8.0, -0.25, 5)]
		for a: Animal in bando:
			a.vida = 1000.0
		_levou = 0.0
		_brigar(bando, 20.0, 5.0)
		tirou.append(_levou)
	_fechar()
	var certo: bool = tirou[0] >= 30.0 and tirou[1] < tirou[0] * 0.5
	if not certo:
		print("de pedra levou ", tirou[0], ", e com escudo ", tirou[1])
	return certo

# De arco esticado na cara do bando, eles vão juntos; de espada, um por vez.
func test_o_bando_avanca_junto_em_quem_puxa_o_arco() -> bool:
	await _abrir()
	var juntos := []
	for puxa: bool in [false, true]:
		_de_novo()
		var bando := []
		for k in 4:
			bando.append(_bicho("goblin", 6.0, k * TAU / 4.0, 5))
			bando[k].atencao.ultimo = j.corpo.position
		bando[0].atencao.enfurecer()
		var maior := 0
		for i in 240:
			j.arco.puxada = 0.8 if puxa else 0.0
			for a: Goblin in bando:
				a._physics_process(DT)
			maior = maxi(maior, bando.filter(func(a: Goblin) -> bool: return a._avanca or a.ataque.armado()).size())
		juntos.append(maior)
	_fechar()
	if juntos[0] != 1 or juntos[1] < 2 or juntos[1] > Goblin.CONTRA_ARCO:
		print("avançam juntos: ", juntos)
		return false
	return true
