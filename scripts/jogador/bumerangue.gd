extends RefCounted
class_name Bumerangue
# Um aperto e ele vai, girando; bate, ou chega no fim, e volta sozinho pra mão, trazendo o que achar no caminho. O item não sai da mochila: enquanto ele está no ar, a mão fica vazia.
# Cada bicho apanha uma vez por jogada. Fica entre a espada e o arco: dói como a lança, mas só joga de novo quem já o tem de volta.

const ALCANCE := 13.0
const DEPOIS := 2.5         # m que ele ainda anda depois do primeiro bicho
const SAI := 19.0           # m/s
const FIM := 7.0            # e no fim da ida
const VOLTA := 19.0
const VIRA := 75.0          # m/s²: quão fechada é a curva da volta
const RETO_S := 1.1         # voltando há mais que isto, vem direto
const PEGA := 1.0           # m da mão
const ENTRE_S := 0.3
const MEIO := 0.15          # m do meio até a beirada dele
const LARGO := 0.35         # m, em volta dele, em que um bicho apanha
const TRAZ := 1.2           # m em que um item solto gruda nele
const CABEM := 8
const LEVE := 0.4           # empurrão
const GIRO := 21.0          # rad/s
const SOPRA_S := 0.17
const CRESCE := 0.23        # do tamanho, por metro da lente: de longe ele tem que se ver, também no celular
const MAIOR := 2.7
const OLHA_S := 0.35        # o corpo ainda olha pra onde jogou

enum Fase { NA_MAO, VAI, VOLTA }

var fase := Fase.NA_MAO
var ponto := Vector3.ZERO
var numero := 0             # muda a cada jogada
var trouxe := 0             # itens, na última
var ha := INF               # s desde que saiu da mão
var _vel := Vector3.ZERO
var _rumo := Vector3.FORWARD
var _andou := 0.0
var _ate := ALCANCE
var _voltando := 0.0
var _espera := 0.0
var _sopra := 0.0
var _segurava := true
var _saiu := Vector3.ZERO
var _qual: StringName = &""
var _cansado := false
var _ja := []               # bichos, objetos e móveis em que já bateu
var _leva: Array[Drop] = []
var _visual: MeshInstance3D
var _risco: Rastro
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

static func e_ele(id: StringName) -> bool:
	return Dados.item(id).get("tool", "") == "boomerang"

func fora() -> bool:
	return fase != Fase.NA_MAO

func olhando() -> bool:
	return ha < OLHA_S

func rumo() -> Vector3:
	return _rumo

# Volta pra mão na hora, e o que ele trazia cai aqui.
func parar() -> void:
	if fora():
		_chegar()
	_segurava = true

func passo(dt: float) -> void:
	ha += dt
	_espera = maxf(0.0, _espera - dt)
	var aperta := Input.is_action_pressed("quebrar")
	if fora():
		_voar(dt)
	elif e_ele(_quem.mao()) and aperta and not _segurava and _espera <= 0.0 and not _quem.rolamento.ativo() and not _quem.escudo.erguido:
		_jogar()
	_segurava = aperta and (_segurava or not e_ele(_quem.mao()))  # segurando, ele sai de novo assim que volta

func _jogar() -> void:
	var olho := _quem.corpo.position + Jogador.OLHOS + Vector3.DOWN * 0.15
	var origem: Vector3 = _quem.raio["origem"]
	var dir: Vector3 = (_quem.raio["dir"] as Vector3).normalized()
	var alvo := _quem.arco._apontado(origem, dir)
	var ajuda := deg_to_rad(Arco.ajuda_de_agora()) * Arco.PROCURA
	var bicho := _quem.arco._perto_da_mira(origem, dir, ajuda) if ajuda > 0.0 else null
	if bicho != null:
		alvo = bicho.caixa().get_center()
	_rumo = (alvo - olho).normalized() if (alvo - olho).dot(dir) > 0.8 else dir
	_qual = _quem.mao()
	_cansado = _quem.estamina < Acoes.SEM_FOLEGO
	_saiu = _quem.corpo.position
	ponto = olho
	fase = Fase.VAI
	numero += 1
	trouxe = 0
	ha = 0.0
	_andou = 0.0
	_ate = ALCANCE
	_voltando = 0.0
	_sopra = 0.0
	_ja.clear()
	_leva.clear()
	_quem._golpe = 1.0
	if _visual == null:
		_visual = MeshInstance3D.new()
		Jogo.flechas.add_child(_visual)
		_visual.tree_exiting.connect(func() -> void: _visual = null)
		_risco = Rastro.new()
		_risco.cor = Color("#ffe6b0")
		Jogo.flechas.add_child(_risco)
	_visual.mesh = Modelos.item(_qual)
	Sons.tocar("joga_bumerangue", ponto)

func _voar(dt: float) -> void:
	var anda: Vector3
	if fase == Fase.VAI:
		var p := _andou / _ate
		anda = _rumo * lerpf(SAI, FIM, p * p) * dt
		_vel = anda / dt
	else:
		_voltando += dt
		var falta := _mao() - ponto
		if falta.length() < maxf(PEGA, VOLTA * dt):
			_chegar()
			return
		var quer := falta.normalized() * VOLTA
		_vel = quer if _voltando > RETO_S else _vel.move_toward(quer, VIRA * dt)
		anda = _vel * dt
	var de := ponto
	var dir := anda.normalized()
	var quanto := anda.length()
	var parou := false
	if fase == Fase.VAI:
		var bateu := _no_caminho(de, dir, quanto)
		quanto = bateu[0]
		parou = bateu[1]
	ponto += dir * quanto
	_andou += quanto
	if not _quem.corpo.mundo.cheio(ponto):  # voltando, ele corta caminho por dentro da pedra: ali não acerta nem pega nada
		_acertar(de)
		_catar(de)
	if fase == Fase.VAI and (parou or _andou >= _ate - 0.01 or _quem.corpo.mundo.bloco(Vector3i(ponto.floor())) == Mundo.Bloco.AGUA):
		_virar(parou)
	_sopra -= dt
	if _sopra <= 0.0:
		_sopra = SOPRA_S
		Sons.tocar("bumerangue", ponto)

func _mao() -> Vector3:
	return _quem.corpo.position + Vector3(0, 1.15, 0)

# Abre pro lado antes de vir, que é o que faz a curva.
func _virar(bateu: bool) -> void:
	fase = Fase.VOLTA
	var lado := _rumo.cross(Vector3.UP).normalized()
	_vel = (-_rumo * 5.0 if bateu else _rumo * 3.0) + lado * 7.5

# O que barra a ida: [até onde, se parou ali]. Fruta, cogumelo e pote ele colhe ou quebra e segue.
func _no_caminho(de: Vector3, dir: Vector3, quanto: float) -> Array:
	var mira := _quem._mira
	var perto := mira.raio(de, dir, quanto).get("objeto") as ObjetoMundo  # colher é pela caixa, que tem folga
	if perto != null and not perto is Estrutura and not perto is MovelDeMasmorra and not perto in _ja and _colhe(perto):
		_ja.append(perto)
	var alvo := {}
	var bateu := quanto
	for lado: float in [0.0, -MEIO, MEIO]:  # ele é largo: raspando no tronco, bate
		var achou := mira.raio(de + _rumo.cross(Vector3.UP).normalized() * lado, dir, bateu, true)
		if not achou.is_empty() and not achou["objeto"] in _ja and (lado == 0.0 or achou.has("longe")):
			alvo = achou
			bateu = minf(quanto, Flechas._ponto(achou, de, dir))
	if alvo.is_empty():
		return [quanto, false]
	var objeto := alvo["objeto"] as ObjetoMundo
	if objeto is MovelDeMasmorra:
		_ja.append(objeto)
		(objeto as MovelDeMasmorra).flechado(_qual)
	if objeto != null:
		Lascas.do_objeto(_quem.corpo.mundo, objeto.tipo, de + dir * bateu, -dir, false)
	else:
		Lascas.do_bloco(_quem.corpo.mundo, _quem.corpo.mundo.bloco(alvo["bloco"]), de + dir * bateu, -dir, false)
	Sons.tocar("bumerangue_bate", de + dir * bateu)
	return [maxf(0.0, bateu - 0.15), true]

func _colhe(o: ObjetoMundo) -> bool:
	if o.dados().has("pega") and not String(o.tipo).begins_with("muda_") or o.tipo == "arbusto" and o.texto_acao() != "":
		o.interagir(_quem)
		trouxe += 1
		_contar()
		return true
	if o.dados().has("mole") and o.dados().get("vida", 9) <= 1:  # pote
		o.golpear(_qual, _quem)
		return true
	return o.tipo == "arbusto"

func _acertar(de: Vector3) -> void:
	for a: Animal in Jogo.fauna.bichos.duplicate() if Jogo.fauna != null else []:
		if a in _ja or a.vida <= 0 or a.disfarcado() or a.caixa().grow(LARGO).intersects_segment(de, ponto) == null and not a.caixa().grow(LARGO).has_point(ponto):
			continue
		_ja.append(a)
		if a.resvala(_saiu):  # a casca do chefe
			Sons.tocar("bumerangue_bate", ponto)
			if fase == Fase.VAI:
				_virar(true)
			return
		if fase == Fase.VAI:
			_ate = minf(_ate, _andou + DEPOIS)
		Acoes.acertar(a, float(Dados.item(_qual)["dano"]) * (0.5 if _cansado else 1.0), _saiu, LEVE, _cansado, _quem, _qual, true)

# Item solto, flecha fincada na parede, o que caiu num lugar alto: vem junto.
func _catar(de: Vector3) -> void:
	_leva = _leva.filter(func(d: Variant) -> bool: return is_instance_valid(d) and not d.is_queued_for_deletion())
	for d: Drop in Jogo.drops.lista() if Jogo.drops != null and _leva.size() < CABEM else []:
		if d in _leva or d.is_queued_for_deletion() or d.atraso > 0.0 and d.raridade == "" or Geometry3D.get_closest_point_to_segment(d.position, de, ponto).distance_to(d.position) > TRAZ:
			continue
		d.soltar()
		_leva.append(d)
		trouxe += 1
		_contar()
	for d in _leva:
		d.position = ponto + Vector3.DOWN * 0.2
		d._queda = 0.0
		d.largado = false

func _contar() -> void:
	if _quem == Jogo.jogador and trouxe == 1:
		Eventos.fez.emit("trouxe", 1)

func _chegar() -> void:
	fase = Fase.NA_MAO
	_espera = ENTRE_S
	for d: Variant in _leva:
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			d.position = _mao()
			d.atraso = 0.0
	_leva.clear()
	if _visual != null:
		_visual.visible = false
	_quem.de_perto.por()
	Sons.tocar("pega_bumerangue", _mao())

func desenhar(dt: float) -> void:
	var vazia := fora() and e_ele(_quem.mao())
	_quem.boneco.mao_vazia = vazia
	_quem.de_perto.mao_vazia = vazia
	if _visual == null:
		return
	if not fora():
		_risco.passar(dt, _visual, false)
		return
	_visual.visible = true
	var onde := ponto + _vel * (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	var meio := _visual.mesh.get_aabb().get_center()
	var tamanho := clampf(onde.distance_to(_quem.camera_rig.camera.global_position) * CRESCE, 1.0, MAIOR) if _quem.camera_rig.is_inside_tree() else 1.0
	var eixo := (Vector3.UP * 0.6 + _rumo.cross(Vector3.UP) * 0.35 - _rumo * 0.8).normalized()  # o disco vira pra quem jogou: se o voo estivesse no plano dele, de trás só se via um risco
	var tomba := Basis(Quaternion(Vector3.UP, eixo)).scaled(Vector3.ONE * tamanho) * Basis(Vector3.UP, fposmod(ha * GIRO, TAU)) * Basis(Vector3.RIGHT, PI / 2.0)
	_visual.transform = Transform3D(tomba, onde - tomba * meio)
	_risco.passar(dt, _visual, ha > 0.1)
	_quem.corpo.mundo.sombrear(_visual, onde)
