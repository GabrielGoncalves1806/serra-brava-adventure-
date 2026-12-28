extends RefCounted
# O moinho de vento (tarefa A23): cada pá é um item que se prende no eixo, e dá 1 de força.

const Campo := preload("res://tests/campo_da_farm.gd")
const PA := &"pa_moinho"

func _moinho(campo: Variant, pas: int, x := 8, z := 8, giro := 0) -> Estrutura:
	var e: Estrutura = campo.construir(&"moinho", Vector3i(x, 0, z), giro)
	Jogo.fabrica.peca(e).inserir(PA, pas)
	return e

func _passos(n: int, dt := 0.05) -> void:
	for i in n:
		Jogo.fabrica.passo(dt)

# Quantas receitas a serraria termina em 60 s de relógio.
func _serra(e: Estrutura) -> int:
	var fez := 0
	var m: Maquina = Jogo.fabrica.peca(e)
	for i in 1200:
		m.entrada = {&"madeira": 30}
		m.saida.clear()
		Jogo.fabrica.passo(0.05)
		fez += int(m.terminou)
	return fez

func test_cada_pa_da_um() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	var e := _moinho(campo, 0)
	var m: Moinho = Jogo.fabrica.peca(e)
	var serra: Estrutura = campo.construir(&"serraria", Vector3i(16, 0, 8))
	Jogo.fabrica.ligar(e, serra)
	_passos(3)
	var certo := [m.pas == 0, not Jogo.fabrica.energia.energizado(serra), not Jogo.fabrica.trabalhando(e)]
	for n in range(1, 9):
		certo.append(m.inserir(PA, 1) == 0)
		_passos(2)
		certo.append(Jogo.fabrica.energia.rede(serra).gera == n)
	certo.append_array([m.inserir(PA, 1) == 1, m.pas == 8, not m.aceita(PA), m.inserir(&"madeira", 1) == 1, m.conteudo() == {PA: 8}, m.proximo() == &""])
	# a mesma serraria, numa rede que usa 8: com 1, 4 e 8 pás
	for x in [16, 18, 20]:
		Jogo.fabrica.ligar(e, campo.construir(&"quebrador", Vector3i(x, 0, 14)))
	Jogo.fabrica.ligar(e, campo.construir(&"fornalha_eletrica", Vector3i(14, 0, 15)))
	var fez := []
	for n: int in [1, 4, 8]:
		m.tirar(PA, 8)
		m.inserir(PA, n)
		_passos(2)
		fez.append(_serra(serra))
	certo.append(Jogo.fabrica.energia.rede(serra).usa == 8)
	certo.append(fez[0] in [2, 3, 4] and fez[1] == 12 and fez[2] in [23, 24])
	campo.fechar()
	return Campo.certo(certo + ([] if fez[1] == 12 else [fez]))

func test_precisa_de_ceu_e_de_espaco() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	var q: Vector3i = Campo.Q
	var c := Jogo.construcao
	var onde := q + Vector3i(8, 0, 8)
	var certo := [c.pode_colocar(&"moinho", onde, 0) == ""]
	campo.bloco(Vector3i(14, 8, 12), Mundo.Bloco.PEDRA)  # do lado, na altura do eixo: a pá bate
	certo.append(c.pode_colocar(&"moinho", onde, 0).contains("pás"))
	certo.append(c.pode_colocar(&"moinho", onde, 2) == "")  # virado pro outro lado, passa
	campo.bloco(Vector3i(14, 8, 12), Mundo.Bloco.AR)
	campo.bloco(Vector3i(10, 13, 12), Mundo.Bloco.PEDRA)
	certo.append(c.pode_colocar(&"moinho", onde, 0).contains("céu"))
	campo.bloco(Vector3i(10, 13, 12), Mundo.Bloco.AR)
	var e := _moinho(campo, 8)
	_passos(3)
	certo.append(Jogo.fabrica.trabalhando(e))
	# outro na mesma linha bate nele; bem longe, não
	certo.append(c.pode_colocar(&"moinho", q + Vector3i(14, 0, 8), 0).contains("moinho"))
	certo.append(c.pode_colocar(&"moinho", q + Vector3i(19, 0, 8), 0) == "")
	# taparam depois: para, diz por quê, e volta quando destapam
	campo.bloco(Vector3i(7, 9, 12), Mundo.Bloco.PEDRA)
	_passos(60)
	certo.append_array([not Jogo.fabrica.trabalhando(e), Jogo.fabrica.energia.rede(e).gera == 0, LinhaDaRede.de(e).contains("pás")])
	campo.bloco(Vector3i(7, 9, 12), Mundo.Bloco.AR)
	_passos(60)
	certo.append_array([Jogo.fabrica.trabalhando(e), Jogo.fabrica.energia.rede(e).gera == 8])
	campo.fechar()
	return Campo.certo(certo)

func test_so_o_redondo_barra() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var e := _moinho(campo, 2)
	var certo := [e.celulas().size() == 250]
	for c: Array in [[Vector3i(0, 0, 0), false], [Vector3i(4, 0, 4), false], [Vector3i(2, 0, 0), true], [Vector3i(4, 1, 1), true], [Vector3i(2, 5, 2), true], [Vector3i(0, 5, 2), false]]:
		certo.append(e.tapa(e.celula + c[0]) == c[1])
	campo.fechar()
	return Campo.certo(certo)

# De verdade: a pá na mão, a mira no eixo lá do chão, o botão de colocar, e o de usar pra tirar.
func test_prende_e_tira_com_a_mao() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var e := _moinho(campo, 0)
	var j: Jogador = campo.p.jogador
	j.set_physics_process(false)
	j.inventario.slots.fill(null)
	j.inventario.slots[0] = {"id": PA, "n": 3}
	j.selecionar(0)
	j.corpo.position = Vector3(Campo.Q) + Vector3(10.5, 0, 17.5)
	var olho := j.corpo.position + Jogador.OLHOS
	var fez := {}
	var anota := func(o_que: String, n: int) -> void: fez[o_que] = int(fez.get(o_que, 0)) + n
	Eventos.fez.connect(anota)
	var eixo := Moinho.eixo(e)
	j.alvo = {}
	j.raio = {"origem": olho, "dir": (eixo - olho).normalized()}
	var certo := [j.interacao.alvo() == e, e.texto_acao().contains("1 de 8"), j.interacao.prender(j) == "", Jogo.fabrica.peca(e).pas == 1, j.inventario.contar(PA) == 2]
	j.interacao.interagir(j)  # a tecla de usar também prende
	certo.append_array([Jogo.fabrica.peca(e).pas == 2, j.inventario.contar(PA) == 1])
	j.raio["dir"] = Vector3(0, -0.3, 1).normalized()  # olhando pro outro lado
	certo.append_array([j.interacao.alvo() == null, j.interacao.prender(j) != "", Jogo.fabrica.peca(e).pas == 2])
	# de mão vazia, encostado nela
	j.selecionar(3)
	j.corpo.position = Vector3(Campo.Q) + Vector3(10.5, 0, 13.6)
	j.alvo = {"bloco": Campo.Q + Vector3i(10, 1, 12), "normal": Vector3i.ZERO, "objeto": e}
	certo.append_array([j.interacao.alvo() == e, e.texto_acao().contains("Tirar")])
	j.interacao.interagir(j)
	certo.append_array([Jogo.fabrica.peca(e).pas == 1, j.inventario.contar(PA) == 2])
	certo.append(fez.get("prendeu_pa") == 2 and not fez.has("oito_pas"))
	Jogo.fabrica.peca(e).inserir(PA, 6)
	j.selecionar(0)
	certo.append(j.interacao.prender(j) == "" and fez.get("oito_pas") == 1)
	Eventos.fez.disconnect(anota)
	certo.append(j.interacao.prender(j).contains("oito") and j.inventario.contar(PA) == 1)
	campo.fechar()
	return Campo.certo(certo)

func test_quebra_e_salva() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	var e := _moinho(campo, 5)
	var poste: Estrutura = campo.construir(&"poste", Vector3i(16, 0, 10))
	Jogo.fabrica.ligar(e, poste)
	var certo := [Jogo.fabrica.energia.pode_ligar(e, poste) == ""]
	var obras: Dictionary = JSON.parse_string(JSON.stringify(Jogo.construcao.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(Jogo.fabrica.salvar()))
	Jogo.construcao.carregar(obras)
	Jogo.fabrica.carregar(dentro)
	_passos(3)
	e = Jogo.construcao.em(Campo.Q + Vector3i(10, 3, 10))
	certo.append_array([e != null and e.tipo == "moinho", Jogo.fabrica.peca(e).pas == 5, Jogo.fabrica.energia.rede(Jogo.construcao.em(Campo.Q + Vector3i(16, 0, 10))).gera == 5])
	Jogo.construcao.quebrar(e.celula)
	certo.append_array([campo.no_chao(&"moinho") == 1, campo.no_chao(PA) == 5, campo.no_chao(&"fio_cobre") == 1])
	campo.fechar()
	return Campo.certo(certo)

# Uma pá gira torto e fraco; oito, firme e depressa.
func test_o_jeito_de_girar() -> bool:
	var certo := []
	var media := func(n: int) -> Array:
		var a := 0.0
		var menor := INF
		var maior := 0.0
		var t := 0.0
		while a < TAU:
			var v := MoinhoVivo.volta(n, a)
			menor = minf(menor, v)
			maior = maxf(maior, v)
			a += v * 0.02
			t += 0.02
		return [TAU / t, menor, maior]
	var antes := 0.0
	for n in range(1, 9):
		var m: Array = media.call(n)
		certo.append(m[0] > antes * 0.98 and m[1] > 0.0)
		antes = m[0]
	var uma: Array = media.call(1)
	var oito: Array = media.call(8)
	certo.append_array([uma[2] > uma[1] * 3.0, is_equal_approx(oito[1], oito[2]), oito[0] > uma[0] * 2.0, MoinhoVivo.volta(0, 1.0) == 0.0])
	return Campo.certo(certo)

static func _triangulos(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_index_len(i) / 3
	return n

func test_magro_e_com_a_mesma_cara() -> bool:
	var antes: int = Opcoes.pegar("qualidade")
	var peso := {}
	var caixas := {}
	for q: int in [Qualidade.LEVE, Qualidade.ALTA]:
		Opcoes.mudar("qualidade", q)
		var torre := Obras.fixa(&"moinho")
		var helice := Obras.helice(8)
		peso[q] = _triangulos(torre) + _triangulos(helice)
		caixas[q] = [torre.get_aabb(), helice.get_aabb()]
	Opcoes.mudar("qualidade", antes)
	print("   moinho com oito pás: ", peso)
	var certo := [peso[Qualidade.LEVE] <= 4500, peso[Qualidade.ALTA] <= 10000]
	for i in 2:
		certo.append((caixas[Qualidade.LEVE][i].size - caixas[Qualidade.ALTA][i].size).length() < 0.35)
	var disco: AABB = caixas[Qualidade.ALTA][1]
	certo.append(absf(disco.get_center().y) < 0.2 and disco.size.y > 9.0 and disco.size.y < 9.7)  # em volta do eixo, e do tamanho que se confere
	return Campo.certo(certo)

func test_no_mundo_sao_poucas_pecas() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var e := _moinho(campo, 8)
	for i in 90:
		await Engine.get_main_loop().process_frame
	var visiveis := e.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree() and m.mesh != null)
	campo.fechar()
	return Campo.certo([visiveis.size() <= 3])  # torre, hélice e o isolador do fio
