extends Node3D
class_name Engenho
# A parte viva de uma construção: o que gira e o que acende quando ela trabalha, e o isolador onde o fio prende.

const ALTURA_DO_ISOLADOR := 0.28
# laço, volume (dB), até onde se ouve (m), tom
const SOM := {"roda_agua": ["roda", -7.0, 22.0, 1.0], "serraria": ["serra", -12.0, 22.0, 1.0], "gerador": ["motor", -8.0, 24.0, 1.0], "bomba": ["motor", -15.0, 14.0, 0.72]}

var _dona: Estrutura
var _gira: MeshInstance3D
var _eixo := Vector3.UP
var _voltas := 0.0
var _embalo := 0.0  # 0 = parada, 1 = no ritmo dela
var _po: CPUParticles3D
var _fumaca: Fogo
var _lampada: MeshInstance3D
var _som: AudioStreamPlayer3D
var _mastro: MeshInstance3D  # só de quem já existia sem energia
var _isolador: MeshInstance3D

static func precisa(tipo: String) -> bool:
	return Obras.GIRAM.has(tipo) or Obras.ACENDEM.has(tipo) or Estrutura.ESTRUTURAS[tipo].has("fio")

func _init(dona: Estrutura) -> void:
	_dona = dona
	if Obras.GIRAM.has(dona.tipo):
		var g := Obras.girante(StringName(dona.tipo))
		_eixo = g["eixo"]
		_voltas = g["voltas"]
		_gira = MeshInstance3D.new()
		_gira.mesh = g["malha"]
		_gira.position = g["pivo"]
		add_child(_gira)
	if dona.dados().has("fio") and dona.tipo != "poste":  # o do poste já vem no modelo
		var isolador := MeshInstance3D.new()
		_isolador = isolador
		isolador.mesh = Modelos.malha("isolador")
		isolador.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isolador.position = dona.dados()["fio"] - Vector3(0, ALTURA_DO_ISOLADOR, 0)
		if dona.dados().has("mastro"):
			_mastro = MeshInstance3D.new()
			_mastro.mesh = Obras.mastro(dona.tipo in Maquina.FORNALHAS)  # só ela tem onde a escora encostar
			_mastro.position = Vector3(isolador.position.x, 0, isolador.position.z)
			_mastro.rotation.y = -PI / 4.0
			isolador.position = Vector3(0, isolador.position.y, 0)
			_mastro.add_child(isolador)
			add_child(_mastro)
		else:
			add_child(isolador)

	if SOM.has(dona.tipo):
		var s: Array = SOM[dona.tipo]
		_som = Sons.laco(s[0], s[1], s[2])
		add_child(_som)
	if dona.tipo == "serraria":
		_po = _serragem()
		add_child(_po)
	elif dona.tipo == "gerador":
		_fumaca = Fogo.de_motor(Vector3(0.75, 1.3, -0.3))
		add_child(_fumaca)
	if Obras.ACENDEM.has(dona.tipo):
		_lampada = MeshInstance3D.new()
		_lampada.mesh = Obras.lampada(StringName(dona.tipo))
		_lampada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_lampada)
	if dona.tipo == "gerador":
		var luz := OmniLight3D.new()
		luz.light_color = Color("#ffd98a")
		luz.light_energy = 0.8
		luz.omni_range = 5.0
		luz.position = Vector3(0.43, 1.75, 0)
		_lampada.add_child(luz)

# O que nela não anda.
func parados() -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = [_mastro, _isolador]
	return lista.filter(func(m: MeshInstance3D) -> bool: return m != null)

func _process(dt: float) -> void:
	var trabalha := Jogo.fabrica != null and Jogo.fabrica.trabalhando(_dona)
	if _mastro != null:
		var tem := Jogo.fabrica != null and Jogo.fabrica.energia.tem_fio(_dona) or Jogo.jogador != null and Jogo.jogador.mao() == Fiacao.FIO
		if _mastro.visible != tem:
			_mastro.visible = tem
			_dona.mudou.emit(_dona)
	if _dona.fogo != null:
		_dona.fogo.acender(trabalha)
	if _lampada != null:
		_lampada.visible = trabalha
	if _gira == null:
		return
	if _po != null:
		_po.emitting = trabalha
	if _fumaca != null:
		_fumaca.soltar_fumaca(trabalha)
	_embalo = move_toward(_embalo, maxf(0.25, Jogo.fabrica.quanto(_dona)) if trabalha else 0.0, dt * 0.8)
	if _som != null:  # pega embalo e perde junto com o que gira
		_som.stream_paused = _embalo <= 0
		_som.pitch_scale = SOM[_dona.tipo][3] * lerpf(0.55, 1.0, _embalo)
		_som.volume_db = SOM[_dona.tipo][1] + linear_to_db(maxf(_embalo, 0.01))
	if _embalo > 0:
		_gira.rotate_object_local(_eixo, _voltas * TAU * _embalo * dt)

func _serragem() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = Vector3(0.2, 1.1, 0.12)
	p.emitting = false
	p.amount = 26
	p.lifetime = 0.8
	p.direction = Vector3(-1, 1.1, 0.35)
	p.spread = 22.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -7, 0)
	p.scale_amount_min = 0.5
	p.angle_max = 360.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lasca := PrismMesh.new()
	lasca.size = Vector3(0.05, 0.05, 0.015)
	lasca.material = StandardMaterial3D.new()
	lasca.material.albedo_color = Color("#e3bd83")
	p.mesh = lasca
	Particulas.cuidar(p)
	return p
