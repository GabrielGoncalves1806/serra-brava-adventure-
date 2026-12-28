extends Node3D
class_name Principal
# Monta a partida inteira por código.

# cor do horizonte (e da neblina) e do alto do céu
const CEU := Color("#9fc9d8")
const CEU_ALTO := Color("#4a8fc4")
const CEU_NOITE := Color("#17223c")
const CEU_NOITE_ALTO := Color("#070b18")
const BRASA := Color("#ff9550")
const RESPIRA_MS := 30  # montando em passos, o mais que se segue sem deixar a tela se desenhar, se der pra parar
const JUNTAS := 6        # quantas tintas por quadro, onde o aparelho já guardou o preparo delas
const RAPIDO_MS := 90    # quadro mais comprido que isto: teve preparo, e volta a ir uma por vez
const SOL_BAIXO := 0.1  # altura do sol, em radianos, ao nascer e ao se pôr

var visao: VisaoMundo
var objetos: Objetos
var jogador: Jogador
var barra: Barra
var toque: Toque  # só no celular
var relva: Relva
var desempenho: Desempenho
var mochila: Mochila
var tela_maquina: TelaMaquina
var tela_quadro: TelaQuadro
var tela_portal: TelaPortal
var tela_diario: TelaDiario
var tela_mapa: TelaMapa
var fachos: Fachos
var nuvens: Nuvens
var ao_longe: Horizonte
var pausa: Pausa
var _sol: DirectionalLight3D
var _ambiente: Environment
var _ceu := ShaderMaterial.new()
var _clima := Clima.new()
var _vista := INF  # a neblina fecha no máximo aqui
var _sombra_embaixo := false  # nas opções, a sombra do sol só debaixo da terra
var _no_fundo := false  # ver _esconder_a_mata
var _aos_poucos := false  # tem alguém olhando a tela de carregar: ver _parte
var _conta_dela := -1     # a tarefa que está rodando fora da linha principal
var _desenhou := 0        # ms
var _cabe := 1.0          # quanto da barra é de montar: na primeira vez, o preparo dos efeitos leva a outra metade
var _calados: Array[Node] = []
var _opengl := RenderingServer.get_current_rendering_method() == "gl_compatibility"

# Sem a tela de carregar, isto roda inteiro na hora: `_parte` e `_fora` só esperam quando ela está na frente.
func _ready() -> void:
	_aos_poucos = Carregando.atual != null
	Opcoes.carregar()
	Estilo.aplicar()
	_luz()
	if Jogo.semente == 0:
		Jogo.semente = Salvar.semente_salva()
	if Jogo.semente == 0:
		Jogo.semente = 12345 if DisplayServer.get_name() == "headless" else randi_range(1, 99999)
	if _aos_poucos:
		_cabe = 0.55 if Carregando.primeira_vez() else 1.0
		Jogo.pausar(true)
		get_viewport().disable_3d = true
	await _parte("terreno", 0.0, 0.3)
	Jogo.arquipelago = Arquipelago.new()
	Jogo.arquipelago.adiantar(Jogo.semente)
	var semente := Jogo.semente
	await _fora(func() -> void: Gerador.gerar(semente))  # fica guardado pra quem pedir
	await _parte("terreno", 0.22, 0.3)
	visao = VisaoMundo.new()
	visao.montar(Jogo.semente, false)  # perto primeiro; o resto chega jogando
	add_child(visao)
	Jogo.mundo = visao.mundo
	Pintura.usar(Qualidade.agora()["pintura_leve"], visao.material_agua())  # antes de alguém copiar uma tinta: a cópia ficaria com a do PC
	var agua := Agua.new()  # depois do mundo: o save dela conta com o dele
	agua.montar(visao.mundo)
	add_child(agua)
	await _parte("mata", 0.3, 0.42)
	objetos = Objetos.new()
	Jogo.objetos = objetos
	objetos.montar(visao.mundo, Jogo.semente, false)
	add_child(objetos)
	await _parte("mata", 0.34, 0.42)
	Jogo.pomar = objetos.pomar
	var grutas := Grutas.new()
	grutas.montar(visao.mundo, Jogo.semente, objetos._originais, false)
	add_child(grutas)
	relva = Relva.new()  # depois dos objetos: não nasce mato embaixo deles
	relva.montar(visao.mundo, Jogo.semente, false)
	add_child(relva)
	await _parte("bichos", 0.42, 0.5)
	Jogo.drops = Drops.new()
	add_child(Jogo.drops)
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(visao.mundo)
	add_child(Jogo.construcao)
	Jogo.fabrica = Fabrica.new()  # depois da construção: o save dela fala das que já voltaram
	Jogo.fabrica.montar(Jogo.construcao)
	add_child(Jogo.fabrica)
	Jogo.portais = Portais.new()  # depois da fábrica: é ela que põe nome e destino dentro deles
	Jogo.portais.montar(Jogo.construcao)
	add_child(Jogo.portais)
	var lago := Lago.new()
	lago.montar(visao.mundo, agua, Jogo.construcao, Jogo.fabrica)
	lago.material = visao.material_agua()
	add_child(lago)
	jogador = Jogador.new()
	jogador.montar(visao.mundo)
	add_child(jogador)
	Jogo.jogador = jogador
	Jogo.pessoas.append(jogador)
	Jogo.inventario = jogador.inventario
	Jogo.visitantes = Visitantes.new()
	add_child(Jogo.visitantes)
	add_child(Faro.new(jogador))
	Jogo.fauna = Fauna.new()
	Jogo.fauna.montar(visao.mundo, objetos)
	add_child(Jogo.fauna)
	Jogo.bichinhos = Bichinhos.new()
	Jogo.bichinhos.montar(visao.mundo)
	add_child(Jogo.bichinhos)
	Jogo.flechas = Flechas.new()
	Jogo.flechas.montar(visao.mundo)
	add_child(Jogo.flechas)
	Jogo.covil = Covil.new()  # depois da construção: o save dele olha o que já foi erguido
	Jogo.covil.montar(visao.mundo, objetos)
	add_child(Jogo.covil)
	Jogo.tocas = Tocas.new()
	Jogo.tocas.montar(visao.mundo, objetos)
	add_child(Jogo.tocas)
	Jogo.masmorras = Masmorras.new()
	Jogo.masmorras.montar(visao.mundo)
	add_child(Jogo.masmorras)
	Jogo.ravinas = Ravinas.new()
	Jogo.ravinas.montar(visao.mundo, objetos, grutas, visao.material_agua())
	add_child(Jogo.ravinas)
	Jogo.redutos = Redutos.new()  # depois das dungeons e do covil: fica longe deles
	Jogo.redutos.montar(visao.mundo, objetos)
	add_child(Jogo.redutos)
	Jogo.barcos = Barcos.new()  # depois do jogador: o save dele diz quem está dentro
	Jogo.barcos.montar(visao.mundo)
	add_child(Jogo.barcos)
	Jogo.caidos = Caidos.new()
	Jogo.caidos.montar(visao.mundo)
	add_child(Jogo.caidos)
	Jogo.mapa = Mapa.new()
	Jogo.mapa.montar(visao.mundo, objetos, Jogo.construcao)
	add_child(Jogo.mapa)
	await _parte("bichos", 0.46, 0.5)
	Jogo.arquipelago.montar(visao, objetos, Jogo.semente)
	add_child(Jogo.arquipelago)
	Jogo.arquipelago.chegou.connect(grutas.somar)
	Jogo.arquipelago.chegou.connect(func(ilha: Ilha) -> void: relva.somar(ilha.trecho))
	Jogo.arquipelago.chegou.connect(Jogo.tocas.somar)
	Jogo.arquipelago.chegou.connect(Jogo.masmorras.somar)
	Jogo.arquipelago.chegou.connect(Jogo.ravinas.somar)
	Jogo.sono = Sono.new()
	add_child(Jogo.sono)
	ao_longe = Horizonte.new()
	ao_longe.montar(Jogo.semente)
	add_child(ao_longe)
	nuvens = Nuvens.new()
	ao_longe.add_child(nuvens)
	Jogo.progressao = Progressao.new()  # por último entre quem salva: deduz pelo que os outros carregaram
	add_child(Jogo.progressao)
	add_child(Pegadas.new())
	Jogo.descobertas = Descobertas.new()
	add_child(Jogo.descobertas)  # depois da jornada: na partida antiga, é ela que diz o que já aparecia
	await _parte("partida", 0.5, 0.6)
	fachos = Fachos.new()
	add_child(fachos)
	barra = Barra.new()
	barra.montar(jogador)
	barra.add_child(ChavesNaTela.new(jogador))
	add_child(barra)
	if Toque.usando:
		toque = Toque.new()
		toque.montar(barra)
		add_child(toque)
	pausa = Pausa.new()
	add_child(pausa)
	await _parte("partida", 0.52, 0.6)
	mochila = Mochila.new()  # depois da pausa: recebe o Esc primeiro
	mochila.montar(jogador)
	add_child(mochila)
	tela_maquina = TelaMaquina.new()
	tela_maquina.montar(jogador)
	add_child(tela_maquina)
	tela_quadro = TelaQuadro.new()
	tela_quadro.montar(jogador)
	add_child(tela_quadro)
	tela_portal = TelaPortal.new()
	tela_portal.montar(jogador)
	add_child(tela_portal)
	tela_diario = TelaDiario.new()  # depois da mochila: aberta por cima dela, recebe o Esc primeiro
	add_child(tela_diario)
	tela_mapa = TelaMapa.new()
	tela_mapa.montar(jogador)
	add_child(tela_mapa)
	mochila.quer_mapa.connect(tela_mapa.abrir)
	await _parte("partida", 0.55, 0.6)
	add_child(Relogio.new())
	add_child(_clima)
	add_child(Sons.new())
	add_child(Musica.new())
	desempenho = Desempenho.new()
	desempenho.montar(self)
	add_child(desempenho)
	desenhar_com(Qualidade.agora())
	Eventos.qualidade_mudou.connect(func() -> void: desenhar_com(Qualidade.agora()))
	add_child(Cortina.new())  # depois das telas e do toque: dormindo, segura o que se aperta
	Jogo.travessia = Travessia.new()
	Jogo.travessia.montar(self)
	add_child(Jogo.travessia)
	add_child(Controle.new())  # por último: recebe o botão antes de todo mundo
	while _aos_poucos and not Jogo.arquipelago.levantou():  # as ilhas em que esta partida tem alguma coisa
		await _quadro()
	await _parte("partida", 0.57, 0.6)
	if not Jogo.mando:
		Visita.so_mostrar(self)
		Junto.acabou.connect(_perdi_a_ilha)
		if Junto.recado != "":  # caiu entre a ilha chegar e a cena abrir
			_perdi_a_ilha("")
	var nova := not (await Salvar.carregar_em_passos(_fora, _parte.bind("partida", 0.57, 0.6)))
	if nova:
		_encher_baus()
	await _parte("lugares", 0.6, 0.85)
	await Berco.nascer(_fora)
	await _parte("lugares", 0.72, 0.85)
	await Jogo.ravinas.nascer(nova, _fora)  # depois das dungeons: elas escolhem primeiro
	Jogo.arquipelago.aberta = Jogo.mando  # visitando, dungeon e baú de ilha nova são os que quem hospeda pôs
	await _parte("chao", 0.85, 0.9)
	visao.terminar_perto()  # a partida pode ter sido salva longe do começo
	objetos.terminar_perto()
	if _aos_poucos:
		await encher_em_volta()
	if _aos_poucos:
		await _abrir_a_cortina()
	elif Aquecimento.precisa():
		jogador.camera_rig.camera.add_child(Aquecimento.new())
	Salvar.automatico = DisplayServer.get_name() != "headless"
	Junto.montei(self)
	add_child(GenteNaIlha.new())

# Começou esta parte: diz à tela e deixa ela se desenhar. Se acabou de se desenhar, segue: no PC a maioria dos passos leva menos que um quadro.
func _parte(qual: String, de: float, ate: float) -> void:
	if not _aos_poucos:
		return
	Carregando.atual.parte(qual, de * _cabe, ate * _cabe)
	if Time.get_ticks_msec() - _desenhou >= RESPIRA_MS:
		await _quadro()

# Um quadro só dela: a árvore está pausada, e quem roda mesmo na pausa (telas, música, mapa) fica quieto até a partida estar inteira.
func _quadro() -> void:
	_calar(self)
	await get_tree().process_frame
	_desenhou = Time.get_ticks_msec()

func _calar(no: Node) -> void:
	for filho in no.get_children():
		if filho.process_mode == Node.PROCESS_MODE_ALWAYS:
			filho.process_mode = Node.PROCESS_MODE_DISABLED
			_calados.append(filho)
		_calar(filho)

# Conta que não mexe em nó nenhum: roda em outra linha, e a tela continua andando. Devolve o que ela devolver.
func _fora(conta: Callable) -> Variant:
	if not _aos_poucos:
		return conta.call()
	var deu := []
	_conta_dela = WorkerThreadPool.add_task(func() -> void: deu.append(conta.call()), true)
	await _quadro()
	while not WorkerThreadPool.is_task_completed(_conta_dela):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(_conta_dela)
	_conta_dela = -1
	return deu[0]

# Chão, árvore, mato, enfeite de caverna e mapa até onde a vista alcança: sem isto o morro da frente brotava com a pessoa já jogando.
func encher_em_volta() -> void:
	var quem := quem_monta()
	for no in quem:
		no._process(0.0)
	while not quem.all(func(no: Node) -> bool: return no.montado()):
		for no in quem:
			no._process(0.0)
		await _parte("chao", 0.85, 0.9)

# Quem se monta em volta de quem joga, e diz quando acabou.
func quem_monta() -> Array[Node]:
	var quem: Array[Node] = [visao, objetos, relva, Jogo.mapa]
	quem.append_array(get_children().filter(func(n: Node) -> bool: return n is Grutas))
	return quem

# Quem joga foi parar longe de uma vez: a câmera, o ar e a luz já são de lá.
func mudou_de_lugar() -> void:
	jogador.camera_rig.seguir(jogador.corpo.position + Jogador.OLHOS, 1.0)
	_clima.chegar()
	_process(0.0)

# Está tudo de pé. No OpenGL o motor prepara cada desenho na primeira vez que ele aparece, e o quadro espera: então, ainda atrás da tela, o mundo aparece por partes, e depois os efeitos, um por quadro. Aí começa tudo junto.
func _abrir_a_cortina() -> void:
	jogador.camera_rig.seguir(jogador.corpo.position + Jogador.OLHOS, 1.0)
	_clima.passar(0.0)  # a primeira vez já põe o ar do lugar
	_process(0.0)
	Carregando.atual.parte("efeitos", 0.9 * _cabe, 1.0)
	if Aquecimento.precisa():
		await _preparar_os_desenhos()
	else:
		get_viewport().disable_3d = false
		await _quadro()
		await _quadro()
	for no in _calados:
		if is_instance_valid(no):
			no.process_mode = Node.PROCESS_MODE_ALWAYS
	_calados.clear()
	_aos_poucos = false
	Jogo.pausar(false)
	Carregando.atual.fechar()

func _preparar_os_desenhos() -> void:
	var preparo := Aquecimento.new()
	preparo.aos_poucos = true
	var grupos := preparo.colher_do_mundo(self)
	var some := func(quais: Array, sim: bool) -> void:
		for no: GeometryInstance3D in quais:
			no.visible = sim
	for quais: Array in grupos:
		some.call(quais, false)
	get_viewport().disable_3d = false
	await _quadro()  # só o céu
	jogador.camera_rig.camera.add_child(preparo)
	var mostrar := range(preparo.quantas()).map(func(k: int) -> Callable: return preparo.mostrar.bind(k))
	mostrar.append_array(grupos.map(func(quais: Array) -> Callable: return some.bind(quais, true)))
	var de_cada_vez := 1
	var rapidos := 0
	var feitos := 0
	while feitos < mostrar.size():
		var agora := mini(feitos + de_cada_vez, mostrar.size())
		for k in range(feitos, agora):
			mostrar[k].call()
		feitos = agora
		var comeco := Time.get_ticks_msec()
		await _quadro()
		rapidos = rapidos + 1 if Time.get_ticks_msec() - comeco < RAPIDO_MS else 0
		de_cada_vez = 1 if rapidos < 3 else mini(de_cada_vez * 2, JUNTAS)
		Carregando.atual.parte("efeitos", lerpf(0.9 * _cabe, 1.0, float(feitos) / mostrar.size()), lerpf(0.9 * _cabe, 1.0, minf(1.0, float(feitos + 1) / mostrar.size())))
	preparo.queue_free()
	Carregando.preparou()

# Visitando, e a conexão acabou: o menu diz por quê (Junto.recado).
func _perdi_a_ilha(_motivo: String) -> void:
	if Carregando.atual != null:
		Carregando.atual.queue_free()
	Jogo.pausar(false)
	get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")

# Os baús das ruínas, só quando a ilha é nova: depois disso eles estão no save, como o jogador deixou.
func _encher_baus() -> void:
	for b: Dictionary in Terreno.da(Jogo.semente).ruinas.baus:
		Jogo.construcao.achado(&"bau", b["pos"], b["giro"])
		var bau: Bau = Jogo.fabrica.peca(Jogo.construcao.em(b["pos"]))
		for id: String in b["tem"]:
			bau.inserir(StringName(id), b["tem"][id])

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_save"):
		if not Jogo.mando:
			Eventos.aviso.emit("Esta ilha é do seu amigo: quem salva é ele")
		elif Salvar.salvar() == OK:
			Eventos.aviso.emit("Jogo salvo")
	elif event.is_action_pressed("ui_load") and Jogo.mando and not Jogo.em_rede:  # com gente na ilha, voltar no tempo deixaria cada um num mundo
		Eventos.aviso.emit("Jogo carregado" if Salvar.carregar() else "Não tem save pra carregar")

# q: um dos Qualidade.NIVEIS
func desenhar_com(q: Dictionary) -> void:
	_vista = q["vista"]
	get_viewport().scaling_3d_scale = q["escala"]
	_ambiente.ssao_enabled = q["canto"]
	_ambiente.glow_enabled = q["brilho"]
	_sombra_embaixo = q.get("sombra_so_embaixo", false)
	_sol.shadow_enabled = q["sombra"] > 0
	_sombra_de_caverna()
	_sol.directional_shadow_mode = q["divisoes"]
	_sol.directional_shadow_max_distance = q["sombra"]
	jogador.camera_rig.camera.far = minf(CameraRig.LONGE, _vista + 6.0)
	Fogo.mudar_sombra(q["tocha"])
	visao.ver_ate(_vista)
	objetos.montar_ate(_vista)
	objetos.ver_ate(q["miudo"], q["fundo"])
	relva.ver_ate(q["relva"], q["mato"])
	objetos.bosque.mudar_detalhe(q["pintura_leve"])
	Pintura.usar(q["pintura_leve"], visao.material_agua())

# Sombra do sol desligada: volta enquanto houver rocha em cima de quem joga, senão o sol acende a caverna rasa.
func _sombra_de_caverna() -> void:
	if _sombra_embaixo:
		_sol.shadow_enabled = Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) > 0.0

func _exit_tree() -> void:
	if _conta_dela != -1:  # fecharam no meio
		WorkerThreadPool.wait_for_task_completion(_conta_dela)
		_conta_dela = -1
	get_viewport().disable_3d = false
	get_viewport().scaling_3d_scale = 1.0
	Salvar.automatico = false
	Jogo.pessoas.clear()
	Jogo.jogador = null
	Jogo.fauna = null
	Jogo.bichinhos = null
	Jogo.flechas = null
	Jogo.covil = null
	Jogo.redutos = null
	Jogo.tocas = null
	Jogo.masmorras = null
	Jogo.ravinas = null
	Jogo.barcos = null
	Jogo.caidos = null
	Jogo.arquipelago = null
	Jogo.sono = null
	Jogo.visitantes = null
	Jogo.objetos = null
	Jogo.travessia = null
	Jogo.portais = null
	Jogo.fabrica = null
	Jogo.progressao = null
	Jogo.descobertas = null
	Jogo.mapa = null
	Jogo.pomar = null
	Jogo.pausar(false)
	Junto.corpos.descer()
	Junto.sair()  # a ilha aberta fecha com a partida, e quem visita vai embora
	Salvar.acabar_visita()  # a ilha saiu da cena: se era a de um amigo, volta a valer a minha

func _luz() -> void:
	_sol = DirectionalLight3D.new()
	_sol.shadow_enabled = true
	_sol.shadow_caster_mask &= ~Mundo.SEM_SOL
	if _opengl:  # lá, quem faz sombra de mais longe que isto some, e com 20 (o normal) o sol baixo entrava na caverna
		_sol.directional_shadow_pancake_size = 100.0
	_sol.directional_shadow_max_distance = 70.0
	add_child(_sol)
	_ambiente = Environment.new()
	_ceu.shader = load("res://scripts/nucleo/ceu.gdshader")
	_ambiente.background_mode = Environment.BG_SKY
	_ambiente.sky = Sky.new()
	_ambiente.sky.sky_material = _ceu
	_ambiente.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ssao_enabled = true
	_ambiente.ssao_radius = 0.9
	_ambiente.ssao_intensity = 1.8
	_ambiente.ssao_light_affect = 0.2
	_ambiente.glow_enabled = true
	_ambiente.glow_intensity = 0.5
	_ambiente.glow_hdr_threshold = 1.1
	_ambiente.fog_enabled = true
	_ambiente.fog_mode = Environment.FOG_MODE_DEPTH
	_ambiente.fog_depth_begin = 50.0
	_ambiente.fog_depth_end = 140.0
	_ambiente.fog_sky_affect = 0.0  # o céu já nasce da cor da neblina no horizonte
	var no := WorldEnvironment.new()
	no.environment = _ambiente
	add_child(no)

# Lá no fundo da árvore e da geleira, a mata, o mato, o horizonte e a neve que cai não se veem: ver Masmorras.no_fundo.
func _esconder_a_mata() -> void:
	var fundo := Jogo.masmorras.no_fundo()
	if fundo != _no_fundo:
		_no_fundo = fundo
		for no: Node3D in [objetos, relva, ao_longe, _clima]:
			no.visible = not fundo

func _process(_dt: float) -> void:
	_esconder_a_mata()
	var dia: float = Dados.const_("dia_segundos")
	var f := fmod(Jogo.tempo, dia) / dia  # 0 = manhã, 0.65 = anoitece, 1 = manhã de novo
	var claro := 1.0 - smoothstep(0.60, 0.68, f) + smoothstep(0.94, 0.99, f)
	var giro := f / 0.65 if f < 0.65 else (1.0 if f < 0.8 else 0.0)
	var poente := 1.0 - smoothstep(0.01, 0.10, f) + smoothstep(0.93, 0.97, f) + smoothstep(0.50, 0.61, f) * (1.0 - smoothstep(0.64, 0.70, f))
	# o caminho do sol é meio deitado, pra sempre ter sombra e parede iluminada
	_sol.basis = Basis(Vector3.UP, -0.6) * Basis(Vector3.BACK, 0.5) * Basis(Vector3.RIGHT, -lerpf(SOL_BAIXO, PI - SOL_BAIXO, giro))
	_sombra_de_caverna()
	_sol.light_cull_mask = 1 if Jogo.mundo.camada(jogador.corpo.position + Vector3.UP) == Mundo.SEM_SOL else 1 | MaoDePerto.CAMADA
	_sol.light_color = Color("#fff1d6").lerp(Color("#ffb476"), poente)
	_sol.light_energy = lerpf(0.05, 0.95 + 0.25 * poente, claro) * _clima.sol
	_sol.light_specular = 0.5 * claro  # senão o sol escondido brilha no mar a noite toda
	_ambiente.ambient_light_color = Color("#8ea6dc").lerp(Color("#cfe3ee").lerp(Color("#ecd3c6"), poente * 0.6), claro)
	_ambiente.ambient_light_energy = lerpf(0.26, 0.6, claro) * _clima.ambiente
	if _opengl:  # lá as luzes se somam em sRGB: as mesmas forças estourariam no sol e apagariam na sombra
		var sombra := pow(_ambiente.ambient_light_energy, 1.0 / 2.2)
		_sol.light_energy = pow(_ambiente.ambient_light_energy + _sol.light_energy, 1.0 / 2.2) - sombra
		_ambiente.ambient_light_energy = sombra
	var horizonte := CEU_NOITE.lerp(CEU, claro)
	# mistura em cor linear, igual o shader do céu faz; senão a neblina fica cinza no fim do entardecer
	var da_hora := horizonte.srgb_to_linear().lerp(BRASA.srgb_to_linear(), poente * 0.6).linear_to_srgb()
	_ambiente.fog_light_color = _clima.neblina(da_hora, claro)
	_ambiente.fog_depth_begin = minf(_clima.nevoa_de, _vista * 0.45)
	_ambiente.fog_depth_end = minf(_clima.nevoa_ate, _vista)
	_ambiente.fog_density = Horizonte.fecha(_vista, _clima.nevoa_ate)
	_ceu.set_shader_parameter("horizonte", _clima.neblina(horizonte, claro, true))
	_ceu.set_shader_parameter("neblina", _ambiente.fog_light_color)
	_ceu.set_shader_parameter("alto", CEU_NOITE_ALTO.lerp(CEU_ALTO, claro))
	_ceu.set_shader_parameter("brasa", BRASA)
	_ceu.set_shader_parameter("sol", _sol.basis.z)
	_ceu.set_shader_parameter("poente", poente)
	_ceu.set_shader_parameter("noite", 1.0 - claro)
	MalhaChunk.material_chao().set_shader_parameter("dia", claro * _clima.sol)  # a lisa não tem neve
	var camera := jogador.camera_rig.camera
	ao_longe.mostrar(_ambiente.fog_light_color, claro, _ambiente.fog_depth_end, camera.far, camera.global_position, _ambiente.fog_density)
	nuvens.mostrar(_ambiente.fog_light_color, claro, poente, _sol.basis.z, _clima.nevoa_ate, camera.far, camera.global_position)
