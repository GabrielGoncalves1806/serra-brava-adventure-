extends Control
class_name Minimapa
# O mapa no canto da tela, redondo. No PC quem põe na tela é a Barra; no celular é o Toque, e ele vira também botão.

const METROS := 84.0        # quantos cabem de lado a lado
const LADO := 176.0         # no PC
const ARO := 7.0
const OLHA_A_CADA := 0.4
const ENTERRADO := Color(0.42, 0.40, 0.46)

var jogador: Jogador
var apertado := false       # é um botão do Toque, como os outros
var _folha := DesenhoMapa.new()
var _por_cima := Control.new()
var _embaixo := false       # dentro da caverna
var _olhar_em := 0.0
var _antes := []

func _init(dono: Jogador) -> void:
	jogador = dono
	size = Vector2(LADO, LADO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_folha.clip_contents = false  # o círculo já corta
	_folha.material = ShaderMaterial.new()
	_folha.material.shader = load("res://scripts/ui/redondo.gdshader")
	_por_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_cima.draw.connect(_enfeitar)
	for c: Control in [_folha, _por_cima]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)

func na_tela(lugar: Vector2) -> Vector2:
	return size / 2.0 + (lugar - _aqui()) * size.x / METROS

func _aqui() -> Vector2:
	return Vector2(jogador.corpo.position.x, jogador.corpo.position.z)

# Pra onde ele olha, com o norte em cima. Na visão de cima a câmera não diz: vale o boneco.
func olhar() -> Vector2:
	var frente := jogador.boneco.basis.z if jogador.camera_rig.modo == CameraRig.Modo.CIMA else Basis(Vector3.UP, jogador.camera_rig._yaw) * Vector3.FORWARD
	return Vector2(frente.x, frente.z).normalized()

# Onde desenhar cada marcador à vista: id -> {onde, longe, cor}.
func pontos() -> Dictionary:
	var lista := {}
	var ate := size.x / 2.0 - ARO - 4.0
	for m: Dictionary in Jogo.mapa.marcadores:
		if m["a_vista"]:
			var pra := na_tela(Vector2(m["lugar"].x, m["lugar"].z)) - size / 2.0
			lista[m["id"]] = {"onde": size / 2.0 + pra.limit_length(ate), "longe": pra.length() > ate, "cor": Mapa.CORES[m["cor"]]}
	return lista

func _process(dt: float) -> void:
	visible = Opcoes.pegar("minimapa") and not Jogo.pausado
	if not visible:
		return
	_olhar_em -= dt
	if _olhar_em <= 0:
		_olhar_em = OLHA_A_CADA
		_embaixo = Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= Mundo.ESCURO
	_folha.modulate = ENTERRADO if _embaixo else Color.WHITE
	_folha.olhar(_aqui().snapped(Vector2.ONE * 0.1), size.x / METROS)
	var agora := [_aqui().snapped(Vector2.ONE * 0.1), olhar().snapped(Vector2.ONE * 0.02), size, apertado, Jogo.mapa.marcadores.hash()]
	if agora != _antes:
		_antes = agora
		_folha.material.set_shader_parameter("meio", size / 2.0)
		_folha.material.set_shader_parameter("raio", size.x / 2.0 - ARO / 2.0)
		_por_cima.queue_redraw()

func _enfeitar() -> void:
	var meio := size / 2.0
	var raio := size.x / 2.0 - ARO / 2.0
	_por_cima.draw_arc(meio, raio, 0, TAU, 64, Color("#2a1c12"), ARO, true)
	_por_cima.draw_arc(meio, raio, 0, TAU, 64, Estilo.OURO if apertado else Estilo.BORDA, 3.0, true)
	var norte := Vector2(meio.x, ARO + 7.0)
	_por_cima.draw_circle(norte, 10.0, Color("#2a1c12"), true, -1.0, true)
	_por_cima.draw_string(ThemeDB.fallback_font, norte + Vector2(-10, 5), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Estilo.OURO)
	var lista := pontos()
	for id: int in lista:
		DesenhoMapa.losango(_por_cima, lista[id]["onde"], 5.0 if lista[id]["longe"] else 7.0, lista[id]["cor"])
	DesenhoMapa.seta(_por_cima, meio, olhar(), 10.0)
