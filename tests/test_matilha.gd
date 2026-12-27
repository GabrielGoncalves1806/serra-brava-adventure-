extends RefCounted
# Lobo também de dia (tarefas L10 e L37): ele mora na mata e na serra, e não nasce atrás de ninguém. Mundo plano com campo, mata (x de 140 pra cima) e serra (z de 160 pra cima).

const DT := 0.05
const DIA := 5.0
const CAMPO := Vector3(90.5, 34, 90.5)
const MATA := Vector3(185.5, 34, 100.5)
const SERRA := Vector3(120.5, 34, 200.5)

var fauna: Fauna
var j: Jogador

func _montar(onde: Vector3, tempo := DIA) -> void:
	var m := Mundo.new()
	m.biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	m.biomas.fill(Terreno.Bioma.CAMPO)
	for x in range(50, 240):
		for z in range(50, 240):
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
			if x >= 140 or z >= 160:
				m.biomas[x + z * Mundo.TAM.x] = Terreno.Bioma.SERRA if z >= 160 else Terreno.Bioma.MATA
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
	j.corpo.position = onde
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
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

func _lobos() -> Array:
	return fauna.bichos.filter(func(a: Animal) -> bool: return a is Lobo)

# Anda o tempo, sem deixar anoitecer. Para quando `ate` disser; devolve quantos segundos foram.
func _passar(segundos: float, ate := Callable(), hora_parada := true) -> float:
	for i in int(segundos / DT):
		if not hora_parada:
			Jogo.tempo += DT
		j.status.vida = 100.0
		fauna._physics_process(DT)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(DT)
		if ate.is_valid() and ate.call():
			return i * DT
	return segundos

func _chegou() -> bool:
	return not _lobos().is_empty()

func _foram() -> bool:
	return _lobos().is_empty()

# Mora lá: aparece longe e fora da vista, nunca no campo.
func test_mora_na_mata_e_na_serra_e_nao_no_campo() -> bool:
	var certo := true
	for caso: Array in [[CAMPO, DIA, 0, 0], [MATA, DIA, 2, 2], [SERRA, DIA, 2, 2], [MATA, 240.0 * 4 + DIA, 2, 3], [SERRA, 240.0 * 4 + DIA, 2, 3]]:  # onde, hora, de quantos, até quantos
		_montar(caso[0], caso[1])
		_passar(20.0, _chegou)
		var quantos := _lobos().size()
		var perto := INF
		var a_vista := false
		for l: Lobo in _lobos():
			perto = minf(perto, Fauna._distancia(l.corpo.position, j.corpo.position))
			a_vista = a_vista or fauna.a_vista(l.corpo.position)
		if quantos < caso[2] or quantos > caso[3] or perto < 22.0 or a_vista:
			print(caso, ": ", quantos, " lobos, o mais perto a ", perto, " m, à vista: ", a_vista)
			certo = false
		_limpar()
	return certo

# Nenhum bicho, de espécie nenhuma, brota na frente de quem está olhando.
func test_ninguem_nasce_a_vista() -> bool:
	_montar(MATA)
	var viu := []
	for i in 60:
		j.camera_rig._yaw = i * 0.7
		fauna._nasce_em = 0.0
		fauna._lobo_em = 0.0
		fauna._matilha_em = 0.0
		Jogo.tempo = DIA if i % 2 == 0 else 240.0 * 8 + 170.0
		fauna._physics_process(DT)
		for a: Animal in fauna.bichos.duplicate():
			if fauna.a_vista(a.corpo.position):
				viu.append(a.especie)
			fauna.sumir(a)
	_limpar()
	if not viu.is_empty():
		print("nasceram à vista: ", viu)
		return false
	return true

# Cinco minutos parado na mata, de dia: eles ficam por lá, na terra deles, e ninguém vem buscar.
func test_quem_fica_quieto_nao_e_cacado() -> bool:
	_montar(MATA)
	var fora := [0]
	var maximo := [0]
	var mordeu := [false]
	_passar(300.0, func() -> bool:
		maximo[0] = maxi(maximo[0], _lobos().size())
		mordeu[0] = mordeu[0] or j.status.vida < 100.0
		for l: Lobo in _lobos():
			fora[0] += 0 if fauna.terra_de_lobo(l.corpo.position) else 1
		return false)
	var restam := _lobos().size()
	_limpar()
	if maximo[0] > 3 or restam < 1 or fora[0] > 20 or mordeu[0]:
		print("no máximo ", maximo[0], " juntos, restam ", restam, ", passos fora da terra ", fora[0], ", mordeu ", mordeu[0])
		return false
	return true

func test_morta_a_matilha_a_proxima_demora() -> bool:
	_montar(MATA)
	_passar(20.0, _chegou)
	for l: Lobo in _lobos():
		l.apanhar(100.0, j.corpo.position)
	var descanso := _passar(240.0, _chegou)
	_limpar()
	if descanso < 90.0 or descanso > 160.0:
		print("descanso ", descanso, " s")
		return false
	return true

# Briga começada na mata: quem sai dela, ou vai longe, fica em paz.
func test_quem_sai_da_terra_deles_ou_vai_longe_fica_em_paz() -> bool:
	var certo := true
	for caso: Array in [[Vector3(150.5, 34, 100.5), Vector3(128.5, 34, 100.5)], [MATA, MATA + Vector3(-36, 0, 0)]]:  # onde brigam, pra onde foge
		_montar(caso[0])
		fauna._matilha_em = 99999.0
		for i in 2:
			var l := fauna.criar("lobo", caso[0] + Vector3(6, 0, i * 2.0))
			l.bando = 9
			l.casa = caso[0] + Vector3(12, 0, 0)
			l.atencao.enfurecer()
		_passar(4.0)
		var brigavam := _lobos().filter(func(l: Lobo) -> bool: return l.atencao.fase == Atencao.Fase.BRAVO).size()
		j.corpo.position = caso[1]
		_passar(1.5)  # o golpe que já vinha acaba
		var ruim := [0]
		_passar(30.0, func() -> bool:
			ruim[0] += 1 if j.status.vida < 100.0 or _lobos().any(func(l: Lobo) -> bool: return l.atencao.fase == Atencao.Fase.BRAVO) else 0
			return false)
		if brigavam != 2 or ruim[0] > 0:
			print(caso, ": ", brigavam, " brigando; passos bravos depois de escapar: ", ruim[0])
			certo = false
		_limpar()
	return certo

func test_a_matilha_deixa_os_coelhos_em_paz() -> bool:
	_montar(MATA)
	for i in 3:
		fauna.criar("lobo", MATA + Vector3(13, 0, i * 2.0)).bando = 9
	var comidos := [0]  # os que correm pra longe somem sozinhos: só conta quem morreu
	for i in 4:
		fauna.criar("coelho", MATA + Vector3(16 + i * 2.0, 0, 6)).morreu.connect(func(_a: Animal) -> void: comidos[0] += 1)
	fauna._matilha_em = 99999.0
	_passar(40.0)
	_limpar()
	if comidos[0] != 0:
		print("comeram ", comidos[0], " coelhos de 4")
		return false
	return true

func test_amanheceu_ficam_no_maximo_tres() -> bool:
	_montar(MATA, 240.0 * 8 + 200.0)
	for i in 6:
		fauna.criar("lobo", MATA + Vector3(8, 0, i * 2.0 - 5))
	fauna._lobo_em = 99999.0
	_passar(2.0)
	var de_noite := _lobos().size()
	Jogo.tempo = 240.0 * 9
	_passar(20.0)
	var de_dia := _lobos().size()
	_limpar()
	if de_noite != 6 or de_dia > 3:
		print("de noite ", de_noite, ", de dia ", de_dia)
		return false
	return true

func test_fogueira_protege_de_dia() -> bool:
	_montar(MATA)
	Jogo.construcao.colocar(&"fogueira", Vector3i(186, 34, 100), 0)
	_passar(60.0, _chegou)
	var antes := _lobos().size()
	var mordeu := [false]
	_passar(40.0, func() -> bool:
		mordeu[0] = mordeu[0] or j.status.vida < 100.0
		return false)
	_limpar()
	if antes < 2 or mordeu[0]:
		print(antes, " lobos; mordeu ao lado do fogo: ", mordeu[0])
		return false
	return true
