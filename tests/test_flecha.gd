extends RefCounted
# A flecha no mundo (tarefa L108): voa em curva, tira conforme a força, finca, volta pra mochila e às vezes se perde. Num tablado no céu; os passos são contados na mão.

const DT := 1.0 / 60.0
const Y := 51
const PE := Vector3(128.5, Y, 134.5)

var p: Principal
var j: Jogador
var _tirou := []

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(120, 138):
		for z in range(96, 140):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
	j._pular_pra(PE)
	j.set_physics_process(false)
	Jogo.flechas.set_physics_process(false)
	Jogo.flechas.quebra = 0.0
	_tirou = []
	Eventos.acertou.connect(_ao_acertar)
	await Engine.get_main_loop().process_frame

func _fechar() -> void:
	Eventos.acertou.disconnect(_ao_acertar)
	p.free()

func _ao_acertar(_bicho: Animal, dano: float, _forca: float, _cansado: bool) -> void:
	_tirou.append(dano)

func _parede(z: int, id := Mundo.Bloco.PEDRA) -> void:
	for x in range(124, 134):
		for y in range(Y, Y + 6):
			Jogo.mundo.definir_bloco(Vector3i(x, y, z), id)

func _bicho(especie: String, longe: float) -> Animal:
	var a := Jogo.fauna.criar(especie, PE + Vector3.FORWARD * longe)
	a.set_physics_process(false)
	return a

func _atirar(forca := 1.0, id := &"flecha", dir := Vector3.FORWARD, de := PE + Vector3.UP * 1.5) -> Flecha:
	return Jogo.flechas.atirar(j, id, de, dir, forca)

# Anda até não ter flecha no ar. Devolve por onde a primeira passou.
func _voar(segundos := 5.0) -> Array[Vector3]:
	var caminho: Array[Vector3] = []
	for i in int(segundos / DT):
		var no_ar := Jogo.flechas.voando()
		if no_ar.is_empty():
			break
		caminho.append(no_ar[0].position)
		Jogo.flechas.passo(DT)
	return caminho

func _fincadas() -> Array[Drop]:
	return Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.fincado)

func test_a_forca_manda_no_dano_e_na_distancia() -> bool:
	var certo := is_equal_approx(Flechas.dano(&"flecha", 1.0), 5.0) and is_equal_approx(Flechas.dano(&"flecha_cobre", 1.0), 8.0) \
		and is_equal_approx(Flechas.dano(&"flecha", 0.5), 2.5) and Acoes.dano_em_bicho(&"flecha") <= 1.0
	await _abrir()
	var longe := []
	for forca: float in [0.5, 1.0]:
		_atirar(forca)
		var caminho := _voar()
		longe.append(PE.z - caminho[-1].z)
	certo = certo and longe[0] > 6.0 and longe[0] < 13.0 and longe[1] > longe[0] * 1.7
	if not certo:
		print("no chão a ", longe, " m, com meia força e com toda")
	_fechar()
	return certo

func test_faz_curva_e_aponta_pra_onde_vai() -> bool:
	await _abrir()
	var f := _atirar(1.0, &"flecha", Vector3(0, 0.35, -1).normalized())
	var alto := 0.0
	var subia := f.basis.y.y
	var descia := 1.0
	for i in 400:
		if Jogo.flechas.voando().is_empty():
			break
		alto = maxf(alto, f.position.y)
		descia = f.basis.y.y  # o modelo é em pé: a ponta é o +Y
		Jogo.flechas.passo(DT)
	var certo := alto > PE.y + 2.5 and subia > 0.2 and descia < -0.2
	if not certo:
		print("subiu a ", alto - PE.y, ", apontando ", subia, " e depois ", descia)
	_fechar()
	return certo

func test_mirando_num_ponto_ela_chega_nele() -> bool:
	var certo := true
	for longe: float in [4.0, 12.0, 25.0]:
		for sobe: float in [-3.0, 0.0, 4.0]:
			for forca: float in [0.6, 1.0]:
				var ate := Vector3(1.0, sobe, -longe)
				var dir := Flechas.mirar(Vector3.ZERO, ate, forca)
				var v := dir * Flechas.velocidade(forca)
				var plano := Vector2(v.x, v.z).length()
				var t := Vector2(ate.x, ate.z).length() / plano
				var chega := v * t + Vector3.DOWN * Flechas.PESO * t * t / 2.0
				if longe > 12.0 and forca < 1.0:
					continue  # longe demais pra essa força
				if chega.distance_to(ate) > 0.05:
					print("a ", longe, " m, ", sobe, " acima, força ", forca, ": passou a ", chega.distance_to(ate))
					certo = false
	return certo

func test_finca_no_bloco_e_se_pega_de_volta() -> bool:
	await _abrir()
	_parede(124)
	_atirar()
	_voar()
	var la := _fincadas()
	var certo := la.size() == 1 and la[0].id == &"flecha" and absf(la[0].position.z - 125.0) < 0.35 and la[0].position.y > Y + 1.0
	if not certo:
		print("fincadas: ", la.map(func(d: Drop) -> Vector3: return d.position))
		_fechar()
		return false
	var d: Drop = la[0]
	var onde := d.position
	for i in 120:
		d._physics_process(DT)
	var ficou := d.position.distance_to(onde) < 0.01
	j._pular_pra(Vector3(onde.x, Y, onde.z + 1.0))
	for i in 60:
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			d._physics_process(DT)
	var peguei := j.inventario.contar(&"flecha") == 1
	if not ficou or not peguei:
		print("ficou: ", ficou, ", peguei: ", peguei)
	_fechar()
	return ficou and peguei

func test_sem_o_bloco_ela_cai_no_chao() -> bool:
	await _abrir()
	_parede(124)
	_atirar()
	_voar()
	var d: Drop = _fincadas()[0]
	_parede(124, Mundo.Bloco.AR)
	for i in 120:
		d._physics_process(DT)
	var certo := not d.fincado and absf(d.position.y - Y) < 0.1
	if not certo:
		print("fincada: ", d.fincado, ", a ", d.position.y - Y, " m do chão")
	_fechar()
	return certo

# Alta demais pra mão, ela não some: depois de um tempo cai sozinha.
func test_a_que_ficou_no_alto_cai_sozinha() -> bool:
	await _abrir()
	_parede(124)
	_atirar(1.0, &"flecha", Vector3(0, 0.33, -1).normalized())
	_voar()
	var d: Drop = _fincadas()[0]
	var alta := d.position.y > Y + 3.0
	for i in int((Drop.SOLTA_S + 2.0) / DT):
		d._physics_process(DT)
	var certo := alta and not d.fincado and absf(d.position.y - Y) < 0.1
	if not certo:
		print("alta: ", alta, ", fincada: ", d.fincado, ", a ", d.position.y - Y)
	_fechar()
	return certo

func test_no_bicho_doi_vai_com_ele_e_cai_quando_ele_cai() -> bool:
	await _abrir()
	var a := _bicho("lobo", 10.0)
	var cheia := a.vida
	_atirar(1.0, &"flecha", Vector3.FORWARD, PE + Vector3.UP * 0.8)
	_voar()
	var certo := is_equal_approx(cheia - a.vida, 5.0) and _tirou == [5.0] and Jogo.drops.lista().is_empty()
	if not certo:
		print("tirou ", cheia - a.vida, ", na tela ", _tirou, ", no chão ", Jogo.drops.lista().size())
	a.apanhar(100.0, PE)
	var voltou := 0
	for d in Jogo.drops.lista():
		voltou += d.n if d.id == &"flecha" else 0
	if voltou != 1:
		print("voltaram ", voltou)
	_fechar()
	return certo and voltou == 1

# Bicho na frente da parede ganha dela, e parede na frente do bicho segura a flecha.
func test_para_na_primeira_coisa() -> bool:
	await _abrir()
	var a := _bicho("lobo", 14.0)
	_parede(124)
	_atirar(1.0, &"flecha", Vector3.FORWARD, PE + Vector3.UP * 0.8)
	_voar()
	var certo := is_equal_approx(a.vida, a.vida_cheia()) and _fincadas().size() == 1
	_fechar()
	return certo

func test_uma_quebra_e_no_mar_se_perde() -> bool:
	await _abrir()
	_parede(124)
	Jogo.flechas.quebra = 1.0
	_atirar()
	_voar()
	var quebrou := Jogo.drops.lista().is_empty()
	Jogo.flechas.quebra = 0.0
	for z in range(110, 130):
		for y in range(Y - 1, Y + 1):
			Jogo.mundo.definir_bloco(Vector3i(128, y, z), Mundo.Bloco.AGUA)
	_atirar(1.0, &"flecha", Vector3(0, -0.25, -1).normalized())
	_voar()
	var sumiu := Jogo.drops.lista().is_empty() and Jogo.flechas.voando().is_empty()
	if not quebrou or not sumiu:
		print("quebrou: ", quebrou, ", perdida na água: ", sumiu)
	_fechar()
	return quebrou and sumiu and Flechas.QUEBRA > 0.0 and Flechas.QUEBRA <= 0.15

# O celular fraco: a cena não enche de flecha, e nenhuma some.
func test_poucas_na_cena_e_nenhuma_some() -> bool:
	await _abrir()
	_parede(124)
	for i in 30:
		_atirar(1.0, &"flecha", Vector3(0.012 * (i % 10 - 5), 0.01 * (i / 10), -1).normalized())
		_voar()
	var nos := Jogo.drops.lista()
	var soma := 0
	for d in nos:
		soma += d.n
	var certo := nos.size() <= Flechas.FINCADAS + 2 and _fincadas().size() <= Flechas.FINCADAS and soma == 30
	if not certo:
		print(nos.size(), " nós, ", _fincadas().size(), " fincadas, ", soma, " flechas")
	_fechar()
	return certo

func test_no_save_e_um_item_no_chao() -> bool:
	await _abrir()
	_parede(124)
	_atirar(1.0, &"flecha_cobre")
	_voar()
	var salvo: Dictionary = Jogo.drops.salvar()
	Jogo.drops.carregar(salvo)
	await Engine.get_main_loop().process_frame
	var la := Jogo.drops.lista()
	var certo: bool = salvo["itens"].size() == 1 and la.size() == 1 and la[0].id == &"flecha_cobre" and not la[0].fincado
	_fechar()
	return certo
