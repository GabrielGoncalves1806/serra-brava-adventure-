extends RefCounted
# A gruazinha de verdade (tarefa A19): posta, aberta e ligada como quem joga faz; e o que se vê nela.

const Campo := preload("res://tests/campo_da_farm.gd")
const C := Vector3i(5, 0, 5)
const FRENTE := Vector3i(5, 0, 6)

var campo: Campo
var f: Fabrica
var e: Estrutura
var k: Colocador
var vivo: ColocadorVivo
var tela: TelaMaquina

func _abrir(ligada := true) -> void:
	campo = Campo.new()
	await campo.abrir()
	campo.p.jogador._pular_pra(Vector3(Campo.Q + Vector3i(8, 0, 3)) + Vector3(0.5, 0, 0.5))
	campo.p.jogador.set_physics_process(false)
	f = Jogo.fabrica
	f.set_physics_process(false)
	Jogo.drops.process_mode = Node.PROCESS_MODE_DISABLED
	e = campo.construir(&"colocador", C)
	k = f.peca(e)
	vivo = e.find_children("*", "ColocadorVivo", true, false)[0]
	tela = campo.p.tela_maquina
	var cam := Camera3D.new()  # o desenho só anda à vista de alguém
	campo.p.add_child(cam)
	cam.look_at_from_position(e.position + Vector3(4, 2, 5), e.position)
	cam.make_current()
	if ligada:
		var g := campo.construir(&"gerador", Vector3i(10, 0, 5))
		(f.peca(g) as Maquina).entrada[&"madeira"] = 1000
		f.ligar(g, e)
	f.passo(0.0)

func _fechar() -> void:
	if tela.visible:
		tela.fechar()
	campo.fechar()

# A conta e o desenho juntos, um quadro de cada vez.
func _andar(segundos: float) -> void:
	for i in roundi(segundos * 60):
		f.passo(1.0 / 60.0)
		vivo._process(1.0 / 60.0)

# Até onde, na direção da frente, vai o que se vê dela.
func _avanca() -> float:
	var ate := -INF
	for m: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.is_visible_in_tree():
			ate = maxf(ate, (m.global_transform * m.mesh.get_aabb()).end.z)
	return ate - Vector3(Campo.Q + C).z

func test_enche_pela_tela_e_planta() -> bool:
	await _abrir()
	var inv := campo.p.jogador.inventario
	inv.slots[0] = {"id": &"muda_arvore", "n": 6}
	e.interagir(campo.p.jogador)
	var certo := [tela.visible and tela.dentro.size() == 4]
	tela.mochila[0].clicado.emit(false, true)
	certo.append(k.conteudo() == {&"muda_arvore": 6} and inv.contar(&"muda_arvore") == 0)
	tela.fechar()
	_andar(3.0)
	certo.append(Jogo.pomar.em(Campo.Q + FRENTE) != null and k.conteudo() == {&"muda_arvore": 5})
	certo.append(Jogo.progressao.feito("replantou_sozinho"))
	_fechar()
	return Campo.certo(certo)

func test_sem_energia_nao_anda_e_a_lanterna_fica_apagada() -> bool:
	await _abrir(false)
	k.inserir(&"terra", 3)
	_andar(4.0)
	var certo := [k.conteudo() == {&"terra": 3}, not vivo.luz.visible, f.motivo(e).contains("energia")]
	_fechar()
	await _abrir()
	_andar(0.2)
	certo.append(vivo.luz.visible and not k.trabalhando)  # acende mesmo sem ter o que pôr
	_fechar()
	return Campo.certo(certo)

func test_parada_nao_passa_da_propria_celula() -> bool:
	await _abrir()
	campo.objeto("arvore", FRENTE)
	k.inserir(&"muda_arvore", 8)
	k.inserir(&"tijolo_pedra", 8)
	_andar(3.0)
	var parada := _avanca()
	(campo.m.ocupados[Campo.Q + FRENTE] as ObjetoMundo).arrancar()
	var mais := 0.0
	for i in 20:
		_andar(0.1)
		mais = maxf(mais, _avanca())
	_andar(4.0)
	var certo := [parada < 1.02, mais > 1.6, _avanca() < 1.02]
	if certo.has(false):
		print(parada, " ", mais, " ", _avanca())
	_fechar()
	return Campo.certo(certo)

func test_a_pinca_leva_a_da_vez_e_volta_vazia() -> bool:
	await _abrir()
	k.inserir(&"muda_arvore", 2)
	_andar(1.0)
	var certo := [k.trabalhando and vivo.coisa.visible and vivo.coisa.mesh == Modelos.item(&"muda_arvore")]
	_andar(0.7)
	certo.append(k.conteudo() == {&"muda_arvore": 1} and not vivo.coisa.visible)  # soltou
	_andar(3.0)
	certo.append(vivo.coisa.visible)  # e já pegou a outra
	_fechar()
	return Campo.certo(certo)

func test_o_caixote_mostra_o_que_tem() -> bool:
	await _abrir(false)
	var quantos := func() -> int: return vivo.estoque.filter(func(m: MeshInstance3D) -> bool: return m.visible).size()
	_andar(0.1)
	var certo := [quantos.call() == 0]
	k.inserir(&"muda_arvore", 1)
	_andar(0.5)
	certo.append(quantos.call() == 0 and vivo.coisa.visible)  # a única está na pinça
	k.inserir(&"muda_arvore", 3)
	_andar(0.1)
	var pouco: int = quantos.call()
	k.inserir(&"muda_arvore", 16)
	_andar(0.1)
	certo.append(pouco >= 1 and quantos.call() > pouco)
	k.tirar(&"muda_arvore", 20)
	k.inserir(&"tijolo_pedra", 9)
	_andar(0.1)
	certo.append(quantos.call() >= 1 and vivo.estoque.all(func(m: MeshInstance3D) -> bool: return not m.visible or m.mesh == Modelos.item(&"tijolo_pedra")))
	_fechar()
	return Campo.certo(certo)

func test_o_save_e_o_que_cai_quando_quebra() -> bool:
	await _abrir()
	k.inserir(&"semente_milho", 7)
	Jogo.construcao.carregar(JSON.parse_string(JSON.stringify(Jogo.construcao.salvar())))
	f.carregar({"pecas": [[Campo.Q.x + C.x, Campo.Q.y, Campo.Q.z + C.z, JSON.parse_string(JSON.stringify(k.salvar()))]]})
	var certo := [f.peca(Jogo.construcao.em(Campo.Q + C)).conteudo() == {&"semente_milho": 7}]
	Jogo.construcao.quebrar(Campo.Q + C)
	certo.append(campo.no_chao(&"semente_milho") == 7 and campo.no_chao(&"colocador") == 1)
	_fechar()
	return Campo.certo(certo)

func test_a_dica_ensina_a_frente_uma_vez() -> bool:
	campo = Campo.new()
	await campo.abrir()
	for passo: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + passo[0])
	var d: Dicas = campo.p.barra.find_children("*", "Dicas", true, false)[0]
	campo.p.jogador.inventario.slots[0] = {"id": &"colocador", "n": 1}
	campo.p.jogador.selecionar(0)
	var certo := [d._qual().contains("frente")]
	Jogo.construcao.colocar(&"colocador", Campo.Q + C, 0)
	certo.append(not d._qual().contains("frente"))
	campo.fechar()
	return Campo.certo(certo)
