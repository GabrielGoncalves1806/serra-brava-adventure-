extends RefCounted
# O golpe avisado (tarefa L9). Mundo plano, de noite; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0
const AVISO_MINIMO := 0.5  # s: menos que isto não dá tempo de ver e rolar no celular

var fauna: Fauna
var j: Jogador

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
	j.corpo.position = MEIO
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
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

func _inimigos() -> Array:
	return Animal.ESPECIES.keys().filter(func(e: String) -> bool: return Animal.ESPECIES[e].has("golpe"))

func _bravo(especie: String, onde: Vector3) -> Animal:
	var a := fauna.criar(especie, onde)
	a._brabo = 9999.0
	return a

func _passo() -> void:
	for a: Animal in fauna.bichos.duplicate():
		a._physics_process(DT)

# Anda até o bicho entrar nesse momento; false se demorou demais.
func _ate(a: Animal, fase: int, limite := 10.0) -> bool:
	for i in int(limite / DT):
		if a.ataque.fase == fase:
			return true
		_passo()
	return false

func _acaba_o_golpe(a: Animal) -> void:
	for i in 300:
		if not a.ataque.fase in [Ataque.Fase.AVISA, Ataque.Fase.BATE]:
			return
		_passo()

func test_so_tira_vida_depois_do_aviso_inteiro() -> bool:
	var certo := _inimigos().size() >= 2
	for especie: String in Animal.ESPECIES:
		if Animal.ESPECIES[especie].has("golpes"):  # tem vários: test_ogro.gd
			continue
		_montar()
		var golpe: Dictionary = Animal.ESPECIES[especie].get("golpe", {})
		var a := _bravo(especie, MEIO + Vector3(5, 0, 0))
		var avisou := 0.0
		var pancadas := 0
		var antes := 100.0
		for i in int(12.0 / DT):
			_passo()
			if a.ataque.fase == Ataque.Fase.AVISA:
				avisou += DT
			if j.status.vida < antes:
				pancadas += 1
				if avisou < golpe["avisa"] - 0.05 or golpe["avisa"] < AVISO_MINIMO or not is_equal_approx(antes - j.status.vida, golpe["dano"]):
					print(especie, " tirou ", antes - j.status.vida, " com ", avisou, " s de aviso")
					certo = false
				avisou = 0.0
				j.status.vida = 100.0
		if (pancadas >= 3) != (not golpe.is_empty()):
			print(especie, " acertou ", pancadas, " vezes quem ficou parado")
			certo = false
		_limpar()
	return certo

func test_sair_do_lugar_evita_o_golpe() -> bool:
	var certo := true
	for especie: String in _inimigos():
		for pra: Vector3 in [Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
			_montar()
			var a := _bravo(especie, MEIO + Vector3(5, 0, 0))
			certo = certo and _ate(a, Ataque.Fase.AVISA)
			for i in int((a.dados()["golpe"]["avisa"] - 0.08) / DT):
				_passo()
			var ainda := a.ataque.fase == Ataque.Fase.AVISA
			j.corpo.position += pra
			_acaba_o_golpe(a)
			if not ainda or j.status.vida < 100.0:
				print(especie, ": saiu pra ", pra, " e a vida foi pra ", j.status.vida, " (ainda avisando: ", ainda, ")")
				certo = false
			_limpar()
	return certo

# De verdade: aperta em vários pontos do aviso, pros lados e pra trás, e nenhum golpe pega.
func test_rolar_durante_o_aviso_escapa() -> bool:
	var certo := true
	for especie: String in _inimigos():
		for pra: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT]:
			for parte: float in [0.35, 0.6, 0.9]:
				_montar()
				var a := _bravo(especie, MEIO + Vector3(5, 0, 0))
				certo = certo and _ate(a, Ataque.Fase.AVISA)
				for i in int(a.dados()["golpe"]["avisa"] * parte / DT):
					_passo()
				j.rolamento._comecar(pra)
				for i in 60:
					if j.rolamento.ativo():
						j.corpo.mover(j.rolamento.passo(DT), DT)
					_passo()
					if a.ataque.fase == Ataque.Fase.DESCANSA:
						break
				if j.status.vida < 100.0:
					print(especie, ": rolou pra ", pra, " em ", parte, " do aviso e levou")
					certo = false
				_limpar()
	return certo

func test_pancada_forte_interrompe_o_lobo_e_nao_o_javali() -> bool:
	var certo := true
	for caso: Array in [["lobo", 1.0, true], ["lobo", Golpe.FORTE, false], ["javali", Golpe.FORTE, true]]:  # quem, força, o golpe continua
		_montar()
		var a := _bravo(caso[0], MEIO + Vector3(4, 0, 0))
		a.vida = 1000.0
		certo = certo and _ate(a, Ataque.Fase.AVISA)
		a.apanhar(1.0, MEIO, caso[1])
		var continua := a.ataque.fase == Ataque.Fase.AVISA
		if not continua:
			_acaba_o_golpe(a)
		if continua != caso[2] or j.status.vida < 100.0:
			print(caso, " continua: ", continua, ", vida ", j.status.vida)
			certo = false
		_limpar()
	return certo

func test_parede_no_meio_segura() -> bool:
	var certo := true
	for especie: String in _inimigos():
		_montar()
		var a := _bravo(especie, MEIO + Vector3(1.8, 0, 0))
		for z in range(58, 72):
			for y in 3:
				Jogo.mundo.definir_bloco(Vector3i(65, 34 + y, z), Mundo.Bloco.PEDRA)
		for i in 180:
			_passo()
		if j.status.vida < 100.0:
			print(especie, " bateu através da parede: ", j.status.vida)
			certo = false
		_limpar()
	return certo

func test_em_bando_bate_um_por_vez_e_todos_tem_a_sua() -> bool:
	var certo := true
	for caso: Array in [[3, 1], [6, 2]]:  # quantos, quantos batem juntos
		_montar()
		var bando: Array[Animal] = []
		for i in caso[0]:
			bando.append(_bravo("lobo", MEIO + Vector3(8, 0, i * 1.5 - 3)))
		var juntos := 0
		var bateram := {}
		for i in int(25.0 / DT):
			_passo()
			j.status.vida = 100.0
			var agora := bando.filter(func(a: Animal) -> bool: return a.ataque.fase in [Ataque.Fase.AVISA, Ataque.Fase.BATE])
			juntos = maxi(juntos, agora.size())
			for a: Animal in agora:
				bateram[a] = true
		if juntos != caso[1] or bateram.size() != caso[0]:
			print(caso[0], " lobos: ", juntos, " juntos, ", bateram.size(), " bateram")
			certo = false
		_limpar()
	return certo
