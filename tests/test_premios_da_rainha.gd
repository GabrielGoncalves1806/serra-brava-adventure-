extends "res://tests/dungeon_de_teste.gd"
# O que a Aranha-rainha deixa (tarefa W38): o arco que enrola o bicho em teia, e o fio que puxa a pessoa sem furar parede, porta nem selo.

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _campo(na_mao: StringName) -> void:
	montar(3)
	Jogo.flechas = Flechas.new()
	Jogo.flechas.montar(mundo)
	Jogo.flechas.quebra = 0.0
	j.selecionado = 0
	j.inventario.slots[0] = {"id": na_mao, "n": 1}
	j._pular_pra(Vector3(60.5, CHAO, 60.5))

func _fora() -> void:
	for a: String in ["quebrar", "pular"]:
		Input.action_release(a)
	Jogo.flechas.free()
	Jogo.flechas = null
	limpar()

func _flechar(a: Animal) -> void:
	var olho := j.corpo.position + Jogador.OLHOS
	Jogo.flechas.atirar(j, &"flecha", olho, Flechas.mirar(olho, a.caixa().get_center(), 1.0), 1.0)
	for k in 40:
		Jogo.flechas.passo(DT)

# ---------- o arco

func test_a_flecha_do_arco_dela_enrola() -> bool:
	var certo := []
	for caso: Array in [["lobo", &"arco_da_rainha", true], ["lobo", &"arco", false], ["ogro", &"arco_da_rainha", false], ["cervo", &"arco_da_rainha", true]]:
		_campo(caso[1])
		var a := Jogo.fauna.criar(caso[0], Vector3(60.5, CHAO, 68.5))
		a.vida = 200.0
		_flechar(a)
		certo.append(a.enrolado > 0 == caso[2])
		if caso[2]:
			var era := a.corpo.position
			var s := 0.0
			while a.enrolado > 0 and s < 9.0:
				a._physics_process(DT)
				s += DT
			certo.append_array([s > 2.2 and s < 2.9, a.corpo.position.distance_to(era) < 0.05])
			certo.append(not a.enrolar(2.0))   # saiu agora: não emenda uma na outra
			for k in 60 * 5:
				a._physics_process(DT)
			certo.append(a.enrolar(2.0))
		_fora()
	return _deu(certo)

func test_enrolado_larga_o_golpe_e_quem_voa_cai() -> bool:
	_campo(&"arco_da_rainha")
	var l := Jogo.fauna.criar("lobo", Vector3(60.5, CHAO, 63.0))
	l.vida = 200.0
	l.ataque.comecar(l.dados()["golpe"])
	l.enrolar(2.0)
	var certo := [not l.ataque.ativo()]
	var m := Jogo.fauna.criar("morcego", Vector3(64.5, CHAO + 4.0, 60.5))
	m.vida = 200.0
	m.enrolar(2.0)
	for k in 60:
		m._physics_process(DT)
	certo.append(m.corpo.position.y < CHAO + 0.1)
	_fora()
	return _deu(certo)

# ---------- o fio

# Atira pra lá e segura (ou não) o botão até ele parar; devolve em quantos s.
func _lancar(pra: Vector3, segura := false) -> float:
	var olho := j.corpo.position + Jogador.OLHOS
	j.raio = {"origem": olho, "dir": (pra - olho).normalized()}
	j.estamina = 14.0
	for k in 30:   # descansa do outro
		j.puxao.passo(DT)
	Input.action_press("quebrar")
	var s := 0.0
	while s < 6.0:
		if not j.puxao.passo(DT):
			j.corpo.mover(Vector3.ZERO, DT)
		s += DT
		if s > 0.1 and not segura:
			Input.action_release("quebrar")
		if not j.puxao.ativo() or j.puxao.fase == Puxao.Fase.PENDURADO:
			break
	if not segura:
		Input.action_release("quebrar")
	return s

func test_sobe_numa_beira_e_fica_pendurado() -> bool:
	_campo(&"fio_da_rainha")
	for x in range(57, 65):
		for y in range(CHAO, CHAO + 9):
			mundo.definir_bloco(Vector3i(x, y, 66), Mundo.Bloco.PEDRA)
	# na beira de cima: acaba em pé no alto
	var levou := _lancar(Vector3(60.5, CHAO + 8.6, 66.0))
	for k in 60:
		j.corpo.mover(Vector3.ZERO, DT)
	var certo := [levou < 1.6, absf(j.corpo.position.y - (CHAO + 9)) < 0.1, j.corpo.no_chao]
	# no meio da parede, segurando: fica; soltou, cai
	j._pular_pra(Vector3(60.5, CHAO, 60.5))
	_lancar(Vector3(60.5, CHAO + 5.0, 66.0), true)
	certo.append(j.puxao.fase == Puxao.Fase.PENDURADO)
	var alto := j.corpo.position.y
	for k in 60:
		j.puxao.passo(DT)
	certo.append(alto > CHAO + 2.5 and absf(j.corpo.position.y - alto) < 0.01)
	Input.action_release("quebrar")
	j.puxao.passo(DT)
	certo.append(not j.puxao.ativo())
	# longe demais, ou no céu: não vai a lugar nenhum
	j._pular_pra(Vector3(60.5, CHAO, 40.5))
	for pra: Vector3 in [Vector3(60.5, CHAO + 2.0, 66.0), Vector3(60.5, CHAO + 30.0, 41.0)]:
		_lancar(pra)
		certo.append(j.corpo.position.distance_to(Vector3(60.5, CHAO, 40.5)) < 0.05)
	_fora()
	return _deu(certo, "subiu em %.2f s" % levou)

# Dentro da dungeon fechada, atirando pra todo lado centenas de vezes: nunca entra em pedra, nunca passa por porta fechada, nunca sai da casca, e de onde parou sempre consegue sair.
func test_nao_fura_nada_na_dungeon() -> bool:
	_campo(&"fio_da_rainha")
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 9
	var dentro_de := {}
	var ruim := []
	var foi := 0
	for sala in d.planta.salas.size():
		var inicio := d.meio_da_sala(sala)
		j._pular_pra(inicio)
		j.corpo._desprender()
		var pode := _sem_abrir(sala)
		for k in 40:
			var olho := j.corpo.position + Jogador.OLHOS
			var antes := j.corpo.position
			_lancar(olho + Vector3(sorte.randf_range(-1, 1), sorte.randf_range(-0.6, 1), sorte.randf_range(-1, 1)).normalized() * 10.0)
			foi += 1 if j.corpo.position.distance_to(antes) > 1.0 else 0
			for q in 40:
				j.corpo.mover(Vector3.ZERO, DT)
			var onde := d.sala_em(j.corpo.position + Vector3.UP * 0.5)
			if j.corpo._colide_em(j.corpo.position + Vector3.UP * 0.02):
				ruim.append("sala %d: ficou dentro de alguma coisa" % sala)
			if onde >= 0 and not pode.has(onde):
				ruim.append("sala %d: foi parar na %d" % [sala, onde])
			if not d.dela(Vector3i((j.corpo.position + Vector3.UP * 0.5).floor())):
				ruim.append("sala %d: saiu da casca" % sala)
			if ruim.size() > 3:
				break
	_fora()
	return _deu([ruim.is_empty(), foi > 100], "%s, andou %d vezes" % [ruim, foi])

# As salas em que se chega desta sem abrir porta nenhuma.
func _sem_abrir(de: int) -> Array:
	var tem := [de]
	var fila := [de]
	while not fila.is_empty():
		var k: int = fila.pop_back()
		for n: int in d.planta.portas_de(k):
			var v := d.planta.portas[n]
			var outra := v.ate if v.de == k else v.de
			if d.estado.aberta(n) and not tem.has(outra):
				tem.append(outra)
				fila.append(outra)
	return tem
