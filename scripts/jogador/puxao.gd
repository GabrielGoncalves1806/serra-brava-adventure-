extends RefCounted
class_name Puxao
# O Fio da rainha: atira um gancho de teia onde se mira e puxa a pessoa até lá. Segurando o botão, fica pendurada; soltou, ou pulou, cai. Na beira de um degrau, sobe nele.
# Não quebra nem atravessa nada: parede, grade, porta e selo param a pessoa como param quem anda. Só decide; quem encosta nas coisas é o CorpoVoxel.

const ALCANCE := 15.0       # m, do olho até onde prende
const RAPIDO := 14.0        # m/s
const VOA_S := 0.14         # o gancho, até prender
const CUSTO := 3.0          # de fôlego
const ENTRE_S := 0.35
const PASSO := 0.3          # m: nenhum passo pula uma parede
const PRESO_S := 0.12       # s sem sair do lugar: bateu em alguma coisa, acabou
const BRACO := 1.5          # m do pé até a mão
const FOLGA := 0.3          # m que passa da beira, subindo nela
const PRA_CIMA_S := 0.2     # e quanto anda por cima dela

enum Fase { NADA, VOA, PUXA, PENDURADO, SOBE }

var fase := Fase.NADA
var ponto := Vector3.ZERO   # onde prendeu
var numero := 0             # muda a cada tiro
var _normal := Vector3.ZERO
var _ha := 0.0
var _preso := 0.0
var _sobe_s := 0.0
var _espera := 0.0
var _travado := false       # o botão ainda é o do puxão que acabou
var _fio: MeshInstance3D
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

static func e_gancho(id: StringName) -> bool:
	return Dados.item(id).get("tool", "") == "gancho"

func ativo() -> bool:
	return fase != Fase.NADA

func parar() -> void:
	if ativo():
		_quem.corpo.velocidade_y = 0.0
	_ir(Fase.NADA)
	_espera = ENTRE_S
	_travado = true

func _ir(nova: Fase) -> void:
	fase = nova
	_ha = 0.0
	_preso = 0.0

# Um passo. true = foi ele que mexeu no corpo, e quem anda não anda.
func passo(dt: float) -> bool:
	_espera = maxf(0.0, _espera - dt)
	var aperta := Input.is_action_pressed("quebrar")
	if not aperta:
		_travado = false
	if not e_gancho(_quem.mao()) or _quem.rolamento.ativo() or _quem.escudo.erguido or _quem.teia.preso():
		if ativo():
			parar()
		return false
	if not ativo():
		if aperta and not _travado and _espera <= 0.0:
			_travado = true
			_atirar()
		return false
	_ha += dt
	match fase:
		Fase.VOA:
			if _ha >= VOA_S:
				_ir(Fase.PUXA)
				Sons.tocar("crava", ponto)
			return false
		Fase.PUXA:
			_puxar(dt)
		Fase.PENDURADO:
			_quem.corpo.velocidade_y = 0.0
			if not aperta or Input.is_action_just_pressed("pular"):
				if Input.is_action_just_pressed("pular"):
					_quem.corpo.velocidade_y = CorpoVoxel.PULO * 0.8
					_ir(Fase.NADA)
					_espera = ENTRE_S
					return false
				parar()
		Fase.SOBE:   # passa por cima da beira, com o corpo andando de verdade
			_quem.corpo.mover(-_normal * 4.2, dt)
			if _ha >= _sobe_s or _quem.corpo.no_chao:
				_ir(Fase.NADA)
				_espera = ENTRE_S
	return true

func _atirar() -> void:
	var mira: Dictionary = _quem.raio
	var origem: Vector3 = mira["origem"]
	var dir: Vector3 = (mira["dir"] as Vector3).normalized()
	var olho := _quem.corpo.position + Jogador.OLHOS
	var alvo := _quem._mira.raio(origem, dir, ALCANCE + origem.distance_to(olho), true)
	var onde := origem + dir * Flechas._ponto(alvo, origem, dir) if not alvo.is_empty() else Vector3.INF
	if alvo.is_empty() or onde.distance_to(olho) > ALCANCE:
		Eventos.aviso.emit("Nada onde prender o fio daqui")
		_espera = ENTRE_S
		return
	if _quem.estamina < CUSTO:
		Eventos.aviso.emit("Sem fôlego pro puxão")
		return
	_quem.estamina -= CUSTO
	_quem.golpe.parar()
	ponto = onde
	_normal = Vector3(alvo["normal"])
	numero += 1
	_ir(Fase.VOA)
	Sons.tocar("solta_corda", olho)

# Até a mão chegar no ponto, um eixo de cada vez, sem entrar em nada.
func _puxar(dt: float) -> void:
	var corpo := _quem.corpo
	corpo.velocidade_y = 0.0
	corpo.no_chao = false
	var alvo := ponto + _normal * (corpo.largura / 2.0 + 0.08) - Vector3.UP * (BRACO if _normal.y >= 0.0 else corpo.altura + 0.05)
	if _normal.y > 0.0:   # prendeu no chão, ou em cima de uma beira: é pra ficar de pé ali
		alvo = ponto + Vector3.UP * 0.05
	var falta := alvo - corpo.position
	var vai := falta.limit_length(RAPIDO * dt)
	var antes := corpo.position
	var partes := ceili(vai.length() / PASSO)
	for k in partes:
		for d: Vector3 in [Vector3(0, vai.y, 0), Vector3(vai.x, 0, 0), Vector3(0, 0, vai.z)]:
			if d != Vector3.ZERO and not corpo._colide_em(corpo.position + d / partes):
				corpo.position += d / partes
	_preso = _preso + dt if corpo.position.distance_to(antes) < RAPIDO * dt * 0.2 else 0.0
	if falta.length() < 0.25 or _preso > PRESO_S:
		_chegar()

func _chegar() -> void:
	var corpo := _quem.corpo
	if _da_pra_subir():
		_ir(Fase.SOBE)
		corpo.velocidade_y = sqrt(2.0 * CorpoVoxel.GRAVIDADE * maxf(0.3, floorf((ponto - _normal * 0.2).y) + 1.0 + FOLGA - corpo.position.y))
		_sobe_s = corpo.velocidade_y / CorpoVoxel.GRAVIDADE + PRA_CIMA_S
	elif _normal.y <= 0.0 and Input.is_action_pressed("quebrar") and corpo.position.distance_to(ponto) < 2.4:
		_ir(Fase.PENDURADO)
	else:
		parar()

# O bloco em que prendeu é uma beira? Tem que caber uma pessoa de pé em cima dele, e a mão já estar na altura.
func _da_pra_subir() -> bool:
	if _normal.y != 0.0 or _quem.corpo.position.distance_to(ponto) > 2.4:
		return false
	var em_cima := Vector3(Vector3i((ponto - _normal * 0.2).floor())) + Vector3(0.5, 1.02, 0.5)
	return not _quem.corpo._colide_em(em_cima)

# ---------- desenho: o fio, da mão até o ponto

func desenhar() -> void:
	if _fio == null:
		if not ativo() or not _quem.is_inside_tree():
			return
		_fio = MeshInstance3D.new()
		_fio.top_level = true
		_fio.mesh = TeiaDaRainha._malha_do_cabo()
		_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_quem.add_child(_fio)
	_fio.visible = fase in [Fase.VOA, Fase.PUXA, Fase.PENDURADO]
	if not _fio.visible:
		return
	var primeira := _quem.camera_rig.modo == CameraRig.Modo.PRIMEIRA
	var de := _quem.camera_rig.camera.global_transform * Vector3(0.28, -0.26, -0.5) if primeira else _quem.boneco.global_transform * Vector3(-0.32, 1.35, 0.35)
	TeiaDaRainha._esticar(_fio, de, de.lerp(ponto, minf(1.0, _ha / VOA_S)) if fase == Fase.VOA else ponto)
	_fio.basis = Basis(_fio.basis.x * 0.35, _fio.basis.y, _fio.basis.z * 0.35)
