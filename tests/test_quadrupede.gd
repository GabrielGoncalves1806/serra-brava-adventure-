extends RefCounted
# O bicho de quatro patas de pele inteira (tarefa H2): a pata que planta, a ordem dos passos, o que custa longe, a flecha, e a luta igual.

const DT := 1.0 / 60.0
const PE := 34

var fauna: Fauna
var j: Jogador
var m: Mundo

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	m = Mundo.new()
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
	j.corpo.position = Vector3(20.5, PE, 20.5)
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

func _bichos() -> Array:
	return Animal.VIVOS

# Anda pelo mundo como manda `rumo(t)` (m/s), e mede as patas por fora: quanto a presa andou, quanto entrou no chão, e em que ordem tocaram.
func _andar(especie: String, onde: Vector3, dura: float, rumo: Callable, dt := DT) -> Dictionary:
	var a := fauna.criar(especie, onde)
	var v: Quadrupede = a._vivo
	var fez := {"desliza": 0.0, "afunda": 0.0, "toques": [], "voo": 0, "juntas": 0, "quadros": 0}
	var presa := {}
	var t := 0.0
	a._modelo.rotation.y = atan2(rumo.call(0.0).x, rumo.call(0.0).z)
	a.estado = Animal.Estado.ANDA
	while t < dura:
		t += dt
		var quer: Vector3 = rumo.call(t)
		a.corpo.mover(quer, dt)
		if quer.length() > 0.1:
			a._virar(quer, dt)
		a.position = a.corpo.position
		a._animar_vivo(dt)
		var no_chao := 0
		for k in 4:
			var q: Quadrupede.Perna = v.pernas[k]
			var bola := Transform3D(Basis.from_euler(a._modelo.rotation), a.position) * v.corpo.agora(v.corpo.nomes()[q.ossos[3]]).origin
			if q.no_chao():
				no_chao += 1
				if presa.has(k):
					fez["desliza"] = maxf(fez["desliza"], Vector2(bola.x - presa[k].x, bola.z - presa[k].z).length())
				else:
					presa[k] = bola
					if t > dura * 0.4:
						fez["toques"].append([k, t])
				fez["afunda"] = maxf(fez["afunda"], a._chao_em(bola.x, bola.z, a.position.y) + q.pe0.y - bola.y)
			else:
				presa.erase(k)
		if t > dura * 0.4:
			fez["quadros"] += 1
			fez["voo"] += int(no_chao == 0)
	fauna.sumir(a)
	return fez

# Reto, fazendo curva, mudando de passo, e com o quadro comprido do celular.
func test_a_pata_presa_nao_escorrega() -> bool:
	_montar()
	var certo := []
	for especie: String in _bichos():
		var corre: float = Animal.ESPECIES[especie]["corrida"]
		for caso: Array in [[1.2, 0.0, DT], [2.3, 0.7, DT], [corre, 0.0, DT], [corre, 1.1, 1.0 / 25.0]]:
			var fez := _andar(especie, Vector3(40.5, PE, 40.5), 4.0, func(t: float) -> Vector3: return Vector3(0, 0, caso[0]).rotated(Vector3.UP, t * caso[1]), caso[2])
			certo.append(fez["desliza"] < 0.01 and fez["afunda"] < 0.03 and fez["toques"].size() > 6)
			if not certo[-1]:
				print(especie, " ", caso, " ", fez["desliza"], " ", fez["afunda"], " ", fez["toques"].size())
		var muda := _andar(especie, Vector3(40.5, PE, 40.5), 7.0, func(t: float) -> Vector3: return Vector3(0, 0, [0.0, 1.0, corre, 2.2, 0.0, corre, 0.0][mini(6, int(t))]))
		certo.append(muda["desliza"] < 0.01 and muda["afunda"] < 0.03)
	_limpar()
	return _deu(certo)

# Subindo e descendo bloco inteiro, meio bloco e escada.
func test_a_pata_acha_o_chao_no_degrau() -> bool:
	_montar()
	for x in range(38, 44):
		for z in range(46, 50):
			m.definir_bloco(Vector3i(x, PE, z), Mundo.Bloco.TERRA)
		for z in range(54, 57):
			m.definir_bloco(Vector3i(x, PE, z), Formas.CORTE if z > 54 else Formas.CORTE + Cortes.ESCADA)
	var certo := []
	for especie: String in _bichos():
		var fez := _andar(especie, Vector3(41.0, PE, 42.0), 12.0, func(_t: float) -> Vector3: return Vector3(0, 0, 1.6))
		certo.append(fez["desliza"] < 0.02 and fez["afunda"] < 0.05)
		if not certo[-1]:
			print(especie, " ", fez["desliza"], " ", fez["afunda"])
	_limpar()
	return _deu(certo)

# No lobo: passo = uma pata de cada vez, de trás e da frente do mesmo lado; trote = aos pares, em diagonal; galope = as duas de trás, as duas da frente, e um pedaço sem nenhuma no chão.
func test_cada_passo_tem_a_sua_ordem() -> bool:
	_montar()
	var certo := []
	for caso: Array in [["passo", 1.5], ["trote", 2.4], ["galope", 4.6]]:
		var fez := _andar("lobo", Vector3(40.5, PE, 30.5), 5.0, func(_t: float) -> Vector3: return Vector3(0, 0, caso[1]))
		var ordem: Array = fez["toques"]
		var juntos := {}
		for i in range(1, ordem.size()):
			if ordem[i][1] - ordem[i - 1][1] < 0.07:
				var par := [ordem[i][0], ordem[i - 1][0]]
				par.sort()
				juntos[par] = juntos.get(par, 0) + 1
		match caso[0]:
			"passo":
				var seguida := []
				for i in 4:
					seguida.append(ordem[i][0])
				var de := seguida.find(2)
				certo.append_array([juntos.is_empty(), [0, 1, 2, 3].map(func(i: int) -> int: return seguida[(de + i) % 4]) == [2, 0, 3, 1], fez["voo"] == 0])
			"trote":
				certo.append_array([juntos.has([1, 2]), juntos.has([0, 3]), not juntos.has([2, 3]), not juntos.has([0, 1])])
			"galope":
				certo.append_array([juntos.has([2, 3]), juntos.has([0, 1]), fez["voo"] > fez["quadros"] / 20])
		if certo.has(false):
			print(caso, " ", juntos, " ", ordem.slice(0, 8), " voo ", fez["voo"], "/", fez["quadros"])
	_limpar()
	return _deu(certo)

# Um desenho por bicho, e a pose só de quem se vê: todo quadro perto, um em cada dois ou três longe, nenhum fora da vista.
func test_longe_custa_menos_e_fora_da_vista_nada() -> bool:
	_montar()
	var certo := []
	for especie: String in _bichos():
		var a := fauna.criar(especie, Vector3(40.5, PE, 40.5))
		certo.append(a._modelo.find_children("*", "MeshInstance3D", true, false).filter(func(q: MeshInstance3D) -> bool: return not q.get_parent() is OlhosNoEscuro).size() == 1)
		certo.append(a._vivo.corpo.pele.mesh.get_surface_count() == 1)
	var feitas := [6.0, 24.0, 60.0].map(func(longe: float) -> int:
		var n := 0
		for quadro in 60:
			n += int(Animal.hora_da_pose(longe, true, quadro, 1))
		return n)
	certo.append_array([feitas[0] == 60, feitas[1] == 30, feitas[2] == 20, not Animal.hora_da_pose(30.0, false, 0, 1)])
	_limpar()
	return _deu(certo, str(feitas))

# A flecha crava no que se vê, em cada pose, e segue a junta em que bateu.
func test_a_flecha_crava_na_pele_e_vai_com_ela() -> bool:
	_montar()
	var certo := []
	for especie: String in _bichos():
		var a := fauna.criar(especie, Vector3(40.5, PE, 40.5))
		a._modelo.rotation.y = 0.0
		for k in 40:
			a._animar_vivo(DT)
		var alto: float = a._vivo.corpo.agora("peito").origin.y
		var de := a.position + Vector3(4, alto, 0.05)
		var achou := Flechas._no_corpo(a, de, Vector3.LEFT)
		var no: Node3D = achou[0]
		var ponto: Vector3 = achou[1] - a.position
		certo.append(no != a._modelo and absf(ponto.y - alto) < 0.05 and ponto.x > 0.03 and ponto.x < Animal.ESPECIES[especie]["caixa"].x * 0.8)
		var cabeca := a._vivo.prender("cabeca")
		var antes := cabeca.position
		for k in 60:
			a.jeito = "uiva" if a._vivo.has_method("_uiva") else "fareja"
			a._animar_vivo(DT)
		certo.append(cabeca.position.distance_to(antes) > 0.03)
		if certo.has(false):
			print(especie, " ", no, " ", ponto, " cabeça ", cabeca.position.distance_to(antes))
	_limpar()
	return _deu(certo)

# O ponto mais alto do bicho, tirando orelha.
func _alto(v: Quadrupede) -> float:
	var alto := 0.0
	for nome: String in v.corpo.nomes():
		alto = maxf(alto, v.corpo.agora(nome).origin.y) if not nome.begins_with("orelha") else alto
	return alto

# O aviso dura o que o Ataque manda, a mudança se vê logo, e de longe não dá pra confundir: na ameaça ele é alto, no aviso está colado no chão.
func test_o_aviso_se_ve_logo_e_nao_parece_ameaca() -> bool:
	_montar()
	var certo := []
	j.corpo.position = Vector3(40.5, PE, 43.0)
	var a := fauna.criar("lobo", Vector3(40.5, PE, 40.5))
	a._modelo.rotation.y = 0.0
	a.atencao.fase = Atencao.Fase.ENCARA
	var altos := []
	for raiva: float in [0.0, 1.0]:
		a.atencao.raiva = raiva
		for k in 90:
			a._animar_vivo(DT)
		altos.append(_alto(a._vivo))
	a.ataque.comecar(a.dados()["golpe"])
	var quadros := 0
	var no_aviso := 0.0
	while a.ataque.fase == Ataque.Fase.AVISA:
		a.ataque.passo(DT)
		quadros += 1
		if a.ataque.fase == Ataque.Fase.AVISA:
			a._animar_vivo(DT)
			if quadros >= 15:  # num quarto de segundo já chegou lá, e fica
				no_aviso = maxf(no_aviso, _alto(a._vivo))
	certo.append_array([absi(quadros - 39) <= 1, no_aviso < altos.min() * 0.75])
	_limpar()
	return _deu(certo, "%d quadros, alto %s na ameaça e %.2f no aviso" % [quadros, altos, no_aviso])
