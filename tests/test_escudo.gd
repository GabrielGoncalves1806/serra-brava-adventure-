extends RefCounted
# A regra do escudo (tarefa L47): o que segura, o que passa, o aparo e o fôlego. Mundo plano; os passos da física são contados na mão.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0
const S := Inventario.SEGUNDA
const CHEIO := 14.0

var fauna: Fauna
var j: Jogador

func _montar(escudo: StringName = &"escudo_madeira") -> void:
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
	j.camera_rig.modo = CameraRig.Modo.TERCEIRA
	j.corpo.position = MEIO
	j.inventario.slots[0] = {"id": &"espada_cobre", "n": 1}
	if escudo != &"":
		j.inventario.slots[S] = {"id": escudo, "n": 1}
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
	Jogo.fauna = fauna
	j.corpo.mover(Vector3.ZERO, DT)

func _limpar() -> void:
	Input.action_release("defender")
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _passo(n := 1) -> void:
	for i in n:
		j.escudo.ouvir(DT)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(DT)

# De que lado o bicho está de quem defende: 0 = na cara, 90 = do lado, 180 = nas costas. Ele fica sempre em +X.
func _virar(graus: float) -> void:
	j.camera_rig._yaw = -PI / 2.0 + deg_to_rad(graus)

func _erguer(sim := true) -> void:
	if sim:
		Input.action_press("defender")
	else:
		Input.action_release("defender")

func _bicho(especie: String, longe := 2.0) -> Animal:
	var a := fauna.criar(especie, MEIO + Vector3(longe, 0, 0))
	a._brabo = 9999.0
	a.atencao.ultimo = j.corpo.position
	a.atencao.enfurecer()
	return a

func _golpe(especie: String, qual := "") -> Dictionary:
	var d: Dictionary = Animal.ESPECIES[especie]
	return d["golpe"] if qual == "" else d["golpes"][qual]

# Um golpe inteiro, com o escudo subindo faltando `antes` segundos pra ele bater (INF = já erguido, 0 = nem sobe).
func _leva(a: Animal, golpe: Dictionary, antes: float) -> void:
	if antes == INF:
		_erguer()
		_passo(40)
	a.corpo.position = MEIO + Vector3(golpe.get("longe", 1.9), 0, 0)
	if a is Ogro:
		(a as Ogro)._bater(Animal.ESPECIES["ogro"]["golpes"].find_key(golpe))
	else:
		a.ataque.comecar(golpe)
	while a.ataque.fase == Ataque.Fase.AVISA:
		if antes > 0 and (1.0 - a.ataque.p) * golpe["avisa"] <= antes:
			_erguer()
		_passo()
	for i in 120:
		if a.ataque.fase != Ataque.Fase.BATE:
			break
		_passo()

const COMUNS := [["lobo", ""], ["javali", ""], ["goblin", "faca"], ["goblin", "porrete"], ["ogro", "varrida"], ["ogro", "investida"]]

func test_de_frente_quase_nada_passa_e_de_lado_e_de_costas_passa_tudo() -> bool:
	var certo := true
	for escudo: StringName in [&"escudo_madeira", &"escudo_ferro"]:
		for quem: Array in COMUNS:
			for graus: float in [0.0, 45.0, -45.0, 95.0, -95.0, 180.0]:
				_montar(escudo)
				_virar(graus)
				var a := _bicho(quem[0])
				var golpe := _golpe(quem[0], quem[1])
				_leva(a, golpe, INF)
				var levou := 100.0 - j.status.vida
				var frente := absf(graus) < 60.0
				var bom: bool = levou <= golpe["dano"] * 0.25 if frente else is_equal_approx(levou, golpe["dano"])
				var gastou := CHEIO - j.estamina
				if not bom or (gastou > 0.5) != frente:
					print(escudo, " ", quem, " a ", graus, " graus: levou ", levou, " de ", golpe["dano"], ", fôlego ", gastou)
					certo = false
				_limpar()
	return certo

func test_sem_escudo_ou_com_ele_abaixado_nada_muda() -> bool:
	_montar(&"")
	_virar(0.0)
	_leva(_bicho("lobo"), _golpe("lobo"), INF)
	var sem := j.status.vida
	_limpar()
	_montar(&"tocha")
	_virar(0.0)
	_leva(_bicho("lobo"), _golpe("lobo"), INF)
	var tocha := j.status.vida
	_limpar()
	_montar()
	_virar(0.0)
	_leva(_bicho("lobo"), _golpe("lobo"), 0.0)
	var abaixado := j.status.vida
	_limpar()
	return _certo([is_equal_approx(sem, 91.0), is_equal_approx(tocha, 91.0), is_equal_approx(abaixado, 91.0)])

func test_o_de_ferro_segura_mais_e_cansa_menos() -> bool:
	var passou := []
	var cansou := []
	for escudo: StringName in [&"escudo_madeira", &"escudo_ferro"]:
		_montar(escudo)
		_virar(0.0)
		_leva(_bicho("lobo"), _golpe("lobo"), INF)
		passou.append(100.0 - j.status.vida)
		cansou.append(CHEIO - j.estamina)
		_limpar()
	return _certo([passou[1] < passou[0], cansou[1] < cansou[0] * 0.8, passou[0] > 0.0])

# Levantar no fim do aviso: não dói, não cansa, e quem bateu fica tonto.
func test_aparar_na_hora_nao_doi_nao_cansa_e_desequilibra() -> bool:
	var certo := true
	for quem: Array in COMUNS:
		for antes: float in [0.03, 0.1]:
			_montar()
			_virar(0.0)
			var a := _bicho(quem[0])
			var golpe := _golpe(quem[0], quem[1])
			_leva(a, golpe, antes)
			var tonto := 0.0
			while a.ataque.fase == Ataque.Fase.DESCANSA and tonto < 8.0:
				_passo()
				tonto += DT
			if j.status.vida < 100.0 or j.estamina < CHEIO or tonto < golpe["descansa"] + 0.7:
				print(quem, " aparado ", antes, " s antes: vida ", j.status.vida, ", fôlego ", j.estamina, ", tonto ", tonto)
				certo = false
			_limpar()
	return certo

func test_aparar_so_vale_num_aperto_novo_e_de_frente() -> bool:
	_montar()
	_virar(0.0)
	_leva(_bicho("lobo"), _golpe("lobo"), 0.5)  # cedo: segura, mas não apara
	var cedo := [j.status.vida < 100.0, j.estamina < CHEIO]
	_limpar()
	_montar()
	_virar(180.0)
	_leva(_bicho("lobo"), _golpe("lobo"), 0.05)
	var costas := is_equal_approx(j.status.vida, 91.0)
	_limpar()
	# ficar apertando sem parar não apara: tem que ter descansado o braço
	_montar()
	_virar(0.0)
	var a := _bicho("lobo")
	a.corpo.position = MEIO + Vector3(1.9, 0, 0)
	a.ataque.comecar(_golpe("lobo"))
	for i in 200:
		if not a.ataque.armado():
			break
		_erguer(i % 6 < 4)
		_passo()
	var martelando := j.estamina < CHEIO or j.status.vida < 100.0
	_limpar()
	return _certo(cedo + [costas, martelando])

# A de cima do ogro atravessa: nem segurando, nem na hora certa, com nenhum dos dois.
func test_a_porretada_nao_se_segura() -> bool:
	var certo := true
	for escudo: StringName in [&"escudo_madeira", &"escudo_ferro"]:
		for antes: float in [INF, 0.05]:
			_montar(escudo)
			_virar(0.0)
			var a := _bicho("ogro")
			var golpe := _golpe("ogro", "porretada")
			_leva(a, golpe, antes)
			if not is_equal_approx(100.0 - j.status.vida, golpe["dano"]) or j.escudo.erguido:
				print(escudo, " ", antes, ": levou ", 100.0 - j.status.vida, ", ainda erguido: ", j.escudo.erguido)
				certo = false
			_limpar()
	return certo

# Só se defender não dá: o fôlego não volta de guarda erguida, e quando acaba ela abre, passa dano, e só sobe de novo depois.
func test_sem_folego_a_guarda_abre_por_um_instante() -> bool:
	_montar()
	_virar(0.0)
	var a := _bicho("lobo")
	var golpe := _golpe("lobo")
	var seguras := 0
	var antes := 100.0
	for i in 10:
		_leva(a, golpe, INF)
		a.ataque.largar()
		if antes - j.status.vida > golpe["dano"] * 0.25:
			break
		antes = j.status.vida
		seguras += 1
	var doeu := antes - j.status.vida
	var abriu := not j.escudo.erguido
	var fora := 0.0
	while not j.escudo.erguido and fora < 5.0:  # continua segurando o botão
		_passo()
		fora += DT
	_limpar()
	return _certo([seguras >= 2, seguras <= 5, doeu < golpe["dano"], abriu, fora > 0.5, fora < 1.6])

func test_rolando_o_escudo_nao_conta_e_rolar_continua_escapando() -> bool:
	_montar()
	_virar(0.0)
	_erguer()
	_passo(5)
	var antes := j.escudo.erguido
	j.rolamento._comecar(Vector3.BACK)
	_passo()
	var rolando := j.escudo.erguido
	var ileso := j.intocavel()
	_limpar()
	return _certo([antes, not rolando, ileso])

func test_a_tocha_sai_da_mao_pro_escudo_entrar() -> bool:
	var inv := Inventario.do_jogador()
	inv.slots[S] = {"id": &"tocha", "n": 6}
	inv.preso = {"id": &"escudo_madeira", "n": 1}
	inv.clicar(S)
	var certo := [inv.no(S) == &"escudo_madeira", inv.preso == {"id": &"tocha", "n": 6}]
	inv.preso = null
	inv.slots[3] = {"id": &"tocha", "n": 6}
	inv.mover(S, 3)  # e o contrário: arrastar um em cima do outro
	certo.append_array([inv.no(S) == &"tocha", inv.no(3) == &"escudo_madeira"])
	inv.slots[S] = null
	inv.trocar_de_fileira(3)  # Shift: vai direto pro braço
	certo.append_array([inv.no(S) == &"escudo_madeira", inv.slots[3] == null])
	# na mão com a tocha não há escudo, e com o escudo não há luz
	_montar(&"tocha")
	certo.append(not j.escudo.tem())
	j.inventario.slots[S] = {"id": &"escudo_ferro", "n": 1}
	certo.append_array([j.escudo.tem(), not Dados.item(j.segunda()).has("light"), Inventario.pilha(&"escudo_ferro") == 1])
	_limpar()
	return _certo(certo)

func test_a_receita_de_madeira_e_do_comeco_e_some_com_o_de_ferro() -> bool:
	var receitas := {}
	for r: Dictionary in Dados.receitas():
		receitas[r["id"]] = r
	var madeira: Dictionary = receitas["escudo_madeira"]
	var ferro: Dictionary = receitas["escudo_ferro"]
	var inv := Inventario.do_jogador()
	inv.slots[S] = {"id": &"escudo_madeira", "n": 1}
	var certo := [madeira["requer_objetivo"] == "", madeira["estacao"] == "", not Craft.superada(ferro, inv), Craft.superada(madeira, inv), ferro["custo"].has("pele"), ferro["exige"] == null]
	inv.slots[S] = {"id": &"escudo_ferro", "n": 1}
	return _certo(certo + [Craft.superada(madeira, inv)])
