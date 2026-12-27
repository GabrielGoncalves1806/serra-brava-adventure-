extends RefCounted
# A Aranha-rainha (tarefa W37): a teia, os três jeitos de cortar o cabo, a queda que abre a barriga, e a volta pro alto. Cada teste mexe no ninho de prova de tests/ninho_da_rainha.gd.

const Ninho := preload("res://tests/ninho_da_rainha.gd")

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _novo(pessoa := Vector3(0, 0, 8)) -> Ninho:
	var n := Ninho.new()
	n.montar_ninho(5, pessoa)
	n.passar(0.1)
	return n

func _sem_teia(n: Ninho) -> void:
	for a in n.com_cabo():
		a.romper()

# Pendurada, casco nenhum racha: o golpe resvala, e a pessoa ouve o que fazer.
func test_no_alto_ela_nao_apanha() -> bool:
	var n := _novo()
	n.passar(1.0)
	var r := n.rainha
	var cheia := r.vida
	r.apanhar(20.0, n.j.corpo.position)
	r.flechado(20.0, n.j.corpo.position, 1.0)
	var certo := [r.modo == Rainha.Modo.ALTO, r.vida == cheia, not r.ponto.aberto, r.corpo.position.y > n.no_ninho(Vector3.ZERO).y + 2.5, n.com_cabo().size() == 3, n.tocos().size() == 6]
	n.limpar()
	return _deu(certo)

# Lâmina em três golpes, tocha de uma vez com o fogo subindo, a mão no dobro. Toco sem cabo não faz nada.
func test_cada_jeito_de_cortar() -> bool:
	var certo := []
	for caso: Array in [[&"espada_ferro", 3], [&"machado1", 3], [&"tocha", 1], [&"", 6]]:
		var n := _novo()
		var a := n.com_cabo()[0]
		var solto: AmarraDaRainha = n.tocos().filter(func(t: AmarraDaRainha) -> bool: return not t.ligada())[0]
		solto.golpear(caso[0])
		var golpes := 0
		while a.ligada() and a.queimando() < 0.0 and golpes < 20:
			a.golpear(caso[0])
			golpes += 1
		n.passar(1.2)
		certo.append_array([golpes == caso[1], n.com_cabo().size() == 2, n.rainha.teia.inteiros() == 2, not solto.ligada()])
		n.limpar()
	return _deu(certo)

# Flecha que passa pelo nó que brilha corta o cabo dele; no toco também.
func test_flecha_no_no_e_no_toco() -> bool:
	var n := _novo()
	n.passar(1.6)
	var teia := n.rainha.teia
	var olho := n.no_ninho(Vector3(0, 1.5, 8))
	Jogo.flechas.atirar(n.j, &"flecha", olho, Flechas.mirar(olho, teia.no_de(0), 1.0), 1.0)
	for k in 60:
		Jogo.flechas.passo(Ninho.DT)
		n.passar(Ninho.DT)
	var certo := [teia.inteiros() == 2, not teia.cabos[0].inteiro]
	n.com_cabo()[0].flechado(&"flecha")
	certo.append(teia.inteiros() == 1)
	n.com_cabo()[0].flechado(&"flecha")
	n.passar(3.0, func() -> bool: return n.rainha.ponto.aberto)
	var cheia := n.rainha.vida
	Acoes.acertar(n.rainha, 8.0, n.j.corpo.position, 0.3, false, n.j, &"flecha_cobre", true)
	certo.append(absf(cheia - n.rainha.vida - 8.0 * Rainha.FLECHA) < 0.6)
	n.limpar()
	return _deu(certo)

# Sem cabo nenhum ela despenca de costas, a barriga abre, e ali apanha. Depois se vira, sobe e tece em outros tocos.
func test_sem_cabo_ela_cai_e_apanha() -> bool:
	var n := _novo()
	n.passar(1.0)
	var r := n.rainha
	var antes := n.com_cabo()
	_sem_teia(n)
	var levou := n.passar(3.0, func() -> bool: return r.ponto.aberto)
	var certo := [levou < 1.5, r.caida(), absf(r.corpo.position.y - n.no_ninho(Vector3.ZERO).y) < 0.05]
	var cheia := r.vida
	r.apanhar(20.0, n.j.corpo.position)
	certo.append(r.vida == cheia - 20.0)
	var aberta := n.passar(9.0, func() -> bool: return not r.ponto.aberto)
	certo.append(aberta > 4.0 and aberta < 6.0)
	n.por_pessoa(Vector3(0, 0, 11))
	var voltou := n.passar(20.0, func() -> bool: return r.modo == Rainha.Modo.ALTO)
	var agora := n.com_cabo()
	certo.append_array([voltou < 16.0, agora.size() == 3, not agora.any(func(a: AmarraDaRainha) -> bool: return antes.has(a))])
	r.apanhar(20.0, n.j.corpo.position)
	certo.append(r.vida == cheia - 20.0)
	n.limpar()
	return _deu(certo, "caiu em %.1f s, aberta %.1f s, voltou em %.1f s" % [levou, aberta, voltou])

# Caída de costas, a flecha crava onde a barriga está agora, e não onde estaria com ela em pé.
func test_a_flecha_crava_na_barriga_virada() -> bool:
	var n := _novo()
	n.passar(0.5)
	var r := n.rainha
	_sem_teia(n)
	n.passar(3.0, func() -> bool: return r.ponto.aberto)
	for k in 60:
		n.passar(Ninho.DT)
		r.position = r.corpo.position
		r._animar(Ninho.DT)
	var frente := r._frente()
	var marca := r.corpo.position + Basis(Vector3.UP, r._modelo.rotation.y) * r._corpo.corpo.agora("folego").origin
	var de := marca + Vector3.UP * 5.0 + frente * 3.0
	var onde := Flechas._no_corpo(r, de, (marca - de).normalized())
	var alto: float = onde[1].y - r._piso
	var certo := [onde[0] is Node3D, alto > 0.6 and alto < 2.8, onde[1].distance_to(marca) < 1.5]
	n.limpar()
	return _deu(certo, "cravou a %.1f m do chão, a %.1f m da marca" % [alto, onde[1].distance_to(marca)])

# Quem não tem arco, nem tocha, nem lâmina: fica do lado de um toco, sai na hora, e ela mesma rasga o cabo, mergulhando ou varrendo.
func test_o_mergulho_dela_corta() -> bool:
	var n := _novo()
	n.passar(1.0)
	var r := n.rainha
	var cortou := 0
	for vez in 12:
		if n.com_cabo().is_empty() or r.caida():
			break
		var a := n.com_cabo()[0]
		var pra := ((r._hub - a.position) * Vector3(1, 0, 1)).normalized()
		n.j._pular_pra(Vector3(a.position.x, r._piso, a.position.z) + pra * 1.4)
		n.passar(12.0, func() -> bool: return r.golpe_atual in ["mergulho", "bote", "varrida"] and r.ataque.fase == Ataque.Fase.BATE)
		n.j._pular_pra(n.j.corpo.position + pra.rotated(Vector3.UP, 1.4) * 4.0)
		var tinha := n.com_cabo().size()
		n.passar(1.0)
		cortou += tinha - n.com_cabo().size() if n.com_cabo().size() < tinha else 0
	var certo := [cortou >= 3, r.caida() or r.ponto.aberto]
	n.limpar()
	return _deu(certo, "cortou %d" % cortou)

# O que acerta, avisa e prende: o cuspe segura o pé, e golpe ou tempo solta.
func test_o_cuspe_prende_o_pe() -> bool:
	var n := _novo()
	var r := n.rainha
	n.passar(6.0, func() -> bool: return n.j.teia.preso())
	var certo := [n.j.teia.preso(), n.j.status.vida < 100.0, not n.j.rolamento.pode()]
	var s := 0.0
	while n.j.teia.preso() and s < 5.0:
		s += Ninho.DT
		certo[0] = certo[0] and n.j.teia.passar(Ninho.DT) <= 1.0
	certo.append(s > 1.5 and s < 2.2)
	n.j.teia.grudar(1.9)
	n.j.golpe.numero += 1
	n.j.teia.passar(Ninho.DT)
	certo.append(n.j.teia.resta < 1.4)
	n.limpar()
	return _deu(certo, "%.2f s" % s)

# Na metade da vida: quatro cabos, e só os casulos inteiros soltam aranhinha, no máximo três vivas. Vencida, elas caem junto.
func test_a_segunda_fase_e_os_casulos() -> bool:
	var certo := []
	for quebra: int in [0, 4]:
		var n := _novo()
		n.passar(0.5)
		for k in quebra:
			n.ovos()[k].golpear(&"")
		var r := n.rainha
		_sem_teia(n)
		n.passar(3.0, func() -> bool: return r.ponto.aberto)
		r.apanhar(r.vida * 0.6, n.j.corpo.position)
		certo.append(r.furia)
		n.por_pessoa(Vector3(0, 0, 11))
		var mais := 0
		for k in 60 * 14:
			n.passar(Ninho.DT)
			n.j.status.vida = 100.0
			mais = maxi(mais, r.filhotes.size())
		certo.append_array([mais == (3 if quebra == 0 else 0), n.com_cabo().size() == 4 or r.modo != Rainha.Modo.ALTO])
		_sem_teia(n)
		n.passar(4.0, func() -> bool: return r.ponto.aberto)
		certo.append(r.ponto.aberto)
		var filhos := r.filhotes.duplicate()
		r.apanhar(9999.0, n.j.corpo.position)
		certo.append(filhos.all(func(a: Variant) -> bool: return not is_instance_valid(a) or a.vida <= 0) and n.com_cabo().is_empty())
		n.limpar()
	return _deu(certo)

# Em dois minutos cortando sempre que dá, nunca falta cabo com ela no alto, e ela não fica parada em lugar nenhum.
func test_nunca_falta_o_que_cortar() -> bool:
	var n := _novo()
	var r := n.rainha
	var sem := 0.0
	var parada := 0.0
	var pior := 0.0
	var quedas := 0
	var era := -1
	var de_costas := false
	for k in 60 * 120:
		n.passar(Ninho.DT)
		n.j.status.vida = 100.0
		if k % 200 == 0:
			var a := k * 0.7
			n.por_pessoa(Vector3(cos(a) * 8.0, 0, sin(a) * 8.0))
		if k % 260 == 0 and not n.com_cabo().is_empty() and r.modo != Rainha.Modo.SOBE:
			n.com_cabo()[0].romper()
		if r.modo == Rainha.Modo.ALTO and r.teia.inteiros() == 0:
			sem += Ninho.DT
		parada = parada + Ninho.DT if r.modo == era and not r.ataque.ativo() else 0.0
		pior = maxf(pior, parada)
		quedas += 1 if r.caida() and not de_costas else 0
		de_costas = r.caida()
		era = r.modo
	var certo := [sem == 0.0, pior < 6.0, quedas >= 2]
	n.limpar()
	return _deu(certo, "sem cabo %.1f s, parada %.1f s, quedas %d" % [sem, pior, quedas])
