extends RefCounted
# O slime (tarefa H13): anda aos pulos, larga quem foge, se divide em dois, e o corpo achata sem murchar nem sair do chão. Onde ele nasce é o test_visitas.gd; o aviso do golpe, o test_aviso.gd.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0

var fauna: Fauna
var j: Jogador
var m: Mundo

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(longe := 30.0) -> void:
	m = Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + Vector3(longe, 0, 0)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._matilha_em = 99999.0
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

func _slimes(especie := "slimezinho") -> Array:
	return fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == especie)

func _passar(s: float) -> void:
	for i in int(s / DT):
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(DT)
		Jogo.tempo += DT

func test_so_sai_do_lugar_no_ar_e_chega_onde_queria() -> bool:
	_montar()
	var s: Slime = fauna.criar("slime", MEIO)
	var certo := []
	var no_chao := 0.0
	var andou := 0.0
	s._ir_pra(MEIO + Vector3(-20, 0, 0))
	for i in int(8.0 / DT):
		s._pensa_em = 9.0
		s.estado = Animal.Estado.ANDA
		var era := s.corpo.position
		s._physics_process(DT)
		var d := s.corpo.position.distance_to(era)
		andou += d
		if s._salto <= Slime.JUNTA or s._salto >= Slime.CAI:
			no_chao = maxf(no_chao, d)
	var quer: float = 8.0 * s.dados()["passeio"]
	certo = [no_chao < 0.001, absf(andou - quer) < quer * 0.2]
	_limpar()
	return _deu(certo, "no chão andou %.4f; ao todo %.2f, e queria %.2f" % [no_chao, andou, quer])

func test_o_grande_vira_dois_e_o_pequeno_acaba() -> bool:
	_montar(4.0)
	var veio := {}
	var anota := func(o_que: String, n: int) -> void: veio[o_que] = veio.get(o_que, 0) + n
	Eventos.fez.connect(anota)
	var s: Slime = fauna.criar("slime", MEIO)
	s.apanhar(999.0, j.corpo.position)
	var filhos := _slimes()
	var certo := [filhos.size() == 2, _slimes("slime").is_empty(), veio.get("matou:slime", 0) == 1]
	_passar(1.0)
	certo.append_array([j.status.vida == 100.0, filhos[0].corpo.position.distance_to(filhos[1].corpo.position) > 1.2, filhos.all(func(f: Slime) -> bool: return f.ataque._folga > 0.0 or f.ataque.ativo())])
	for f: Slime in filhos:
		f.apanhar(999.0, j.corpo.position)
	certo.append_array([_slimes().is_empty(), veio.get("matou:slimezinho", 0) == 2])
	Eventos.fez.disconnect(anota)
	var fora: Slime = fauna.criar("slime", MEIO)   # morto por outro bicho: não rende, nem se divide
	fora.apanhar(999.0, MEIO + Vector3.BACK, 1.0, false)
	certo.append(_slimes().is_empty())
	_limpar()
	return _deu(certo)

func test_encurralado_os_filhos_nao_nascem_na_parede() -> bool:
	_montar(12.0)
	for x in range(63, 66):
		for z in range(63, 66):
			for y in 3:
				if x != 64 or z != 64:
					m.definir_bloco(Vector3i(x, 34 + y, z), Mundo.Bloco.PEDRA)
	fauna.criar("slime", MEIO).apanhar(999.0, MEIO + Vector3.RIGHT)
	var certo := [_slimes().size() == 2]
	_passar(2.0)
	for f: Slime in _slimes():
		certo.append(Vector3i(f.corpo.position.floor()) == Vector3i(64, 34, 64))
	_limpar()
	return _deu(certo)

# Dá pra passar do lado: ele repara, mas só vem em quem chega perto, e desiste logo.
func test_larga_quem_vai_embora() -> bool:
	_montar(6.0)
	var s: Slime = fauna.criar("slime", MEIO)
	s.casa = MEIO
	_passar(6.0)
	var certo := [s.atencao.fase != Atencao.Fase.BRAVO, j.status.vida == 100.0]
	s.atencao.ultimo = j.corpo.position
	s.atencao.enfurecer()
	for i in int(6.0 / DT):
		j.corpo.position.x += 4.2 * DT   # andando, sem correr
		_passar(DT * 1.01)
	certo.append_array([s.atencao.fase == Atencao.Fase.CALMO, j.status.vida == 100.0])
	_limpar()
	return _deu(certo)

func _ossos(g: CorpoDeSlime) -> Array:
	return range(4).map(func(i: int) -> Transform3D: return g._g[i])

# Em toda pose: nada vira conta quebrada, o que perde de altura ganha de lado, o pé encosta no chão, e só um enfeite aparece.
func test_o_corpo_achata_sem_murchar() -> bool:
	_montar()
	var s: Slime = fauna.criar("slime", MEIO)
	var g := s._gosma()
	var golpe: Dictionary = s.dados()["golpe"]
	var certo := []
	var baixo := INF
	var alto := 0.0
	for caso: Array in [["", 0], ["pasta", 0], ["alerta", 0], ["ameaca", 0], ["procura", 0], ["enrolado", 0], ["", Ataque.Fase.AVISA], ["", Ataque.Fase.BATE], ["", Ataque.Fase.DESCANSA]]:
		s.ataque.golpe = golpe
		s.ataque.fase = caso[1]
		for k in 50:
			s.ataque.p = k / 50.0
			g.posar(caso[0], s.ataque, 1.0, DT)
			g.passar(DT, Transform3D(), Vector3(sin(k * 0.3), 0, 0), func(_x: float, _z: float, _y: float) -> float: return 0.0)
			var ossos := _ossos(g)
			baixo = minf(baixo, g._alt)
			alto = maxf(alto, g._alt)
			var gordo: float = ossos[1].basis.get_scale().x
			var bom: bool = ossos.all(func(t: Transform3D) -> bool: return t.is_finite() and t.basis.determinant() > 0.01)
			bom = bom and gordo * gordo * g._alt > 0.7 and gordo * gordo * g._alt < 1.6
			if caso[1] == 0:
				bom = bom and absf(ossos[0].origin.y) < 0.03
			var a_vista := CorpoDeSlime.ENFEITES.filter(func(e: String) -> bool: return g._g[g.osso[e]].basis.get_scale().x > 0.5)
			bom = bom and a_vista == [g.enfeite]
			if not bom:
				certo.append(false)
				push_error("%s %d: altura %.2f, largura %.2f, pé %s, enfeites %s" % [caso, k, g._alt, gordo, ossos[0].origin, a_vista])
				_limpar()
				return false
	certo = [baixo < 0.5, alto > 1.2]   # vira panqueca no aviso, e estica no pulo
	_limpar()
	return _deu(certo, "de %.2f a %.2f" % [baixo, alto])

func test_no_brejo_ele_tem_cogumelo_e_o_filho_puxa_o_pai() -> bool:
	_montar(12.0)
	var s: Slime = fauna.criar("slime", MEIO)
	s._gosma().enfeite = "cogumelo"
	s.apanhar(999.0, j.corpo.position)
	var certo := [_slimes().all(func(f: Slime) -> bool: return f._gosma().enfeite == "cogumelo" and f._modelo.scale.x < 0.7)]
	_limpar()
	return _deu(certo)

# Empurrado pra dentro do rio, ele boia e sai sozinho; antes ficava no fundo pra sempre, da cor da água.
func test_caiu_na_agua_boia_e_sai() -> bool:
	var certo := []
	var pior := 0.0
	for lado: float in [-1.0, 1.0]:
		_montar(20.0)
		var s: Slime = fauna.criar("slime", MEIO)
		for x in range(66, 71):
			for z in 128:
				for y in [32, 33]:
					Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AGUA)
		s.corpo.position = Vector3(68.5 + lado * 1.2, 32, 64.5)
		s.casa = Vector3(60.5, 34, 64.5)
		var saiu := false
		var levou := 0.0
		while levou < 12.0 and not saiu:
			s._physics_process(DT)
			Jogo.tempo += DT
			levou += DT
			saiu = not s._molha(s.corpo.position) and s.corpo.position.y > 33.9
		pior = maxf(pior, levou)
		for i in 240:   # e não volta
			s._physics_process(DT)
			Jogo.tempo += DT
		certo.append_array([saiu, not s._molha(s.corpo.position)])
		_limpar()
	return _deu(certo, "levou %.1f s" % pior)
