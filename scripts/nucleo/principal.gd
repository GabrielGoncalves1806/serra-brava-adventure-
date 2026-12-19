extends Node3D
class_name Principal
# Monta a partida inteira por código.

const CEU := Color("#9fc9d8")
const CEU_NOITE := Color("#0d1526")

var visao: VisaoMundo
var objetos: Objetos
var jogador: Jogador
var barra: Barra
var mochila: Mochila
var pausa: Pausa
var _sol: DirectionalLight3D
var _ambiente: Environment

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
	_sol = DirectionalLight3D.new()
	_sol.rotation = Vector3(-0.95, -0.6, 0)
	_sol.light_color = Color("#fff1d6")
	_sol.light_energy = 0.95
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 70.0
	add_child(_sol)
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = CEU
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color("#cfe3ee")
	_ambiente.ambient_light_energy = 0.55
	_ambiente.fog_enabled = true
	_ambiente.fog_mode = Environment.FOG_MODE_DEPTH
	_ambiente.fog_light_color = CEU
	_ambiente.fog_depth_begin = 50.0
	_ambiente.fog_depth_end = 140.0
	_ambiente.fog_sky_affect = 1.0
	var no := WorldEnvironment.new()
	no.environment = _ambiente
	add_child(no)

func _process(_dt: float) -> void:
	var dia: float = Dados.const_("dia_segundos")
	var f := fmod(Jogo.tempo, dia) / dia  # 0 = manhã, 0.65 = anoitece, 1 = manhã de novo
	var claro := 1.0 - smoothstep(0.60, 0.68, f) + smoothstep(0.94, 0.99, f)
	var giro := f / 0.65 if f < 0.65 else (1.0 if f < 0.8 else 0.0)
	_sol.rotation.x = lerpf(-0.5, -2.6, giro)
	_sol.light_energy = lerpf(0.05, 0.95, claro)
	_ambiente.ambient_light_energy = lerpf(0.2, 0.55, claro)
	_ambiente.background_color = CEU_NOITE.lerp(CEU, claro)
	_ambiente.fog_light_color = _ambiente.background_color
