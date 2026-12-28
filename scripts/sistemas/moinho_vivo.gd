extends MaquinaViva
class_name MoinhoVivo
# As pás do moinho no mundo: giram com o vento, e a que chega desliza até o encaixe. Só lê a conta.

const DE_LONGE := 170.0   # m: dali pra lá a névoa já comeu
const TORTO := 0.8        # quanto o peso de um lado só puxa
const PENDE := 0.045      # rad que o eixo pende, com pá de um lado só
const DESLIZA_S := 0.32   # a pá até o fundo do copo
const DE_FORA := 1.3      # m de onde ela vem
const SOM := ["moinho", -10.0, 26.0]
const CABE := Color(0.55, 1.25, 0.6, 0.55)

var _rotor := Node3D.new()
var _helice := MeshInstance3D.new()
var _solta := MeshInstance3D.new()   # a pá que está entrando ou saindo
var _sombra := MeshInstance3D.new()  # onde a da mão vai ficar
var _som: AudioStreamPlayer3D
var _pas := -1        # quantas o desenho mostra; -1 = acabou de nascer
var _chega := 0.0     # 1 = de fora, 0 = no lugar
var _entrando := false
var _embalo := 0.0
var _anda := 0.0      # rad que já girou

func _init(dona: Estrutura) -> void:
	_dona = dona
	_rotor.position = Moinho.EIXO
	add_child(_rotor)
	for m: MeshInstance3D in [_helice, _solta, _sombra]:
		_rotor.add_child(m)
	_solta.visible = false
	_sombra.visible = false
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.material_override = TintaLisa.new(CABE, {"do_vertice": true, "vertice_srgb": true})
	_anda = absi(hash(dona.celula)) % 100 * 0.0628
	_som = Sons.laco(SOM[0], SOM[1], SOM[2])
	_som.position = Moinho.EIXO
	add_child(_som)

# Quanto ele gira por segundo com tantas pás, já tendo girado `anda`. Com peso de um lado só, cai depressa e sobe devagar.
static func volta(pas: int, anda: float) -> float:
	if pas <= 0:
		return 0.0
	var peso := _peso(pas)
	return TAU * (0.04 + 0.015 * pas) * (1.0 + TORTO * peso.length() * sin(anda + peso.angle()))

# Pra que lado as pás pesam mais, com o rotor parado (0 = pra cima, no sentido em que gira) e quanto: 0 = equilibrado.
static func _peso(pas: int) -> Vector2:
	var soma := Vector2.ZERO
	for k in pas:
		soma += Vector2.from_angle(Moinho.ORDEM[k] * TAU / Moinho.CABE)
	return (soma / pas).snappedf(0.0001)

func _process(dt: float) -> void:
	var m := Jogo.fabrica.peca(_dona) as Moinho if Jogo.fabrica != null else null
	if m == null:
		return
	if m.pas != _pas:
		_trocar(m.pas)
	_encaixar(dt)
	_mostrar_sombra(m)
	_embalo = move_toward(_embalo, 1.0 if m.trabalhando else 0.0, dt * 0.45)
	_som.stream_paused = _embalo <= 0.0
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if _embalo <= 0.0 or camera != null and camera.global_position.distance_to(global_position) > DE_LONGE:
		return
	var v := volta(m.pas, _anda) * _embalo
	_anda = fmod(_anda + v * dt, TAU)
	var peso := _peso(m.pas).length()
	_rotor.basis = Basis(Vector3.BACK, -_anda) * Basis(Vector3.RIGHT, PENDE * peso)
	_som.pitch_scale = lerpf(0.7, 1.08, m.pas / float(Moinho.CABE)) * lerpf(0.6, 1.0, _embalo)
	_som.volume_db = SOM[1] - (Moinho.CABE - m.pas) * 0.8 + linear_to_db(maxf(_embalo, 0.01))

func _trocar(agora: int) -> void:
	var nasceu := _pas < 0
	_entrando = agora > _pas
	_helice.mesh = Obras.helice(agora if nasceu or not _entrando else agora - 1)
	if not nasceu:
		var qual := agora - 1 if _entrando else agora
		_solta.mesh = Obras.pa()
		_solta.transform = Obras.pa_em(qual)
		_solta.visible = true
		_chega = 1.0 if _entrando else 0.0
		_embalo *= 0.35  # ele segura pra pá entrar, e aí se sente a diferença
		Sons.tocar("pa_encaixa" if _entrando else "segura_madeira", Moinho.eixo(_dona), 1.0 if _entrando else 0.8)
	elif Jogo.fabrica.trabalhando(_dona):
		_embalo = 1.0  # partida aberta: ele já vinha girando
	_pas = agora

func _encaixar(dt: float) -> void:
	if not _solta.visible:
		return
	_chega = move_toward(_chega, 0.0 if _entrando else 1.0, dt / DESLIZA_S)
	var qual := _pas - 1 if _entrando else _pas
	_solta.transform = Obras.pa_em(qual) * Transform3D(Basis(), Vector3(0, DE_FORA * _chega * _chega, 0))
	if _chega == (0.0 if _entrando else 1.0):
		_solta.visible = false
		if _entrando:
			_helice.mesh = Obras.helice(_pas)
			Lascas.do_objeto(Jogo.construcao, "moinho", _rotor.global_transform * (Obras.pa_em(qual).basis * Vector3(0, 0.6, 0.1)), global_basis.z, false)

func _mostrar_sombra(m: Moinho) -> void:
	var j := Jogo.jogador
	_sombra.visible = j != null and j.mao() == Moinho.PA and m.pas < Moinho.CABE and not _solta.visible and Moinho.na_mira(j) == _dona
	if _sombra.visible:
		_sombra.mesh = Obras.pa()
		_sombra.transform = Obras.pa_em(m.pas)
