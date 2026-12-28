extends RefCounted
# O portal com nome e destino (tarefa A29): quem pode ir pra onde, por onde se sai, e o que vai no save.

const Campo := preload("res://tests/campo_da_farm.gd")
const Dungeon := preload("res://tests/dungeon_de_teste.gd")

var campo := Campo.new()
var a: Estrutura
var b: Estrutura
var j: Jogador

func _montar() -> void:
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	j = campo.p.jogador
	a = campo.construir(&"portal", Vector3i(2, 0, 2))
	b = campo.construir(&"portal", Vector3i(12, 0, 2))
	j._pular_pra(a.position + Vector3(0, 0, 1.5))

func _gerador(e: Estrutura, x: int) -> Estrutura:
	var g := campo.construir(&"gerador", Vector3i(x, 0, 8))
	(Jogo.fabrica.peca(g) as Maquina).inserir(&"madeira", 50)
	Jogo.fabrica.ligar(g, e)
	_passos()
	return g

func _passos() -> void:
	for k in 4:
		Jogo.fabrica.passo(0.05)

func _espera() -> void:
	while Jogo.travessia.ativa():
		await Engine.get_main_loop().process_frame

func test_basta_um_lado_ter_forca() -> bool:
	await _montar()
	var ps := Jogo.portais
	var certo := [ps.lista == [a, b], ps.outros(a) == [b], ps.destino(a) == null]
	certo.append_array([ps.problema(a, b).contains("energia"), ps.atravessar(j, a, b) != "", not Jogo.travessia.ativa(), ps.destino(a) == null])
	var g := _gerador(b, 13)  # só do lado de lá
	certo.append_array([ps.problema(a, b) == "", ps.problema(b, a) == ""])
	ps.chave(j, a, false)
	_passos()
	certo.append_array([a.desligada, ps.problema(a, b).contains("alavanca"), ps.problema(b, a).contains("lá")])  # desligado, ninguém sai nem chega
	ps.chave(j, a, true)
	_passos()
	certo.append(ps.atravessar(j, a, b) == "")
	await _espera()
	certo.append_array([j.corpo.position.distance_to(b.position) < 2.5, j.corpo.position.z > b.position.z, ps.destino(a) == b, ps.destino(b) == a])  # na frente dele, e os dois virados um pro outro
	certo.append(ps.atravessar(j, a, b).contains("Longe"))
	Jogo.construcao.quebrar(g.celula)
	_passos()
	certo.append(ps.atravessar(j, b, a).contains("energia"))
	campo.fechar()
	return Campo.certo(certo)

func test_quebrado_some_das_listas() -> bool:
	await _montar()
	var ps := Jogo.portais
	var c := campo.construir(&"portal", Vector3i(12, 0, 12))
	Portais.de(a).destino = c.celula
	_gerador(a, 3)
	var certo := [ps.destino(a) == c, ps.passo(a) > 0.0, ps.outros(a).size() == 2]
	var onde := c.celula
	Jogo.construcao.quebrar(onde)
	_passos()
	certo.append_array([ps.destino(a) == null, ps.passo(a) == 0.0, ps.outros(a) == [b], ps.lista.size() == 2])
	var pedido := {"tipo": &"portal", "quem": j, "item": j.mao(), "celula": a.celula, "como": &"ir", "pra": onde}
	certo.append(Pedidos.aplicar(pedido, func(_p: Dictionary) -> String: return "") != "")
	campo.construir(&"bau", Vector3i(12, 0, 12))  # outra coisa no lugar dele não vira destino
	certo.append(ps.destino(a) == null)
	campo.fechar()
	return Campo.certo(certo)

# Em cada giro sai pela frente; tapando, vai pro lado; tudo tapado, diz que não dá e ninguém sai do lugar.
func test_a_saida_nunca_e_dentro_de_bloco() -> bool:
	await _montar()
	var certo := []
	for giro in 4:
		var e := campo.construir(&"portal", Vector3i(6, 0, 8), giro)
		var frente := Basis(Vector3.UP, giro * PI / 2.0) * Vector3.BACK
		var onde := Portais.saida(e)
		certo.append((onde - e.position).normalized().dot(frente) > 0.9)
		certo.append((Basis(Vector3.UP, Portais.olhar(e)) * Vector3.FORWARD).dot(frente) > 0.99)  # e olha pra fora
		var tapados := 0
		while onde != Vector3.INF and tapados < 80:
			var c := Vector3i(onde.floor())
			certo.append(Jogo.mundo.bloco(c) == Mundo.Bloco.AR and Jogo.mundo.bloco(c + Vector3i.UP) == Mundo.Bloco.AR and not e.celulas().has(c) and onde.distance_to(e.position) < 5.0)
			Jogo.mundo.definir_bloco(c + Vector3i.UP, Mundo.Bloco.PEDRA)
			tapados += 1
			onde = Portais.saida(e)
		certo.append(tapados > 8 and onde == Vector3.INF)
		if giro == 3:
			_gerador(a, 1)
			var de := j.corpo.position
			certo.append(Jogo.portais.atravessar(j, a, e).contains("tapada") and not Jogo.travessia.ativa() and j.corpo.position == de)
		Jogo.construcao.quebrar(e.celula)
		for x in range(0, 14):
			for z in range(1, 16):
				for y in range(0, 4):
					if Jogo.mundo.bloco(Campo.Q + Vector3i(x, y, z)) == Mundo.Bloco.PEDRA:
						Jogo.mundo.definir_bloco(Campo.Q + Vector3i(x, y, z), Mundo.Bloco.AR)
	campo.fechar()
	return Campo.certo(certo)

func test_nome_pelo_lugar_e_trocado() -> bool:
	await _montar()
	var ps := Jogo.portais
	var certo := [Portais.de(a).nome != "" and Portais.de(b).nome != "" and Portais.de(a).nome != Portais.de(b).nome]
	Jogo.sono.cama = a.celula + Vector3i(4, 0, 4)
	certo.append(ps.sugerir(a) == "Portal de casa")
	certo.append_array([ps.batizar(j, a, "  Portal de casa  ") == "", Portais.de(a).nome == "Portal de casa", ps.sugerir(b) == "Portal de casa 2"])
	certo.append_array([ps.batizar(j, a, "   ") != "", Portais.de(a).nome == "Portal de casa"])
	ps.batizar(j, a, "Um nome comprido demais pra caber")
	certo.append(Portais.de(a).nome.length() <= Portais.NOME_ATE)
	for id: String in Portais.DA_ILHA:
		certo.append(Portais.DA_ILHA[id].length() <= Portais.NOME_ATE and Ilhas.FORMAS.has(id))
	certo.append(Portais.DA_ILHA.size() == Ilhas.FORMAS.size())
	campo.fechar()
	return Campo.certo(certo)

func test_nao_vale_dentro_de_dungeon() -> bool:
	var t := Dungeon.new()
	var d := t.montar(7)
	var sala := Vector3i(d.miolo(Planta.CENTRO).position)
	var certo := [Jogo.masmorras.em(sala) == d, Jogo.construcao.pode_colocar(&"portal", sala).contains("dungeon") or Jogo.construcao.pode_colocar(&"portal", sala) == Selo.AVISO]
	d.estado.vitorias = 1  # vencida, a parede já quebra, e nem assim
	var livre := 0
	for x in range(-8, 9):
		for z in range(-8, 9):
			var nao := Jogo.construcao.pode_colocar(&"portal", sala + Vector3i(x, 0, z))
			certo.append(nao != "" or Jogo.masmorras.em(sala + Vector3i(x, 0, z)) == null)
			livre += int(nao.contains("dungeon"))
	certo.append(livre > 0)
	certo.append(Jogo.construcao.pode_colocar(&"portal", Vector3i(60, Dungeon.CHAO, 60)) == "")
	t.limpar()
	return Campo.certo(certo)
