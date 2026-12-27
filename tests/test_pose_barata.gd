extends RefCounted
# A pose que custa menos (tarefa H4): o que chegou não custa e sabe voltar, e quem está em paz poupa quadro.

const DT := 1.0 / 60.0

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _corpo(especie: String, pai: Node3D) -> Quadrupede:
	var v := Animal._corpo_de(especie)
	v.montar(pai)
	v.sorte.seed = 3
	v.plantar(Transform3D(), _chao)
	return v

func _chao(_x: float, _z: float, _y: float) -> float:
	return 0.0

func _por(v: Quadrupede, jeito: String, s: float, vel := 0.0) -> void:
	for k in int(s / DT):
		v.posar(jeito, null, 0.5, DT)
		v.passar(DT, Transform3D(), Vector3(0, 0, vel), _chao)

# Fica numa pose até assentar de vez, e sai dela: todo canal volta pro de sempre, e a lista do que se mexe esvazia.
func test_quem_assentou_numa_pose_volta() -> bool:
	var certo := []
	var pai := Node3D.new()
	for caso: Array in [["lobo", "deita"], ["lobo", "ameaca"], ["javali", "alerta"], ["cervo", "pasta"], ["coelho", "pasta"]]:
		var v := _corpo(caso[0], pai)
		_por(v, caso[1], 8.0)
		var mexeu := 0
		for nome: String in v.c:
			mexeu += int(absf(v.c[nome] - Quadrupede.CALMO[nome]) > 0.01)
		_por(v, "", 6.0)
		var fora := []
		for nome: String in v.c:
			if not v.alvo.has(nome) and absf(v.c[nome] - Quadrupede.CALMO[nome]) > 0.001:
				fora.append(nome)
		certo.append_array([mexeu > 3, fora.is_empty(), v._cv.size() <= v.alvo.size()])
		if certo.has(false):
			print(caso, " mexeu ", mexeu, " não voltaram ", fora, " na lista ", v._cv.keys())
	pai.free()
	return _deu(certo)

# Em paz ele poupa; andando, encarando ou batendo, não.
func test_so_quem_esta_em_paz_poupa() -> bool:
	var pai := Node3D.new()
	var v := _corpo("lobo", pai)
	_por(v, "", 1.0)
	var certo := []
	var em_paz := 0
	for k in 120:
		_por(v, "", DT * 1.5)
		em_paz += int(v.quieto())
	certo.append(em_paz > 90)
	_por(v, "", 1.0, 1.6)
	certo.append(not v.quieto())
	var golpe := Ataque.new(null)
	golpe.golpe = Animal.ESPECIES["lobo"]["golpe"]
	golpe.fase = Ataque.Fase.AVISA
	_por(v, "", 2.0)
	v.posar("", golpe, 0.0, DT)
	certo.append(not v.quieto())
	var conta := func(longe: float, quieto: bool) -> int:
		return range(60).filter(func(k: int) -> bool: return Animal.hora_da_pose(longe, true, k, 0, quieto)).size()
	certo.append_array([conta.call(3.0, true) == 60, conta.call(10.0, true) == 30, conta.call(10.0, false) == 60, conta.call(40.0, true) == 20])
	pai.free()
	return _deu(certo, "%d de 120 em paz" % em_paz)

# Trocar de passo e voltar dá sempre no mesmo jeito de andar, sem sobra do outro.
func test_a_mistura_dos_passos_assenta() -> bool:
	var pai := Node3D.new()
	var certo := []
	for especie: String in Animal.VIVOS:
		var v := _corpo(especie, pai)
		for vel: float in [0.8, 6.5, 0.8, 2.4, 6.5]:
			_por(v, "", 1.5, vel * v._k)
			for o_que: String in v._m:
				certo.append(is_equal_approx(v._m[o_que], v.andar[v.qual][o_que]))
	pai.free()
	return _deu([not certo.has(false)])
