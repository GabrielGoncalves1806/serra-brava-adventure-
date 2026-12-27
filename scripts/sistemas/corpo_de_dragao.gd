extends RefCounted
class_name CorpoDeDragao
# Põe no esqueleto do dragão a pose que a PoseDeDragao diz, com o que dá vida: a pata planta no chão e só sai quando ele precisa dela noutro lugar, a espinha acompanha o passo,
# rabo e pescoço atrasam e balançam, o peito respira, ele pisca, olha em volta, e o fogo sobe pela garganta antes de sair. Só desenho.

const PES := {  # cima, baixo, ponta, dedos, onde pisa (m, do pé do bicho), pra que lado a junta do meio dobra
	"fe": ["braco_e", "ante_e", "mao_e", "dedos_e", Vector3(0.82, 0, 0.98), Vector3(0.25, 0.1, -1.0)],
	"fd": ["braco_d", "ante_d", "mao_d", "dedos_d", Vector3(-0.82, 0, 0.98), Vector3(-0.25, 0.1, -1.0)],
	"te": ["coxa_e", "canela_e", "pe_e", "dedos_pe_e", Vector3(0.76, 0, -0.98), Vector3(0.3, 0.1, 1.0)],
	"td": ["coxa_d", "canela_d", "pe_d", "dedos_pe_d", Vector3(-0.76, 0, -0.98), Vector3(-0.3, 0.1, 1.0)]}
const PARES := [["fe", "td"], ["fd", "te"]]   # as que saem juntas
const PASSADA := 0.3       # m que uma pata fica pra trás antes de sair
const LONGE := 0.28        # m a mais, se a outra dupla ainda está no ar
const LEVA_S := 0.36       # no ar, andando devagar
const LEVANTA := 0.36      # m
const GARGANTA := 0.24     # do caminho do fogo: dali pra cima é pescoço
const ESPINHA := {"quadril": 0.42, "lombo": 0.2, "costela": 0.2, "peito": 0.18}

class Pata:
	var osso: Array
	var casa: Vector3       # onde ela pisa com ele parado, contado do pé dele
	var planta := Vector3.ZERO  # no mundo
	var de := Vector3.ZERO
	var ate := Vector3.ZERO
	var p := 1.0            # 1 = no chão
	var dura := 0.3
	var rumo := 0.0         # pra onde aponta, no mundo
	var rumo_de := 0.0
	var rumo_ate := 0.0

var corpo: Esqueleto
var onde := Transform3D.IDENTITY  # o pé dele no mundo, sem a volta da rabada; em cena, é tirado sozinho
var pisou := 0             # quantas patas já bateram no chão
var _t := 0.0
var _agora: Dictionary = PoseDeDragao.EM_PE.duplicate()
var _patas: Dictionary = {}
var _vez := 0
var _rabo := Esqueleto.Corrente.new(["rabo_1", "rabo_2", "rabo_3", "rabo_4", "rabo_5", "rabo_6", "rabo_7", "rabo_8"], 95.0, 26.0)
var _pescoco := Esqueleto.Corrente.new(["pescoco_1", "pescoco_2", "pescoco_3", "pescoco_4", "pescoco_5", "pescoco_6"], 150.0, 80.0)
var _virava := 0.0
var _mira := Vector2.ZERO
var _asa_atras := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])  # a batida como estava há pouco, pro antebraço e pros dedos
var _pisca_em := 2.0
var _fecha := 0.0
var _montou := false

func montar(em: Node3D) -> void:
	corpo = Esqueleto.new("dragao", em)
	for nome: String in PES:
		var q := Pata.new()
		q.osso = PES[nome]
		q.casa = PES[nome][4]
		_patas[nome] = q

# anda = a velocidade dele no mundo; olha = pra onde está a pessoa, contado da frente dele (Vector3.ZERO = ninguém); quanto = o ritmo, 0 a 1
func passar(ataque: Ataque, jeito: String, anda: Vector3, olha: Vector3, dt: float) -> void:
	_t += dt
	var alvo := PoseDeDragao.quadro(ataque.golpe["jeito"] if ataque.ativo() else jeito, ataque.fase, ataque.p, _t, clampf(anda.length() / 3.4, 0.0, 1.2))
	var pressa := 6.0
	if ataque.ativo():
		pressa = {Ataque.Fase.AVISA: 8.0, Ataque.Fase.BATE: 22.0}.get(ataque.fase, 7.0)
	_ir(alvo, 1.0 - exp(-pressa * dt))
	var quer := Vector2.ZERO
	if olha != Vector3.ZERO and not ataque.ativo():
		quer = Vector2(clampf(-atan2(olha.y - 3.4, Vector2(olha.x, olha.z).length()), -0.3, 0.55), clampf(atan2(olha.x, olha.z), -1.0, 1.0))
	_mira = _mira.lerp(quer, 1.0 - exp(-4.0 * dt))
	_piscar(jeito, dt)
	_achar()
	var vira := onde.basis.get_euler().y
	var virou := wrapf(vira - _virava, -PI, PI) if _montou else 0.0
	_virava = vira
	if not _montou:
		_montou = true
		_plantar()
	var firme := 2.6 if ataque.fase == Ataque.Fase.BATE else 1.3 if ataque.ativo() else 1.0
	_rabo.passar(_alvo_do_rabo(), Vector2(0, virou), firme, dt)
	_pescoco.passar(_alvo_do_pescoco(), Vector2(0, virou * 0.35), firme, dt)
	_asa_atras[1] = _asa_atras[1].lerp(_asa_atras[0], 1.0 - exp(-16.0 * dt))
	_asa_atras[0] = _asa_atras[0].lerp(Vector2(_agora["asas"].x, _agora["asas"].y), 1.0 - exp(-20.0 * dt))
	_caminhar(anda, dt)

func _ir(alvo: Dictionary, u: float) -> void:
	for nome: String in PoseDeDragao.EM_PE:
		_agora[nome] = _agora[nome].lerp(alvo[nome], u)
	_agora["gira"] = alvo.get("gira", Vector3.ZERO)  # a volta é a do golpe, sem atraso

# Já na pose, parado no lugar: foto e teste.
func saltar(jeito: String, fase := Ataque.Fase.NADA, p := 0.0, t := 0.0) -> void:
	_t = t
	_agora = PoseDeDragao.quadro(jeito, fase, p, t, 0.0)
	_agora["gira"] = _agora.get("gira", Vector3.ZERO)
	_rabo.saltar(_alvo_do_rabo())
	_pescoco.saltar(_alvo_do_pescoco())
	_asa_atras.fill(Vector2(_agora["asas"].x, _agora["asas"].y))
	_fecha = _agora["olho"].x
	_montou = true
	_achar()
	_plantar()

func cair(p: float, dt: float) -> void:
	_t += dt
	var alvo := PoseDeDragao.EM_PE.duplicate()
	alvo.merge(PoseDeDragao.CAIDO, true)
	_ir(alvo, (1.0 - exp(-7.0 * dt)) * p)
	_fecha = minf(1.0, _fecha + dt * 0.8)
	_rabo.passar(_alvo_do_rabo(), Vector2.ZERO, 0.6, dt)
	_pescoco.passar(_alvo_do_pescoco(), Vector2.ZERO, 0.6, dt)
	vestir(0.0, 0.0)

# ---------- os alvos das correntes
func _alvo_do_rabo() -> PackedVector2Array:
	var lista := PackedVector2Array()
	for k in 8:
		var de: Vector3 = _agora["rabo_1"] / 3.0 if k < 3 else _agora["rabo_2"] / 3.0 if k < 6 else _agora["rabo_3"] / 2.0
		var onda: float = sin(_t * 1.25 - k * 0.55) * (0.028 + 0.012 * k) * _agora["vivo"].x
		lista.append(Vector2(de.x + cos(_t * 0.9 - k * 0.5) * 0.012 * _agora["vivo"].x, de.y + onda))
	return lista

func _alvo_do_pescoco() -> PackedVector2Array:
	var lista := PackedVector2Array()
	var olha: Vector2 = Vector2(sin(_t * 0.43) * 0.05, sin(_t * 0.37) * 0.34 + sin(_t * 0.91) * 0.12) * _agora["vivo"].x if _mira.length() < 0.05 else Vector2.ZERO
	for k in 6:
		var de: Vector3 = _agora["pescoco_1"] / 3.0 if k < 3 else _agora["pescoco_2"] / 3.0
		var parte := 0.05 + 0.05 * k
		lista.append(Vector2(de.x + sin(_t * 1.7 - k * 0.4) * 0.012 * _agora["vivo"].x + (_mira.x + olha.x) * parte, de.y + (_mira.y + olha.y) * parte))
	return lista

func _piscar(jeito: String, dt: float) -> void:
	_pisca_em -= dt
	if _pisca_em < -0.16:
		_pisca_em = 1.6 + fposmod(_t * 7.31, 3.4)
	var quer: float = 1.0 if _pisca_em < 0.0 or jeito == "dorme" else _agora["olho"].x
	_fecha = move_toward(_fecha, quer, dt * 12.0)

# ---------- as patas
# Quem está em cena diz onde está.
func _achar() -> void:
	var pai := corpo.pele.get_parent() as Node3D
	if pai.is_inside_tree():
		onde = pai.global_transform

func _plantar() -> void:
	for q: Pata in _patas.values():
		q.planta = onde * q.casa
		q.p = 1.0
		q.rumo = onde.basis.get_euler().y

# A pata fica onde pisou. Quando ficou pra trás demais, sai o par dela, e pisa adiante, pra onde ele vai estar.
func _caminhar(anda: Vector3, dt: float) -> void:
	var vira := onde.basis.get_euler().y
	if _agora["pes"].x > 0.5:   # voando, ou no meio da volta da rabada: elas vão com o corpo
		_plantar()
		return
	var depressa := clampf(anda.length() / 3.0, 0.0, 1.6)
	var no_ar := 1.0         # a mais atrasada das que estão no ar
	for q: Pata in _patas.values():
		if q.p < 1.0:
			q.p = minf(1.0, q.p + dt / q.dura)
			q.ate = _adiante(q, anda)  # ele mudou de ideia: a pata também
			var u := smoothstep(0.0, 1.0, q.p)
			q.planta = q.de.lerp(q.ate, u)
			q.rumo = lerp_angle(q.rumo_de, vira, u)
			no_ar = minf(no_ar, q.p)
			if q.p >= 1.0:
				pisou += 1
	for vez in 2:
		var par: Array = PARES[(_vez + vez) % 2]
		var pede := false
		for nome: String in par:
			var q: Pata = _patas[nome]
			if q.p < 1.0:
				pede = false
				break
			var falta := onde * q.casa - q.planta
			pede = pede or Vector2(falta.x, falta.z).length() > (LONGE if no_ar < 1.0 else 0.0) + lerpf(0.16, PASSADA, minf(depressa * 1.4, 1.0)) or no_ar >= 1.0 and absf(wrapf(vira - q.rumo, -PI, PI)) > 0.4
		if pede:
			_vez = (_vez + vez + 1) % 2
			for nome: String in par:
				var q: Pata = _patas[nome]
				q.de = q.planta
				q.dura = LEVA_S / (0.75 + 0.6 * depressa)
				q.rumo_de = q.rumo
				q.p = 0.0
				q.ate = _adiante(q, anda)
			return

# Onde ela tem que pisar: no meio do caminho que ele faz até ela sair de novo, assim fica metade do passo na frente e metade atrás.
func _adiante(q: Pata, anda: Vector3) -> Vector3:
	return onde * q.casa + anda * q.dura * (1.0 - q.p + 0.56)

# ---------- vestindo o esqueleto
func vestir(inclina: float, treme: float) -> void:
	var c := corpo
	var gira: float = _agora["gira"].y
	c.pele.rotation.y = gira
	var tronco: Vector3 = _agora["corpo"]
	var passo := _balanco()
	var ar: float = sin(_t * 1.7) * _agora["vivo"].x
	for osso: String in ESPINHA:
		var leva: float = ESPINHA[osso]
		var lado := {"quadril": passo.y * 0.12, "lombo": -passo.y * 0.05, "costela": -passo.y * 0.05, "peito": -passo.y * 0.07}[osso] as float
		var rola := {"quadril": passo.x * 0.07, "lombo": -passo.x * 0.02, "costela": -passo.x * 0.03, "peito": -passo.x * 0.05}[osso] as float
		c.girar_em(osso, Vector3(tronco.x * leva - sin(inclina * PI) * 0.06, tronco.y * leva + lado, tronco.z * leva + rola + sin(treme * 60.0) * treme * 0.05))
	c.deslocar("quadril", _agora["sobe"] + Vector3(passo.x * 0.05, passo.z * 0.05 + ar * 0.012, 0))
	var enche: float = _agora["folego"].x + ar * 0.022
	c.escalar("folego", Vector3(1.0 + enche, 1.0 + enche * 0.8, 1.0 + enche * 0.9))
	for k in 8:
		c.girar_em(_rabo.gomos[k], Vector3(_rabo.x[k].x, _rabo.x[k].y, 0))
	for k in 6:
		c.girar_em(_pescoco.gomos[k], Vector3(_pescoco.x[k].x, _pescoco.x[k].y, (_agora["pescoco_1"].z if k < 3 else _agora["pescoco_2"].z) / 3.0))
	c.girar_em("cabeca", _agora["cabeca"] + Vector3(_mira.x * 0.25, _mira.y * 0.2, sin(treme * 60.0) * treme * 0.4))
	c.girar_em("mandibula", _agora["mandibula"])
	var abana: float = sin(_t * 0.8) * 0.06 - _agora["mandibula"].x * 0.35
	for lado: Array in [["_e", 1.0], ["_d", -1.0]]:
		c.girar_em("orelha" + lado[0], Vector3(0, abana * lado[1], 0))
		var fora := Vector3(0.86 * lado[1], 0.12, 0.5).normalized()
		c.girar("palpebra" + lado[0], Quaternion(Vector3.UP.cross(fora).normalized(), 0.12 + 1.15 * _fecha))
	for lado in 2:
		_dobrar(lado)
	_pisar()
	_acender()
	c.vestir()

# Pro lado (x), a torção (y) e pra cima (z) do corpo, tirados das patas que estão no ar: quem manda no balanço é o passo.
func _balanco() -> Vector3:
	var b := Vector3.ZERO
	for k in 2:
		var q: Pata = _patas[PARES[k][0]]
		var ergue := sin(PI * q.p) if q.p < 1.0 else 0.0
		var s := 1.0 - 2.0 * k
		b += Vector3(-s * ergue, s * cos(PI * q.p) if q.p < 1.0 else 0.0, ergue)
	return b

func _pisar() -> void:
	var solta := clampf(_agora["pes"].x, 0.0, 1.0)
	var volta := onde.affine_inverse()
	var vira := onde.basis.get_euler().y
	for nome: String in _patas:
		var q: Pata = _patas[nome]
		var atras := nome[0] == "t"
		var ponta: String = q.osso[2]
		var pousa: Vector3 = volta * q.planta if solta < 1.0 and _agora["gira"].y == 0.0 else q.casa
		var giro := 0.0 if solta >= 1.0 or _agora["gira"].y != 0.0 else wrapf(q.rumo - vira, -PI, PI)
		var ergue := sin(PI * q.p) if q.p < 1.0 else 0.0
		var cai := (sin(PI * minf(q.p * 1.6, 1.0)) * 0.75 - smoothstep(0.55, 1.0, q.p) * (1.0 - q.p) * 1.6) if q.p < 1.0 else 0.0   # sai pelos dedos, chega pelo calcanhar
		var fora: Vector3 = _agora["patas_t" if atras else "patas_f"]   # a pose manda a pata pra outro lugar: deitado, estatelado
		pousa += Vector3(fora.x * signf(q.casa.x), fora.y + ergue * LEVANTA, fora.z)
		var pisa := Quaternion(Vector3.UP, giro) * Quaternion(Vector3.RIGHT, cai * (0.9 if atras else 0.7))
		var no_ar: Vector3 = _agora["voo_t" if atras else "voo_f"]
		if solta > 0.0:             # voando, a pata recolhe junto do corpo
			var junto := corpo.agora("quadril" if atras else "peito") * (Vector3(no_ar.x * signf(q.casa.x), no_ar.y, no_ar.z))
			pousa = pousa.lerp(junto, solta)
			pisa = pisa.slerp(Quaternion(Vector3.RIGHT, 1.15 if atras else 0.9), solta * (1.0 - _agora["chapada"].x))
		var sola := corpo.casa(ponta) - q.casa       # do lugar que pisa até o pulso
		var alvo := pousa + (pisa * sola)
		corpo.por_o_pe(q.osso[0], q.osso[1], ponta, alvo, q.osso[5] + Vector3.UP * maxf(0.0, -_agora["sobe"].y - 0.4) * 1.6, pisa)  # deitado, o cotovelo sobe em vez de afundar
		corpo.girar_em(q.osso[3], Vector3(-maxf(cai, 0.0) * 0.8 + 0.5 * solta * (1.0 - _agora["chapada"].x), 0, 0))

# Dobrada, a asa faz um Z encostado no corpo: o braço vai pra trás e pra cima, o antebraço volta pra frente, e os dedos correm pra trás, com a pele pendurada.
func _dobrar(lado: int) -> void:
	var s := 1.0 - 2.0 * lado
	var l: String = ["_e", "_d"][lado]
	var vira := func(v: Vector3) -> Vector3: return Vector3(v.x * s, v.y, v.z)
	var osso := ["asa" + l, "asa_ante" + l, "asa_dedo1" + l]
	var braco0 := corpo.casa(osso[1]) - corpo.casa(osso[0])
	var ante0 := corpo.casa(osso[2]) - corpo.casa(osso[1])
	var batidas := [_agora["asas"].y, _asa_atras[0].y, _asa_atras[1].y]      # o antebraço bate um pouco depois do braço, e os dedos depois dele
	var abre := [clampf(_agora["asas"].x, 0.0, 1.0), clampf(_asa_atras[0].x, 0.0, 1.0), clampf(_asa_atras[1].x, 0.0, 1.0)]
	var tras := Vector3(0, 0, -1)
	var dobra1 := Esqueleto.leva(braco0, tras, vira.call(Vector3(0.34, 0.50, -0.80)), vira.call(Vector3(0.12, -1, -0.3)))
	var dobra2 := Esqueleto.leva(ante0, tras, vira.call(Vector3(0.20, 0.16, 0.97)), vira.call(Vector3(0.12, -1, 0.1)))
	var aberta1 := Quaternion(Vector3.BACK, batidas[0] * s)
	var aberta2 := Quaternion(Vector3.BACK, (batidas[1] * 1.15) * s) * Quaternion(Vector3.UP, -0.10 * s)
	var no_peito1 := dobra1.slerp(aberta1, smoothstep(0.0, 0.85, abre[0]))
	var no_peito2 := dobra2.slerp(aberta2, smoothstep(0.1, 0.95, abre[1]))
	corpo.girar(osso[0], no_peito1)
	corpo.girar(osso[1], no_peito1.inverse() * no_peito2)
	var dedos := [Vector3(2.75, 0.02, -0.62), Vector3(2.30, 0, -1.95), Vector3(1.15, -0.02, -2.75)]
	for k in 3:
		var fecha := Esqueleto.leva(vira.call(dedos[k]), tras if k < 2 else Vector3(-s, 0, 0), vira.call(Vector3(0.16 - 0.03 * k, -0.24 - 0.17 * k, -0.95)), vira.call(Vector3(-0.1, -1, 0.25)))
		var aberto := Quaternion(Vector3.BACK, (batidas[2] * 1.3 - 0.06) * s)
		corpo.girar("asa_dedo%d%s" % [k + 1, l], no_peito2.inverse() * fecha.slerp(aberto, smoothstep(0.2, 1.0, abre[2])))

func _acender() -> void:
	corpo.pintar(&"fogo", lerpf(-0.2, 1.1, _agora["fogo"].x))
	corpo.pintar(&"brasa", _agora["fogo"].y)

# Quanto o peito está aceso, de 0 a 1.
func aceso() -> float:
	return clampf(_agora["fogo"].y, 0.0, 1.0) * smoothstep(0.05, 0.3, _agora["fogo"].x)

# De onde sai o fogo, no mundo: do fundo da garganta.
func boca() -> Vector3:
	return corpo.pele.global_transform * (corpo.agora("cabeca") * Vector3(0, -0.2, 0.75))
