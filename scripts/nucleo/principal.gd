extends Node3D
class_name Principal
# Monta a partida inteira por código.

const CEU := Color("#9fc9d8")

var visao: VisaoMundo
var objetos: Objetos
var jogador: Jogador
var barra: Barra
var mochila: Mochila
var pausa: Pausa

func _ready() -> void:
	_luz()
	if Jogo.semente == 0:
		Jogo.semente = Salvar.semente_salva()
	if Jogo.semente == 0:
		Jogo.semente = 12345 if DisplayServer.get_name() == "headless" else randi_range(1, 99999)
	visao = VisaoMundo.new()
	visao.montar(Jogo.semente)
	add_child(visao)
	Jogo.mundo = visao.mundo
	objetos = Objetos.new()
	objetos.montar(visao.mundo, Jogo.semente)
	add_child(objetos)
	Jogo.drops = Drops.new()
	add_child(Jogo.drops)
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(visao.mundo)
	add_child(Jogo.construcao)
	jogador = Jogador.new()
	jogador.montar(visao.mundo)
	add_child(jogador)
	Jogo.jogador = jogador
	Jogo.inventario = jogador.inventario
	barra = Barra.new()
	barra.montar(jogador)
	add_child(barra)
	pausa = Pausa.new()
	add_child(pausa)
	mochila = Mochila.new()  # depois da pausa: recebe o Esc primeiro
	mochila.montar(jogador)
	add_child(mochila)
	Salvar.carregar()
	Salvar.automatico = DisplayServer.get_name() != "headless"

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_save"):
		if Salvar.salvar() == OK:
			Eventos.aviso.emit("Jogo salvo")
	elif event.is_action_pressed("ui_load"):
		Eventos.aviso.emit("Jogo carregado" if Salvar.carregar() else "Não tem save pra carregar")

func _exit_tree() -> void:
	Salvar.automatico = false
	Jogo.jogador = null
	Jogo.pausar(false)

func _luz() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.95, -0.6, 0)
	sol.light_color = Color("#fff1d6")
	sol.light_energy = 0.95
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 70.0
	add_child(sol)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = CEU
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("#cfe3ee")
	ambiente.ambient_light_energy = 0.55
	ambiente.fog_enabled = true
	ambiente.fog_mode = Environment.FOG_MODE_DEPTH
	ambiente.fog_light_color = CEU
	ambiente.fog_depth_begin = 50.0
	ambiente.fog_depth_end = 140.0
	ambiente.fog_sky_affect = 1.0
	var no := WorldEnvironment.new()
	no.environment = ambiente
	add_child(no)
