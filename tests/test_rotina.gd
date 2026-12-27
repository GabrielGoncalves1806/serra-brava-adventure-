extends RefCounted
# A vida do lobo quando ninguém incomoda (tarefa L38), e a dica de quem é encarado.

const DT := 0.05
const DIA := 60.0
const NOITE := 160.0
const CASA := Vector3(96.5, 34, 64.5)

var fauna: Fauna
var j: Jogador
var bando: Array[Lobo] = []

func _montar(tempo: float, quantos := 3) -> void:
	var m := Mundo.new()
	m.biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	m.biomas.fill(Terreno.Bioma.MATA)
	for x in 160:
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
	j.corpo.position = Vector3(52.5, 34, 64.5)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	Jogo.fauna = fauna
	bando.clear()
	for i in quantos:
		var l: Lobo = fauna.criar("lobo", CASA + Vector3(0, 0, i * 2.0))
		l.bando = 3
		l.lider = i == 0
		l.casa = CASA
		bando.append(l)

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

func _passar(segundos: float, a_cada := Callable()) -> void:
	for i in int(segundos / DT):
		for l in bando:
			l._physics_process(DT)
		if a_cada.is_valid():
			a_cada.call()

func test_faz_de_tudo_um_pouco_e_o_bando_fica_junto() -> bool:
	_montar(DIA)
	var fez := {}
	var longe := [0.0]
	var solto := [0.0]
	_passar(240.0, func() -> void:
		for l in bando:
			fez[l.jeito] = fez.get(l.jeito, 0) + 1
			longe[0] = maxf(longe[0], Fauna._distancia(l.corpo.position, CASA))
			solto[0] = maxf(solto[0], Fauna._distancia(l.corpo.position, bando[0].corpo.position)))
	_limpar()
	var certo: bool = ["", "fareja", "deita", "uiva"].all(func(q: String) -> bool: return fez.get(q, 0) > 20) and longe[0] < 18.0 and solto[0] < 14.0
	if not certo:
		print(fez, ", até ", longe[0], " m de casa, ", solto[0], " m do líder")
	return certo

func test_de_noite_roda_muito_mais() -> bool:
	var andou := []
	for tempo: float in [DIA, NOITE]:
		_montar(tempo, 1)
		bando[0].quintal = Fauna.RONDA if tempo == NOITE else 12.0
		var antes := [bando[0].corpo.position, 0.0]
		_passar(60.0, func() -> void:
			antes[1] += Fauna._distancia(antes[0], bando[0].corpo.position)
			antes[0] = bando[0].corpo.position)
		andou.append(antes[1])
		_limpar()
	if andou[1] < andou[0] * 2.0 or andou[1] < 60.0:
		print("em um minuto andou ", andou[0], " m de dia e ", andou[1], " de noite")
		return false
	return true

# Deitado, e atrás de um coelho, só repara de mais perto.
func test_deitado_repara_menos() -> bool:
	_montar(DIA, 1)
	var l := bando[0]
	l.jeito = ""
	l._parar()
	var de_pe := l.repara()
	l.jeito = "deita"
	var deitado := l.repara()
	_limpar()
	return de_pe > deitado and deitado > 0.3

# A dica fica enquanto encaram, e só some de vez quando a pessoa escapa sem briga.
func test_dica_de_quem_e_encarado() -> bool:
	return await _dica_de("lobo", Dicas.ENCARADO)

# Com o morcego, recuar não resolve: é a luz. E aprender uma não apaga a outra.
func test_a_dica_do_morcego_e_apagar_a_luz() -> bool:
	return await _dica_de("morcego", Dicas.NA_LUZ)

func _dica_de(especie: String, texto: String) -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	for i in 3:
		await Engine.get_main_loop().process_frame
	Jogo.fauna.set_physics_process(false)
	Jogo.tempo = 60.0
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	var d: Dicas = p.barra.find_children("*", "Dicas", true, false)[0]
	var a := Jogo.fauna.criar(especie, Jogo.jogador.corpo.position + Vector3(9, 0, 0))
	a.set_physics_process(false)
	var viu := []
	for fase: int in [Atencao.Fase.CALMO, Atencao.Fase.ENCARA, Atencao.Fase.BRAVO, Atencao.Fase.CALMO, Atencao.Fase.ENCARA, Atencao.Fase.CALMO, Atencao.Fase.ENCARA]:
		a.atencao.fase = fase as Atencao.Fase
		viu.append(d._qual() == texto)
	# aprendeu esta; a do outro bicho ainda vem
	Jogo.fauna.sumir(a)
	var outro := Jogo.fauna.criar("lobo" if especie == "morcego" else "morcego", Jogo.jogador.corpo.position + Vector3(9, 0, 0))
	outro.set_physics_process(false)
	outro.atencao.fase = Atencao.Fase.ENCARA
	viu.append(d._qual() == (Dicas.ENCARADO if especie == "morcego" else Dicas.NA_LUZ))
	p.free()
	Jogo.concluidos = []
	Jogo.tempo = 0.0
	if viu != [false, true, false, false, true, false, false, true]:
		print(especie, " ", viu)
		return false
	return true
