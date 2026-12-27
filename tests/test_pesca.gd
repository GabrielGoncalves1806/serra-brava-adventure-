extends RefCounted
# A vara de pesca num botão só (tarefa X1). Os passos da física são contados na mão, num tablado no céu com um lago na frente.

const DT := 1.0 / 60.0
const Y := 51
const PE := Vector3(128.5, Y, 134.5)

var p: Principal
var j: Jogador
var _avisos := []

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(116, 141):
		for z in range(108, 138):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 2, z), Mundo.Bloco.PEDRA)
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.AGUA if z < 131 and z > 109 and x > 117 and x < 139 else Mundo.Bloco.TERRA)
	j.set_physics_process(false)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	Eventos.aviso.connect(_ao_avisar)
	await _de_novo()

func _ao_avisar(texto: String) -> void:
	_avisos.append(texto)

func _fechar() -> void:
	Eventos.aviso.disconnect(_ao_avisar)
	for acao: String in ["quebrar", "mover_frente", "rolar"]:
		Input.action_release(acao)
	p.free()
	Jogo.pausar(false)
	Jogo.tempo = 0.0

func _de_novo() -> void:
	Input.action_release("quebrar")
	Jogo.pausado = false
	j.pesca.parar()
	j.pesca.sorte.seed = 5
	Jogo.tempo = 60.0
	j._pular_pra(PE)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.25
	for i in Inventario.TAMANHO:
		j.inventario.slots[i] = null
	j.inventario.slots[0] = {"id": &"vara_pesca", "n": 1}
	j.inventario.slots[1] = {"id": &"machado1", "n": 1}
	j.selecionar(0)
	j.camera_rig.seguir(j.corpo.position + Jogador.OLHOS, 1.0)
	await Engine.get_main_loop().process_frame
	_andar(0.5)
	_avisos = []

func _andar(s: float) -> void:
	for i in roundi(s / DT):
		j._physics_process(DT)

func _apertar() -> void:
	Input.action_press("quebrar")
	_andar(DT * 2)
	Input.action_release("quebrar")
	_andar(DT * 2)

# Anda até a fase, ou desiste.
func _ate(fase: Pesca.Fase, limite := 20.0) -> bool:
	var t := 0.0
	while j.pesca.fase != fase and t < limite:
		_andar(DT)
		t += DT
	return j.pesca.fase == fase

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra, " ", _avisos)
	return not lista.has(false)

func test_joga_espera_belisca_afunda_e_puxa() -> bool:
	await _abrir()
	var certo := []
	_apertar()
	certo.append(j.pesca.fase == Pesca.Fase.VOA)
	certo.append(_ate(Pesca.Fase.BOIA, 1.0))
	var onde := j.pesca.ponto
	certo.append(Jogo.mundo.agua(Pesca.celula(onde)) == Mundo.FONTE and absf(onde.y - (Y - 1 + MalhaChunk.ALTURA_AGUA)) < 0.01)
	certo.append(_ate(Pesca.Fase.BELISCA) and _ate(Pesca.Fase.FISGOU))
	certo.append(j.pesca.beliscadas in range(1, 4))
	j.pesca.presa = &"peixe_traira"
	_apertar()
	certo.append(j.pesca.fase == Pesca.Fase.VOLTA and j.inventario.contar(&"peixe") == 0)
	_andar(1.0)
	certo.append(j.inventario.contar(&"peixe") == 2 and Jogo.progressao.feito("pescou") and Jogo.progressao.feito("pescou:peixe_traira"))
	certo.append(_avisos.any(func(a: String) -> bool: return a.begins_with("Traíra! +2 Peixe")))
	# e joga outra vez, sem precisar de mais nada
	_apertar()
	certo.append(j.pesca.fase == Pesca.Fase.VOA)
	# o raro é um item só dele
	_ate(Pesca.Fase.FISGOU)
	j.pesca.presa = &"peixe_lua"
	_apertar()
	_andar(1.0)
	certo.append(j.inventario.contar(&"peixe_lua") == 1 and _avisos.any(func(a: String) -> bool: return a.begins_with("Peixe raro: Peixe-lua")))
	_fechar()
	return _certo(certo)

func test_cedo_demais_e_tarde_demais() -> bool:
	await _abrir()
	var certo := []
	_apertar()
	_ate(Pesca.Fase.BELISCA)
	_apertar()
	_andar(1.0)
	certo.append(not j.pesca.ativo() and j.inventario.contar(&"peixe") == 0 and _avisos.any(func(a: String) -> bool: return a.begins_with("Cedo demais")))
	await _de_novo()
	_apertar()
	_ate(Pesca.Fase.FISGOU)
	_andar(Pesca.janela() + 0.1)  # não puxou: a boia volta e outro pode vir
	certo.append(j.pesca.fase == Pesca.Fase.BOIA and j.pesca.presa == &"" and _avisos.any(func(a: String) -> bool: return a.begins_with("Escapou")))
	certo.append(_ate(Pesca.Fase.FISGOU))
	await _de_novo()
	_apertar()
	_ate(Pesca.Fase.BOIA)
	_apertar()  # só recolher não é erro
	_andar(1.0)
	certo.append(not j.pesca.ativo() and _avisos.is_empty())
	# botão segurado o tempo todo não joga duas vezes nem puxa sozinho
	await _de_novo()
	Input.action_press("quebrar")
	_andar(1.0)
	certo.append(_ate(Pesca.Fase.FISGOU))
	_andar(0.5)
	certo.append(j.pesca.fase == Pesca.Fase.FISGOU)
	_fechar()
	return _certo(certo)

func test_onde_a_boia_cai() -> bool:
	await _abrir()
	var certo := []
	var alcanca := func() -> float: return Vector2(j.pesca.ponto.x - PE.x, j.pesca.ponto.z - PE.z).length()
	_apertar()
	var perto: float = alcanca.call()
	certo.append(perto > Pesca.PERTO and perto < Pesca.ALCANCE)
	await _de_novo()
	j.camera_rig._pitch = 0.35  # olhando por cima: vai o mais longe que dá
	j.camera_rig.seguir(j.corpo.position + Jogador.OLHOS, 1.0)
	_apertar()
	certo.append(j.pesca.ativo() and alcanca.call() > perto and alcanca.call() <= Pesca.ALCANCE + 0.1)
	await _de_novo()
	j.camera_rig._yaw = PI     # de costas pro lago
	j.camera_rig.seguir(j.corpo.position + Jogador.OLHOS, 1.0)
	_apertar()
	certo.append(not j.pesca.ativo() and _avisos.any(func(a: String) -> bool: return a.begins_with("Mire na água")))
	# com um muro no meio, a linha não atravessa
	await _de_novo()
	for x in range(116, 141):
		for y in 4:
			Jogo.mundo.definir_bloco(Vector3i(x, Y + y, 132), Mundo.Bloco.PEDRA)
	_apertar()
	certo.append(not j.pesca.ativo())
	_fechar()
	return _certo(certo, perto)

func test_o_que_recolhe_a_linha() -> bool:
	await _abrir()
	var certo := []
	for caso: String in ["trocou", "apanhou", "longe", "secou", "pausou"]:
		await _de_novo()
		_apertar()
		certo.append(_ate(Pesca.Fase.BOIA, 1.0))
		match caso:
			"trocou":
				j.selecionar(1)
			"apanhou":
				j.receber({"dano": 5.0}, j.corpo.position + Vector3.BACK)
			"longe":
				j._pular_pra(PE + Vector3(0, 0, 40))
			"secou":
				Jogo.mundo.definir_bloco(Pesca.celula(j.pesca.ponto), Mundo.Bloco.TERRA)
			"pausou":
				Jogo.pausado = true
		_andar(1.0)
		certo.append(not j.pesca.ativo())
		Jogo.mundo.definir_bloco(Pesca.celula(j.pesca.ponto), Mundo.Bloco.AGUA)
	# o que já vinha voando é dele, mesmo trocando de item; mochila cheia, cai no pé
	await _de_novo()
	_apertar()
	_ate(Pesca.Fase.FISGOU)
	j.pesca.presa = &"peixe_baiacu"
	_apertar()
	for i in range(2, Inventario.TAMANHO):
		j.inventario.slots[i] = {"id": &"machado1", "n": 1}
	j.selecionar(1)
	_andar(DT * 2)
	certo.append(not j.pesca.ativo() and Jogo.drops.lista().any(func(d: Drop) -> bool: return d.id == &"peixe" and d.n == 2))
	_fechar()
	return _certo(certo)

func test_quem_pede_tem_que_estar_com_a_vara() -> bool:
	await _abrir()
	var pedido := {"tipo": &"pescar", "item": &"vara_pesca", "quem": j, "onde": PE + Vector3(0, 0, -8), "presa": &"peixe_sardinha"}
	var ok := func(_x: Dictionary) -> String: return ""
	var certo := [Pedidos.aplicar(pedido, ok) == ""]
	for muda: Dictionary in [{"onde": PE + Vector3(0, 0, -40)}, {"presa": &"lingote_ferro"}, {"onde": null}, {"item": &"machado1"}]:
		certo.append(Pedidos.aplicar(pedido.merged(muda, true), ok) != "")
	_fechar()
	return _certo(certo)

# Na praia da ilha de casa, de pé na areia, em ilha nenhuma falta onde pescar.
func test_da_pra_pescar_na_praia_de_casa() -> bool:
	var ruins := []
	for semente in 8:
		var qual := semente * 911 + 5
		var t := Terreno.da(qual)
		var m := Mundo.new()
		m.iniciar(Gerador.gerar(qual), t.rio, t.bioma, t.topo)
		var praias := 0
		for lado: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			for d in range(80, 126):
				var c := Vector2i(Mundo.MEIO, Mundo.MEIO) + lado * d
				if t.bioma[c.x + c.y * Mundo.TAM.x] == Terreno.Bioma.MAR:
					var agua := Vector3i(c.x, Mundo.NIVEL_AGUA, c.y) + Vector3i(lado.x, 0, lado.y) * 4
					praias += int(Peixes.lugar(m, agua) == "mar")
					break
		if praias < 3:
			ruins.append([qual, praias])
		m.free()
	return _certo([ruins.is_empty()], ruins)
