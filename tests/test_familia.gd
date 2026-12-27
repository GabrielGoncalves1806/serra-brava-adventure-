extends RefCounted
# O que é de cada um da família (tarefa H3): quem pasta, quem pula, quem avisa e como.

const DT := 1.0 / 60.0
const PE := 34

var fauna: Fauna
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 160.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = Vector3(40.5, PE, 43.0)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
	Jogo.fauna = fauna

func _limpar() -> void:
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _bicho(especie: String) -> Animal:
	var a := fauna.criar(especie, Vector3(40.5, PE, 40.5))
	a._modelo.rotation.y = 0.0
	return a

func _alto(a: Animal, junta: String) -> float:
	return a._vivo.corpo.agora(junta).origin.y

# Pastando, a cabeça desce até perto do chão e volta a subir; o coelho senta. Assim que anda, está de pé de novo.
func test_quem_pasta_abaixa_e_ergue_a_cabeca() -> bool:
	_montar()
	var certo := []
	for especie: String in ["javali", "cervo", "coelho"]:
		var a := _bicho(especie)
		var em_pe: float = a._vivo.corpo.casa("cabeca").y
		a.estado = Animal.Estado.PASTA
		var alturas: Array[float] = []
		for k in 60 * 14:
			a._animar_vivo(DT)
			alturas.append(_alto(a, "cabeca"))
		certo.append_array([alturas.min() < em_pe * 0.8, alturas.max() > em_pe * 0.93])
		if especie == "coelho":
			certo.append(alturas.max() > em_pe * 1.25)
		a.estado = Animal.Estado.ANDA
		for k in 90:
			a._animar_vivo(DT)
		certo.append(absf(_alto(a, "cabeca") - em_pe) < em_pe * 0.2)
		if certo.has(false):
			print(especie, " de pé ", em_pe, " desceu a ", alturas.min(), " subiu a ", alturas.max(), " depois ", _alto(a, "cabeca"))
		fauna.sumir(a)
	_limpar()
	return _deu(certo)

# Correndo, coelho e cervo saem do chão com as quatro; andando, o cervo nunca, e o coelho pula sempre.
func test_quem_pula_sai_do_chao() -> bool:
	_montar()
	var certo := []
	for caso: Array in [["cervo", 1.45, false], ["cervo", 5.3, true], ["coelho", 1.45, true], ["coelho", 4.2, true], ["javali", 1.15, false]]:
		var a := _bicho(caso[0])
		a.estado = Animal.Estado.ANDA
		var voou := 0
		var alturas: Array[float] = []
		for k in 240:
			a.corpo.mover(Vector3(0, 0, caso[1]), DT)
			a.position = a.corpo.position
			a._animar_vivo(DT)
			if k > 90:
				voou += int(a._vivo.pernas.all(func(q: Quadrupede.Perna) -> bool: return not q.no_chao()))
				alturas.append(_alto(a, "lombo"))
		certo.append(voou > 10 if caso[2] else voou == 0)
		certo.append(alturas.max() - alturas.min() < a._vivo.corpo.casa("lombo").y * 0.65)
		if certo.has(false):
			print(caso, " voou ", voou, " balança ", alturas.max() - alturas.min())
		fauna.sumir(a)
	_limpar()
	return _deu(certo)

# O javali ameaça de cabeça erguida e avisa de focinho no chão: de longe, um é o contrário do outro. E o tempo é o do Ataque.
func test_a_chifrada_se_ve_de_longe() -> bool:
	_montar()
	var certo := []
	var a := _bicho("javali")
	a.atencao.fase = Atencao.Fase.ENCARA
	var erguida := INF
	for raiva: float in [0.0, 1.0]:
		a.atencao.raiva = raiva
		for k in 90:
			a._animar_vivo(DT)
		erguida = minf(erguida, (a._vivo.corpo.agora("mandibula") * Vector3(0, 0, 0.25)).y)
	a.ataque.comecar(a.dados()["golpe"])
	var quadros := 0
	var focinho := 0.0
	while a.ataque.fase == Ataque.Fase.AVISA:
		a.ataque.passo(DT)
		quadros += 1
		if a.ataque.fase == Ataque.Fase.AVISA:
			a._animar_vivo(DT)
			if quadros >= 16:
				focinho = maxf(focinho, (a._vivo.corpo.agora("mandibula") * Vector3(0, 0, 0.25)).y)
	certo.append_array([absi(quadros - 48) <= 1, focinho < erguida * 0.5])
	_limpar()
	return _deu(certo, "%d quadros, focinho a %.2f na ameaça e %.2f no aviso" % [quadros, erguida, focinho])
