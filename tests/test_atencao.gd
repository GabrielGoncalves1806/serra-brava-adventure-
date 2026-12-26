extends RefCounted
# O bicho que te vê e fica bravo (tarefa L37). Mundo plano; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 30.0
const DIA := 60.0
const NOITE := 160.0
const ANDANDO := 4.2
const CORRENDO := 7.0
const ENCARA_MINIMO := 0.8  # s: menos que isto não dá tempo de ver e recuar

var fauna: Fauna
var j: Jogador

func _montar(tempo := DIA) -> void:
	var m := Mundo.new()
	m.biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	m.biomas.fill(Terreno.Bioma.MATA)
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = tempo
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
	fauna._matilha_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)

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

func _casos() -> Array:
	return [["lobo", DIA], ["lobo", NOITE], ["javali", DIA]]

# Parado, olhando pra pessoa ou de costas pra ela.
func _bicho(especie: String, onde: Vector3, de_frente := true) -> Animal:
	var a := fauna.criar(especie, onde)
	var pra := (MEIO - onde) * (1.0 if de_frente else -1.0)
	a._modelo.rotation.y = atan2(pra.x, pra.z)
	a._pensa_em = 99999.0
	return a

func _longe(a: Animal) -> float:
	return Fauna._distancia(a.corpo.position, j.corpo.position)

# Anda o tempo. `faz` recebe o passo e devolve a velocidade da pessoa; para quando `ate` disser. Devolve quantos segundos foram.
func _passar(segundos: float, faz := Callable(), ate := Callable()) -> float:
	for i in int(segundos / DT):
		if faz.is_valid():
			j.corpo.mover(faz.call(), DT)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(DT)
		if ate.is_valid() and ate.call():
			return (i + 1) * DT
	return segundos

func _pra(a: Animal, velocidade: float) -> Callable:
	return func() -> Vector3:
		var falta := a.corpo.position - j.corpo.position
		return Vector3(falta.x, 0, falta.z).normalized() * velocidade

func _na_fase(a: Animal, fase: int) -> Callable:
	return func() -> bool: return a.atencao.fase == fase

func test_longe_ou_sem_ver_ninguem_ataca() -> bool:
	var certo := true
	for caso: Array in _casos():
		var ve: float = Animal.ESPECIES[caso[0]]["olho"]["ve"]
		for jeito: String in ["longe", "costas", "parede"]:
			_montar(caso[1])
			var a := _bicho(caso[0], MEIO + Vector3(ve + 6.0 if jeito == "longe" else ve * 0.7, 0, 0), jeito != "costas")
			if jeito == "parede":
				for z in range(44, 86):
					for y in 3:
						Jogo.mundo.definir_bloco(Vector3i(67, 34 + y, z), Mundo.Bloco.PEDRA)
			var pior := [0]
			_passar(25.0, Callable(), func() -> bool:
				pior[0] = maxi(pior[0], a.atencao.fase)
				return false)
			if pior[0] >= Atencao.Fase.ENCARA or j.status.vida < 100.0:
				print(caso, " ", jeito, ": chegou na fase ", pior[0], ", vida ", j.status.vida)
				certo = false
			_limpar()
	return certo

func test_perto_encara_antes_de_atacar() -> bool:
	var certo := true
	for caso: Array in _casos():
		for de: float in [14.0, 3.0]:  # veio andando de longe, ou topou com ele na esquina
			_montar(caso[1])
			var a := _bicho(caso[0], MEIO + Vector3(de, 0, 0))
			var encarou := [0.0]
			_passar(20.0, _pra(a, ANDANDO if de > 5 else 0.5), func() -> bool:
				encarou[0] += DT if a.atencao.fase == Atencao.Fase.ENCARA else 0.0
				return a.atencao.fase == Atencao.Fase.BRAVO)
			var bravo := a.atencao.fase == Atencao.Fase.BRAVO
			var inteiro := j.status.vida == 100.0
			_passar(8.0)
			if not bravo or encarou[0] < ENCARA_MINIMO or not inteiro or j.status.vida == 100.0:
				print(caso, " de ", de, " m: bravo ", bravo, " depois de encarar ", encarou[0], " s; inteiro até ali ", inteiro, "; depois ", j.status.vida)
				certo = false
			_limpar()
	return certo

func test_recuar_a_tempo_evita_a_briga() -> bool:
	var certo := true
	for caso: Array in _casos():
		_montar(caso[1])
		var a := _bicho(caso[0], MEIO + Vector3(14, 0, 0))
		_passar(20.0, _pra(a, ANDANDO), _na_fase(a, Atencao.Fase.ENCARA))
		var encarou := a.atencao.fase == Atencao.Fase.ENCARA
		_passar(0.5)  # o susto, antes de reagir
		var brigou := [false]
		_passar(12.0, func() -> Vector3: return Vector3(-ANDANDO, 0, 0) if _longe(a) < 22.0 else Vector3.ZERO, func() -> bool:
			brigou[0] = brigou[0] or a.atencao.fase == Atencao.Fase.BRAVO
			return false)
		if not encarou or brigou[0] or a.atencao.fase != Atencao.Fase.CALMO or j.status.vida < 100.0:
			print(caso, ": encarou ", encarou, ", brigou ", brigou[0], ", acabou em ", a.atencao.fase, ", vida ", j.status.vida)
			certo = false
		_limpar()
	return certo

# De dia, quem para e fica quieto não apanha. De noite o lobo tem menos paciência.
func test_parado_longe_do_limite_de_dia_ele_se_cansa_de_encarar() -> bool:
	var certo := true
	for caso: Array in _casos():
		_montar(caso[1])
		var a := _bicho(caso[0], MEIO + Vector3(14, 0, 0))
		var limite: float = a.dados()["olho"]["tolera"] + 1.5
		_passar(20.0, _pra(a, 1.5), func() -> bool: return _longe(a) < limite and a.atencao.fase == Atencao.Fase.ENCARA)
		var brigou := [false]
		_passar(25.0, Callable(), func() -> bool:
			brigou[0] = brigou[0] or a.atencao.fase == Atencao.Fase.BRAVO
			return false)
		if brigou[0] != (caso[1] == NOITE):
			print(caso, ": brigou com quem parou: ", brigou[0])
			certo = false
		_limpar()
	return certo

func test_correr_dali_ou_bater_provoca() -> bool:
	var certo := true
	for caso: Array in _casos():
		_montar(caso[1])
		var a := _bicho(caso[0], MEIO + Vector3(14, 0, 0))
		_passar(20.0, _pra(a, ANDANDO), _na_fase(a, Atencao.Fase.ENCARA))
		var correu := _passar(3.0, _pra(a, -CORRENDO), _na_fase(a, Atencao.Fase.BRAVO)) < 3.0
		_limpar()
		_montar(caso[1])
		a = _bicho(caso[0], MEIO + Vector3(2.5, 0, 0), false)
		var amigo := _bicho(caso[0], MEIO + Vector3(7, 0, 3), false)
		a.bando = 4
		amigo.bando = 4
		a.apanhar(1.0, MEIO)
		_passar(1.0)
		var bateu: bool = a.estado == Animal.Estado.ATACA and amigo.atencao.fase == Atencao.Fase.BRAVO
		# o javali só quer distância: quem corre dali, ele deixa ir
		if correu != (caso[0] == "lobo") or not bateu:
			print(caso, ": correr provoca ", correu, "; bater provoca os dois ", bateu)
			certo = false
		_limpar()
	return certo

# Sumiu atrás da parede: ele vai aonde viu por último, procura, e volta pra vida dele. Não vai atrás de onde a pessoa está.
func test_perder_de_vista_faz_desistir() -> bool:
	var certo := true
	for caso: Array in _casos():
		_montar(caso[1])
		for z in range(40, 90):
			for y in 3:
				Jogo.mundo.definir_bloco(Vector3i(50, 34 + y, z), Mundo.Bloco.PEDRA)
		var a := _bicho(caso[0], MEIO + Vector3(6, 0, 0))
		a.atencao.enfurecer()
		_passar(0.5)
		var antes := a.atencao.fase
		j.corpo.position = Vector3(47.5, 34, 64.5)
		var levou := _passar(30.0, Callable(), _na_fase(a, Atencao.Fase.CALMO))
		var perto := _longe(a)
		if antes != Atencao.Fase.BRAVO or levou >= 25.0 or levou < 1.0 and caso[0] == "lobo" or perto < 8.0 or j.status.vida < 100.0:
			print(caso, ": começou em ", antes, ", desistiu em ", levou, " s, a ", perto, " m, vida ", j.status.vida)
			certo = false
		_limpar()
	return certo

func test_ouve_quem_corre_pelas_costas_e_nao_quem_anda_longe() -> bool:
	var certo := true
	for caso: Array in _casos():
		var ouve: float = Animal.ESPECIES[caso[0]]["olho"]["ouve"]
		for corre: bool in [true, false]:
			_montar(caso[1])
			var a := _bicho(caso[0], MEIO + Vector3(ouve * 1.6, 0, 0), false)
			j.corpo.position.z -= 5.0
			var notou := _passar(1.4, func() -> Vector3: return Vector3(0, 0, CORRENDO if corre else ANDANDO),
				func() -> bool: return a.atencao.fase != Atencao.Fase.CALMO) < 1.4
			if notou != corre:
				print(caso, " correndo ", corre, ": notou ", notou)
				certo = false
			_limpar()
	return certo

# Lugar em que ninguém alcança ninguém: ele cansa, em vez de ficar a noite inteira embaixo.
func test_sem_conseguir_bater_cansa() -> bool:
	var certo := true
	for caso: Array in _casos():
		_montar(caso[1])
		for y in 3:
			Jogo.mundo.definir_bloco(Vector3i(64, 34 + y, 64), Mundo.Bloco.PEDRA)
		j.corpo.position = MEIO + Vector3(0, 3, 0)
		var a := _bicho(caso[0], MEIO + Vector3(5, 0, 0))
		a.atencao.enfurecer()
		var levou := _passar(90.0, Callable(), _na_fase(a, Atencao.Fase.CALMO))
		if levou < 5.0 or levou > 60.0:
			print(caso, ": cansou em ", levou, " s")
			certo = false
		_limpar()
	return certo

# De dia o lobo não sai da mata: chega na beira, desiste e volta.
func test_lobo_de_dia_para_na_beira_da_mata() -> bool:
	_montar(DIA)
	for x in 56:
		for z in 128:
			Jogo.mundo.biomas[x + z * Mundo.TAM.x] = Terreno.Bioma.CAMPO
	var a := _bicho("lobo", MEIO + Vector3(6, 0, 0))
	a.atencao.enfurecer()
	var fora := [0]
	_passar(12.0, func() -> Vector3: return Vector3(-CORRENDO, 0, 0) if j.corpo.position.x > 46 else Vector3.ZERO, func() -> bool:
		fora[0] += 1 if a.corpo.position.x < 54.0 else 0
		return false)
	var certo: bool = fora[0] == 0 and a.atencao.fase == Atencao.Fase.CALMO
	if not certo:
		print("passos fora da mata: ", fora[0], ", fase ", a.atencao.fase)
	_limpar()
	return certo

# Foi ele que veio passear perto de quem está parado: encara e sai, sem briga. De noite o lobo não perdoa.
func test_quem_esta_parado_nao_provoca() -> bool:
	var certo := true
	for caso: Array in _casos():
		_montar(caso[1])
		var a := _bicho(caso[0], MEIO + Vector3(3, 0, 0))
		var brigou := [false]
		_passar(12.0, Callable(), func() -> bool:
			brigou[0] = brigou[0] or a.atencao.fase == Atencao.Fase.BRAVO
			return false)
		if brigou[0] != (caso[1] == NOITE) or not brigou[0] and _longe(a) < 4.0:
			print(caso, ": brigou com quem estava parado: ", brigou[0], ", e ficou a ", _longe(a), " m")
			certo = false
		_limpar()
	return certo
