extends RefCounted
class_name Quadrupede
# O corpo vivo de um bicho de quatro patas, de pele inteira (Esqueleto). Serve pra qualquer um da família: as medidas saem dos ossos dele, o jeito de andar de `andar`, e as poses de quem estende.
# A pata que está no chão fica presa num ponto do mundo até a hora de levantar: não escorrega, nem virando, nem mudando de passo. O corpo é que passa por cima dela.
# Quem estende diz de que modelo é e desenha as poses, em `posar`. Por quadro: posar, e passar(dt, onde está, velocidade no mundo, altura do chão). Só desenho: nada aqui muda onde o bicho está.

const PERNAS := ["f_e", "f_d", "t_e", "t_d"]  # da frente e de trás; "e" é a esquerda dele, +X
const QUADRIL := 0.67      # m: a perna de quem serviu de régua (o lobo). Bicho maior dá passada maior e mais lenta
const FOLGA := 0.9          # m em volta da pele: o quanto a pose sai da de repouso
const QUADRO := 0.1         # s: o maior passo que a conta aguenta
const ESTICA := 1.07        # quanto a perna presa passa do tamanho antes de largar o chão
const PARADO := 0.12       # m/s: abaixo disto não anda, só acerta os pés
const ERRO := 0.055        # m que o pé aguenta fora do lugar, parado
# em que ponto da volta cada pata toca o chão (na ordem de PERNAS), quanto da volta ela fica nele, voltas por segundo (fixo + por m/s), quanto a pata sobe,
# quanto o corpo sobe (+) ou afunda (-) em cima da pata de apoio, quanto ele salta com as quatro no ar, e quanto a espinha dobra
var andar := {
	"passo": {"toca": [0.25, 0.75, 0.0, 0.5], "chao": 0.63, "volta": [0.75, 0.62], "alto": 0.065, "sobe": 0.022, "salta": 0.0, "dobra": 0.10, "pesc": 0.26, "rabo": 0.05},
	"trote": {"toca": [0.5, 1.0, 0.0, 0.5], "chao": 0.45, "volta": [1.2, 0.5], "alto": 0.10, "sobe": -0.040, "salta": 0.0, "dobra": 0.15, "pesc": 0.14, "rabo": 0.22},
	"galope": {"toca": [0.60, 0.47, 0.0, 0.13], "chao": 0.29, "volta": [1.60, 0.18], "alto": 0.15, "sobe": -0.062, "salta": 0.0, "dobra": 1.15, "pesc": 0.34, "rabo": 0.42},
}
var troca := [1.95, 3.2]   # m/s: do passo pro trote, e do trote pro galope

class Perna:
	var frente: bool
	var ossos := PackedInt32Array()   # do ombro (ou coxa) aos dedos
	var escapula := -1
	var coxa := 0.0                   # comprimentos
	var canela := 0.0
	var pe0: Vector3                  # a bola do pé, de pé e parado
	var meta: Vector3                 # do pé ao jarrete (ou ao punho)
	var pe: Vector3                   # no mundo
	var de: Vector3
	var pra: Vector3
	var u := 1.0                      # do levantar ao tocar
	var dura := 0.2
	var alto := 0.05
	var solta := false                # sem chão: bote e queda
	var no_corpo: Vector3             # e aí o pé vai com o corpo
	var pode := true
	var carga := 0.6
	var dz := 0.0                     # quanto está à frente do lugar de descanso
	var ponta := 0.0                  # rad: a ponta do pé pra baixo
	var mao := false                  # no peito, e não no chão
	func no_chao() -> bool: return u >= 1.0 and not solta and not mao

var corpo: Esqueleto
var pernas: Array[Perna] = []
var osso := {}
var _piv: PackedVector3Array
var _pai: PackedInt32Array
var _g: Array[Transform3D] = []      # cada osso, no espaço do modelo
var _k := 1.0
var _rabo_longo := 0.4
var fase := 0.0
var _toca: Array = [0.25, 0.75, 0.0, 0.5]
var _peso := {"passo": 1.0, "trote": 0.0, "galope": 0.0}
var qual := "passo"
var veloz := 0.0
var _vel := Vector3.ZERO
var _virou := 0.0                    # rad/s
var _rumo := INF
var _t := 0.0
var _dt := 0.016
var _anda := false
var _onde := Transform3D()
var _no := Transform3D()             # o contrário de _onde
var _chao: Callable
var _gh := 0.0                       # o chão sob o quadril e sob o ombro
var _gs := 0.0
var _chao_h := 0.0
var _chao_s := 0.0
var _perguntou := Vector3.INF
var _bob := Vector2.ZERO             # x frente, y trás
var _rola := Vector2.ZERO
var _torce := Vector2.ZERO
var _flex := 0.0
var _curta := 0.0                    # m que faltou de perna no último quadro, e quanto o corpo desce por isso
var _desce := 0.0
var _salto := 0.0
# os canais da pose: valor, velocidade e alvo
const CALMO := {"alto": 0.0, "inclina": 0.0, "avanca": 0.0, "lado": 0.0, "pesc": 0.0, "cab": 0.04, "olha": 0.0, "torce": 0.0, "boca": 0.0, "orelha": 0.0, "rabo": 0.0, "abana": 0.0, "crista": 0.0, "olho": 1.0,
	"frente": 0.0, "tras": 0.0, "abre": 0.0, "flex": 0.0, "tomba": 0.0, "deitado": 0.0, "pata": 0.0, "raspa": 0.0, "maos": 0.0, "teso": 0.0, "fole": 1.0}
var c := CALMO.duplicate()
var _cv := {}
var alvo := CALMO.duplicate()
var pressa := 9.0                    # quão rápido o corpo chega na pose
var treme := 0.0
var no_ar := false
var ar_frente := Vector3(0, 0.33, 0.58)  # onde ficam os pés no salto, contado do lugar de descanso
var ar_tras := Vector3(0, 0.14, -0.40)
var jeito := ""                      # a pose de agora
var _ha := 0.0                       # s nela
var _passo := 0.0                    # s deste quadro
var _caiu := -1.0
var _lado := 1.0
var _presos := {}
# vida própria
var sorte := RandomNumberGenerator.new()
var _pisca := 0.0
var _pisca_em := 1.0
var _treme_orelha := [0.0, 0.0]
var _orelha_em := 1.5
var _orelha_lag := Vector2.ZERO
var _pende := 0.0                    # pra que lado descansa o peso
var _pende_em := 2.0
var _acerta := -1                    # a pata que muda de lugar por gosto
var _folego := 0.0
var _rabo: Array[Vector3] = []       # a direção de cada gomo, no mundo
var _rabo_v: Array[Vector3] = []
var _quadril_y := 0.0
var _foge := 0.0                     # rad: o rabo que ia entrar no barranco sobe
var _cab_antes := Basis()

# ---------- quem estende
# O nome do GLB dele. As juntas têm sempre os mesmos nomes: ver referencia/modelos/lobo.py.
func modelo() -> String:
	return ""

# Sem nada pra fazer: parado, andando, correndo.
func _calmo() -> void:
	pass

# Cada pose é um `_nome(raiva)`, e cada golpe um `_jeito(fase, p)`, que escrevem em `alvo`.
func posar(novo: String, ataque: Ataque, raiva: float, dt: float) -> void:
	var nome: String = ataque.golpe["jeito"] if ataque != null and ataque.ativo() else novo
	if nome != jeito:
		jeito = nome
		_ha = 0.0
	_ha += dt
	_passo = dt
	alvo = CALMO.duplicate()
	treme = 0.0
	no_ar = false
	pressa = 7.0
	if _caiu >= 0.0:
		_caiu += dt
		_cai()
	elif ataque != null and ataque.ativo():
		call("_" + jeito, ataque.fase, ataque.p)
	elif jeito != "" and has_method("_" + jeito):
		call("_" + jeito, raiva)
	else:
		_calmo()

# lado: 1 ou -1, pra que lado ele tomba.
func derrubar(lado: float) -> void:
	_caiu = 0.0
	_lado = lado

# As pernas cedem, tomba de lado, e a cabeça e o rabo chegam depois.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.34)
	alvo.merge({"alto": lerpf(-0.10, -0.535, u * u), "tomba": 1.45 * _lado * smoothstep(0.15, 1.0, u), "pesc": 0.1, "cab": 0.2, "boca": 0.22, "olho": 0.1, "orelha": 0.5, "rabo": -0.1, "flex": 0.12, "fole": 0.0}, true)
	pressa = 22.0

# Um lugar preso a uma junta, em que se pendura coisa.
func prender(junta: String) -> Node3D:
	if not _presos.has(junta) or not is_instance_valid(_presos[junta]):
		_presos[junta] = corpo.prender(junta)
	return _presos[junta]

# Onde a flecha que vem de `de` crava, contado do pé dele: [o que ela segue, ponto], ou [] se passou ao largo do desenho.
func onde_crava(de: Vector3, dir: Vector3) -> Array:
	var bateu := corpo.encostar(de, dir)
	return [prender(bateu[0]), bateu[1]] if not bateu.is_empty() else []

# ---------- o corpo
func montar(pai: Node3D) -> void:
	corpo = Esqueleto.new(modelo(), pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(FOLGA)
	_piv = corpo.casas()
	_pai = corpo.pais()
	for i in _piv.size():
		osso[corpo.nomes()[i]] = i
		_g.append(Transform3D(Basis(), _piv[i]))
	for nome_p: String in PERNAS:
		var q := Perna.new()
		q.frente = nome_p.begins_with("f")
		var l := nome_p.right(1)
		for o: String in (["umero_", "ante_", "mao_", "dedos_f_"] if q.frente else ["coxa_", "canela_", "jarrete_", "dedos_t_"]):
			q.ossos.append(osso[o + l])
		if q.frente:
			q.escapula = osso["escapula_" + l]
		q.coxa = _piv[q.ossos[0]].distance_to(_piv[q.ossos[1]])
		q.canela = _piv[q.ossos[1]].distance_to(_piv[q.ossos[2]])
		q.pe0 = _piv[q.ossos[3]]
		q.meta = _piv[q.ossos[2]] - q.pe0
		pernas.append(q)
	_k = sqrt(_piv[osso["coxa_e"]].y / QUADRIL)
	_rabo_longo = _piv[osso["rabo_1"]].distance_to(_piv[osso["rabo_fim"]])
	for nome_c: String in c:
		_cv[nome_c] = 0.0
	for k in 4:
		_rabo.append(Vector3.BACK)
		_rabo_v.append(Vector3.ZERO)

# Põe no lugar de uma vez, sem andar até lá.
func plantar(onde: Transform3D, chao: Callable) -> void:
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_rumo = onde.basis.get_euler().y
	for q in pernas:
		q.pe = _pisar(onde * q.pe0, q)
		q.u = 1.0
	for k in 4:
		_rabo[k] = onde.basis * (_piv[osso["rabo_%d" % (k + 2) if k < 3 else "rabo_fim"]] - _piv[osso["rabo_%d" % (k + 1)]]).normalized()
	_quadril_y = onde.origin.y

func _pisar(p: Vector3, q: Perna) -> Vector3:
	return Vector3(p.x, _chao.call(p.x, p.z, _onde.origin.y) + q.pe0.y, p.z)

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	dt = minf(dt, QUADRO)
	if dt <= 0.0:
		return
	_t += dt
	_dt = dt
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_vel = _vel.lerp(Vector3(vel.x, 0, vel.z), 1.0 - exp(-16.0 * dt))
	veloz = _vel.length()
	var rumo := onde.basis.get_euler().y
	_virou = lerpf(_virou, clampf(wrapf(rumo - _rumo, -PI, PI) / dt, -5.0, 5.0), 1.0 - exp(-10.0 * dt))
	_rumo = rumo
	_viver(dt)
	_canais(dt)
	_ritmar(dt)
	_andar(dt)
	_tronco(dt)
	for q in pernas:
		_perna(q)
	_cabeca(dt)
	_cauda(dt)
	corpo.vestir_pronto(_g)

# ---------- o tempo dos passos
func _ritmar(dt: float) -> void:
	var v := veloz / _k
	var folga := 0.18
	if v > troca[1] + (0.0 if qual == "galope" else folga):
		qual = "galope"
	elif v > troca[0] + (0.0 if qual != "passo" else folga * 0.5) and v < troca[1]:
		qual = "trote"
	elif v < troca[0]:
		qual = "passo"
	var volta := 0.0
	for nome: String in _peso:
		_peso[nome] = move_toward(_peso[nome], 1.0 if nome == qual else 0.0, dt * 4.5)
		volta += _peso[nome] * (andar[nome]["volta"][0] + andar[nome]["volta"][1] * v)
	volta /= maxf(0.01, _peso["passo"] + _peso["trote"] + _peso["galope"])
	_volta = volta / _k
	for i in 4:
		_toca[i] = move_toward(_toca[i], andar[qual]["toca"][i], dt * 1.8)
	var andava := _anda
	_anda = v > PARADO * (0.7 if _anda else 1.0) and not no_ar
	if _anda and not andava:  # sai com a pata que está mais pra trás
		var pior := 2
		for i in [2, 3]:
			if pernas[i].dz < pernas[pior].dz:
				pior = i
		fase = _toca[pior] + _mistura("chao") - 0.02
	if _anda:
		fase = fposmod(fase + _volta * dt, 1.0)
var _volta := 1.0

func _mistura(o_que: String) -> float:
	var soma := 0.0
	var tudo := 0.0
	for nome: String in _peso:
		soma += _peso[nome] * andar[nome][o_que]
		tudo += _peso[nome]
	return soma / maxf(0.01, tudo)

# Onde o pé descansa agora, no modelo.
func _descanso(i: int) -> Vector3:
	var q := pernas[i]
	var lado := signf(q.pe0.x)
	return q.pe0 + Vector3(lado * c["abre"] * (1.0 if q.frente else 0.5), 0, (c["frente"] if q.frente else c["tras"]) * _k * _k)

func _andar(dt: float) -> void:
	var chao := _mistura("chao")
	for i in 4:
		var q := pernas[i]
		var descanso := _descanso(i)
		if no_ar or c["tomba"] > 0.25:
			if not q.solta:
				q.no_corpo = _no * q.pe
			q.solta = true
			q.u = 0.0
			q.carga = lerpf(q.carga, 0.0, 1.0 - exp(-30.0 * dt))
			continue
		if q.solta:  # voltou pro chão: a da frente chega antes
			q.solta = false
			_levantar(q, 0.07 if q.frente else 0.13, 0.03)
		var tinha := q.mao
		q.mao = q.frente and c["maos"] > (0.15 if tinha else 0.3)
		if q.mao:
			q.u = 1.0
			q.carga = 0.0
			continue
		if tinha:  # desce a mão de onde ela está
			_levantar(q, 0.10, 0.02)
		var p := fposmod(fase - _toca[i], 1.0)
		if _anda:
			if p < chao:
				q.pode = true
			if q.u >= 1.0 and q.pode and p >= chao:
				_levantar(q, (1.0 - chao) / _volta, _mistura("alto") * _k * _k)
				q.pode = false
		elif q.u >= 1.0:
			q.pode = true
			var longe := _plano(_no * q.pe, descanso)
			var so_eu := pernas.all(func(o: Perna) -> bool: return o == q or o.u >= 0.75)
			var erro := ERRO * minf(1.0, _k * _k)
			var ja := pressa > 15.0 and longe > erro  # golpe: os dois da frente de uma vez
			if ja or so_eu and (longe > erro or _acerta == i):
				_levantar(q, 0.13 if ja else 0.22 if longe > 0.12 else 0.28, clampf(longe * 0.5, 0.035, 0.09) * minf(1.0, _k * _k))
				_acerta = -1
		if q.u < 1.0:
			q.u = minf(1.0, q.u + dt / q.dura)
			var falta := (1.0 - q.u) * q.dura
			var alvo_pe := _onde * descanso
			if _anda:
				alvo_pe += _vel * (falta + chao / _volta * 0.5)
			q.pra = _pisar(alvo_pe, q)
			var e := lerpf(q.u, q.u * q.u * (3.0 - 2.0 * q.u), 0.75)
			q.pe = q.de.lerp(q.pra, e)
			var sobe := q.pra.y - q.de.y
			q.pe.y = q.de.y + sobe * (smoothstep(0.0, 0.5, q.u) if sobe > 0 else smoothstep(0.45, 1.0, q.u)) + (q.alto + absf(sobe) * 0.12) * sin(PI * q.u)
			q.ponta = 1.0 * sin(PI * minf(1.0, q.u * 1.25)) * (1.0 - q.u) * minf(1.0, q.alto / 0.09) - 0.25 * sin(PI * q.u) * q.u
			q.carga = lerpf(q.carga, 0.0, 1.0 - exp(-30.0 * dt))
		else:
			q.ponta = lerpf(q.ponta, 0.0, 1.0 - exp(-30.0 * dt))
			q.carga = lerpf(q.carga, sin(PI * clampf(p / chao, 0.0, 1.0)) if _anda else 0.6, 1.0 - exp(-24.0 * dt))
		q.dz = (_no * q.pe).z - q.pe0.z

func _levantar(q: Perna, dura: float, alto: float) -> void:
	q.de = q.pe
	q.u = 0.0
	q.dura = dura
	q.alto = alto

func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---------- a pose
func _canais(dt: float) -> void:
	for nome: String in c:  # mola: chega rápido e assenta
		var a: float = alvo[nome]
		if absf(a - c[nome]) < 0.0001 and absf(_cv[nome]) < 0.001:
			continue
		var w := pressa * (1.7 if nome in ["olha", "cab", "torce", "boca", "orelha", "olho"] else 1.0)
		var passos := ceili(w * dt / 0.5)
		for n in passos:
			_cv[nome] += (w * w * (a - c[nome]) - 1.7 * w * _cv[nome]) * dt / passos
			c[nome] += _cv[nome] * dt / passos

# Pisca, mexe a orelha, muda o peso de perna: ninguém manda.
func _viver(dt: float) -> void:
	_folego += dt * (1.9 + 7.0 * smoothstep(1.5, 5.0, veloz)) * lerpf(1.0, 0.6, c["deitado"])
	_pisca_em -= dt
	if _pisca_em <= 0:
		_pisca = 0.16
		_pisca_em = 0.28 if sorte.randf() < 0.2 else sorte.randf_range(1.6, 4.5)
	_pisca = maxf(0.0, _pisca - dt)
	_orelha_em -= dt
	if _orelha_em <= 0:
		_treme_orelha[sorte.randi() % 2] = 0.45
		_orelha_em = sorte.randf_range(1.2, 4.0)
	for k in 2:
		_treme_orelha[k] = maxf(0.0, _treme_orelha[k] - dt)
	_pende_em -= dt
	if _pende_em <= 0:
		_pende = (-1.0 if _pende > 0 else 1.0) * sorte.randf_range(0.6, 1.0)
		_pende_em = sorte.randf_range(2.8, 5.5)
		_acerta = 2 if _pende < 0 else 3  # solta a de trás do lado que ficou leve
	if _anda or c["deitado"] > 0.3 or c["crista"] > 0.4 or no_ar:
		_acerta = -1

# ---------- o tronco
func _tronco(dt: float) -> void:
	var zh := _piv[osso["coxa_e"]].z
	var zs := _piv[osso["umero_e"]].z
	var solto := 1.0 - exp(-15.0 * dt)
	if veloz > 0.05 or not _onde.origin.is_equal_approx(_perguntou):  # parado, o chão é o mesmo
		_perguntou = _onde.origin
		# o peito sobe antes de chegar no degrau, e só desce depois que passa dele
		_chao_h = _rampa(zh, [-0.42, -0.14, 0.14, 0.42])
		_chao_s = maxf(_rampa(zs, [-0.30, 0.0, 0.32, 0.62]), _rampa(zs, [-0.52, -0.30, -0.08, 0.12]))
	var gh := _chao_h - _onde.origin.y
	var gs := _chao_s - _onde.origin.y
	_gh = gh if absf(gh - _gh) > 1.5 else lerpf(_gh, gh, solto)
	_gs = gs if absf(gs - _gs) > 1.5 else lerpf(_gs, gs, solto)
	var chao := _mistura("chao")
	var media := chao * 4.0 / PI if _anda else 1.2
	var amp := _mistura("sobe") * _k * _k * (1.0 if _anda else 0.0)
	var firme := 1.0 - exp(-22.0 * dt)
	var f := [pernas[0].carga, pernas[1].carga, pernas[2].carga, pernas[3].carga]
	_bob = _bob.lerp(Vector2(f[0] + f[1] - media, f[2] + f[3] - media) * amp, firme)
	var anda := smoothstep(0.1, 0.8, veloz) * (0.0 if no_ar else 1.0)
	var vivo: float = (1.0 - anda) * (1.0 - c["deitado"]) * (1.0 - minf(1.0, c["teso"]))
	_rola = _rola.lerp(Vector2(f[0] - f[1], f[2] - f[3]) * 0.055 * anda * (1.0 - 0.6 * _peso["galope"]) + Vector2(0.02, 0.055) * _pende * vivo, firme * (1.0 if _anda else 0.12))
	_torce = _torce.lerp(Vector2(pernas[1].dz - pernas[0].dz, pernas[3].dz - pernas[2].dz) * 0.24 * anda, firme)
	var junta := (pernas[2].dz + pernas[3].dz - pernas[0].dz - pernas[1].dz) * 0.5  # patas juntas embaixo: a espinha arqueia; esticado: ela abre
	_flex = lerpf(_flex, clampf(junta * _mistura("dobra") / (_k * _k), -0.30, 0.42) * anda, firme)
	var flex: float = _flex + c["flex"]
	var morro := clampf(-atan2(_gs - _gh, zs - zh), -0.80, 0.70)
	var ladeira := morro - (_bob.x - _bob.y) / (zs - zh)
	var tremor := sin(_t * 47.0) * treme
	var vira := clampf(_virou * 0.07, -0.22, 0.22)
	var lombo := _piv[osso["lombo"]]
	_desce = lerpf(_desce, clampf(_desce + _curta, 0.0, 0.10 * _k * _k) if _curta > 0.0 else 0.0, 1.0 - exp(-(30.0 if _curta > 0.0 else 7.0) * dt))
	_curta = 0.0
	var voa := _anda and pernas.all(func(q: Perna) -> bool: return not q.no_chao())
	_salto = lerpf(_salto, _mistura("salta") * _k * _k if voa else 0.0, 1.0 - exp(-(16.0 if voa else 11.0) * dt))
	var mexe := Vector3(c["lado"] + _pende * 0.022 * vivo + (f[0] + f[2] - f[1] - f[3]) * 0.008 * anda, 0.0, c["avanca"] + sin(_t * 0.7) * 0.006 * vivo) * _k * _k
	var centro := Vector3(0, lombo.y + minf(_gh, _gs) + (zs - zh) * 0.5 * sin(absf(morro)) + (_bob.x + _bob.y) * 0.5 + c["alto"] * _k * _k + absf(flex) * 0.05 * (1.0 if flex > 0 else -0.4) - 0.02 * _peso["galope"] * anda - _desce + _salto, lombo.z) + mexe
	var raiz := Basis(Vector3.UP, sin(_t * 8.0) * treme * 0.6) * Basis(Vector3.RIGHT, ladeira + c["inclina"] + tremor * 0.5) * Basis(Vector3.BACK, c["tomba"])
	_g[osso["lombo"]] = Transform3D(raiz, centro)
	_junta("quadril", Basis(Vector3.UP, _torce.y - vira) * Basis(Vector3.RIGHT, -flex) * Basis(Vector3.BACK, _rola.y + tremor * 0.4))
	_junta("peito", Basis(Vector3.UP, _torce.x + vira) * Basis(Vector3.RIGHT, flex * 0.8) * Basis(Vector3.BACK, _rola.x))
	var ar: float = 1.0 + sin(_folego) * lerpf(0.030, 0.045, c["deitado"]) * c["fole"] + 0.13 * c["crista"]
	_junta("costelas", Basis.from_scale(Vector3(ar, ar, 1.0)))
	_junta("crista", Basis())
	_g[osso["crista"]].origin -= _g[osso["peito"]].basis.y * 0.040 * _k * _k * (1.0 - c["crista"])

func _junta(nome: String, giro: Basis) -> void:
	var i: int = osso[nome]
	var pai := _g[_pai[i]]
	_g[i] = Transform3D(pai.basis * giro, pai * (_piv[i] - _piv[_pai[i]]))

# A altura do chão embaixo de um ponto do corpo, alisada: degrau vira ladeira.
func _rampa(z: float, onde: Array) -> float:
	var soma := 0.0
	for k: float in onde:
		var p := _onde * Vector3(0, 0, z + k * _k)
		soma += _chao.call(p.x, p.z, _onde.origin.y)
	return soma / 4.0

# ---------- as pernas
func _perna(q: Perna) -> void:
	var raiz := _g[osso["lombo"]]
	var tronco := raiz * Transform3D(Basis(), -_piv[osso["lombo"]])
	var pe: Vector3
	if q.solta:
		pe = tronco * (q.pe0 + (ar_frente if q.frente else ar_tras) * _k * _k * (1.0 if no_ar else 0.35) + Vector3(0, 0.0 if no_ar else 0.06, 0))
		pe = q.no_corpo.lerp(pe, 1.0 - exp(-48.0 * _dt))
		q.no_corpo = pe
		q.pe = _onde * pe
		q.dz = pe.z - q.pe0.z
		q.ponta = lerpf(q.ponta, 0.5 if q.frente else 1.1, 0.3)
	else:
		pe = _no * q.pe
		if q == pernas[0] and c["pata"] > 0.02:  # em guarda, uma pata fica no ar
			pe += Vector3(0, 0.15 * c["pata"], c["raspa"]) * _k * _k
			q.ponta = 0.9 * c["pata"]
		if q.mao:  # sentado nas de trás: as da frente vão junto com o peito
			pe = (_no * q.pe).lerp(tronco * (q.pe0 + Vector3(-signf(q.pe0.x) * 0.02, 0.30, 0.16) * _k * _k), 1.0 - exp(-14.0 * _dt))
			q.pe = _onde * pe
			q.ponta = 0.9 * c["maos"]
	if q.frente:  # a escápula desliza por cima das costelas
		var e := q.escapula
		var peito := _g[_pai[e]]
		var leva := clampf(q.dz * 0.95 / (_k * _k), -0.5, 0.5)
		var i_e := e
		_g[i_e] = Transform3D(peito.basis * Basis(Vector3.RIGHT, -leva), peito * (_piv[e] - _piv[_pai[e]] + Vector3(0, (q.carga - 0.5) * 0.026 * _k * _k, 0)))
	var pai := _g[_pai[q.ossos[0]]]
	var quadril := pai * (_piv[q.ossos[0]] - _piv[_pai[q.ossos[0]]])
	var teto := quadril.y - 0.17 * _k * _k  # pé nenhum passa por cima do próprio ombro
	if pe.y > teto and not q.solta:
		if q.no_chao() and _anda:
			_levantar(q, 0.16, 0.05)
			q.pode = false
		pe.y = teto
	var x := tronco.basis.x
	# quanto o pé se levanta no calcanhar: pra trás, empurra; no ar, dobra
	var dobra := 0.0
	if q.solta:
		dobra = 0.5
	elif q.u < 1.0:
		dobra = (1.15 if q.frente else 0.85) * sin(PI * pow(q.u, 0.8)) * minf(1.0, q.alto / 0.09) - q.dz * 0.9
	else:
		dobra = clampf(-q.dz * 1.25 / (_k * _k), -0.30, 0.75)
	if q == pernas[0]:
		dobra += 1.0 * c["pata"]
	var deita: float = c["deitado"] * (1.38 if q.frente else 1.42)
	dobra = lerpf(dobra, -deita, minf(1.0, c["deitado"]))
	var alcance := (q.coxa + q.canela) * 0.995
	var reto := atan2(quadril.z - pe.z, quadril.y - pe.y) - atan2(q.meta.z, q.meta.y)
	var jarrete := pe
	var gira := tronco.basis if q.solta else Basis()
	for k in 6:
		jarrete = pe + gira * (Basis(Vector3.RIGHT, lerpf(dobra, reto, k / 5.0)) * q.meta)
		if jarrete.distance_to(quadril) <= alcance:
			break
	var falta := jarrete - quadril
	var longe := falta.length()
	if q.no_chao() or q.u > 0.8 and not q.solta:
		_curta = maxf(_curta, longe - alcance)
	if q.no_chao() and longe > alcance and longe < alcance * ESTICA:  # um tico além: a pele estica, e a pata fica
		alcance = longe
	if longe > alcance:  # perna curta: o pé sai do chão antes da hora
		var puxa := falta * (1.0 - alcance / longe)
		if q.no_chao():
			q.pode = true
			if _anda:
				_levantar(q, (1.0 - _mistura("chao")) / _volta, _mistura("alto") * _k * _k)
				q.pode = false
		jarrete -= puxa
		pe -= puxa
		falta = jarrete - quadril
		longe = alcance
	longe = maxf(longe, absf(q.coxa - q.canela) + 0.01)
	var d := falta.normalized()
	var polo := tronco.basis.z * (-1.0 if q.frente else 1.0)
	polo = (polo - d * polo.dot(d)).normalized()
	var cosseno := clampf((q.coxa * q.coxa + longe * longe - q.canela * q.canela) / (2.0 * q.coxa * longe), -1.0, 1.0)
	var joelho := quadril + d * q.coxa * maxf(cosseno, longe / (q.coxa + q.canela)) + polo * q.coxa * sqrt(1.0 - cosseno * cosseno)
	_g[q.ossos[0]] = Transform3D(_vira(_piv[q.ossos[1]] - _piv[q.ossos[0]], joelho - quadril, x), quadril)
	_g[q.ossos[1]] = Transform3D(_vira(_piv[q.ossos[2]] - _piv[q.ossos[1]], jarrete - joelho, x), joelho)
	_g[q.ossos[2]] = Transform3D(_vira(-q.meta, pe - jarrete, x), jarrete)
	_g[q.ossos[3]] = Transform3D(gira * Basis(Vector3.RIGHT, q.ponta), pe)

# O giro que leva o osso da direção de descanso pra nova, sem torcer em volta dele.
func _vira(antes: Vector3, agora: Vector3, x: Vector3) -> Basis:
	return _moldura(agora, x) * _moldura(antes, Vector3.RIGHT).transposed()

func _moldura(d: Vector3, x: Vector3) -> Basis:
	var y := d.normalized()
	var xx := (x - y * x.dot(y)).normalized()
	return Basis(xx, y, xx.cross(y))

# ---------- cabeça: olha pra onde quer, e o balanço do corpo não chega nela
func _cabeca(dt: float) -> void:
	var anda := smoothstep(0.1, 0.8, veloz) * (0.0 if no_ar else 1.0)
	var peito := _g[osso["peito"]].basis.get_euler(EULER_ORDER_YXZ)
	var pesc: float = c["pesc"] + _mistura("pesc") * anda * (1.0 - minf(1.0, absf(c["pesc"]))) + _bob.x * 1.6 / (_k * _k)
	var olha: float = c["olha"] + clampf(_virou * 0.13, -0.4, 0.4)
	var solta: float = clampf(c["tomba"], 0.0, 1.0)  # caindo, vai com o corpo
	var tronco := _g[osso["peito"]].basis
	var giros := [["pescoco", Vector3(pesc + peito.x * 0.35, peito.y * 0.6 + olha * 0.35, peito.z * 0.5)], ["nuca", Vector3(pesc * 1.12 + peito.x * 0.12, peito.y * 0.3 + olha * 0.7, 0)],
		["cabeca", Vector3(c["cab"] + peito.x * 0.05 + sin(_t * 47.0 + 1.0) * treme * 0.35, olha, c["torce"])]]
	for par: Array in giros:
		var i: int = osso[par[0]]
		var b := Basis.from_euler(par[1], EULER_ORDER_YXZ)
		if solta > 0.0:
			b = Basis(Quaternion(b.orthonormalized()).slerp(Quaternion((tronco * Basis(Vector3.RIGHT, 0.25)).orthonormalized()), solta))
		_g[i] = Transform3D(b, _g[_pai[i]] * (_piv[i] - _piv[_pai[i]]))
	var cab := _g[osso["cabeca"]].basis
	_junta("mandibula", Basis(Vector3.RIGHT, maxf(0.0, c["boca"])))
	var fecha := sin(PI * clampf(_pisca / 0.16, 0.0, 1.0))
	_junta("olhos", Basis.from_scale(Vector3(1.0, maxf(0.06, clampf(c["olho"], 0.0, 1.15) * (1.0 - fecha)), 1.0)))
	# a orelha fica pra trás quando a cabeça mexe
	var mexeu := (cab * _cab_antes.transposed()).get_euler() / dt
	_cab_antes = cab
	_orelha_lag += (Vector2(-mexeu.x * 0.10 - _bob.x * 9.0, -mexeu.y * 0.07) - _orelha_lag) * (1.0 - exp(-14.0 * dt))
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		var tique := sin(_treme_orelha[k] * 42.0) * 0.30 * smoothstep(0.0, 0.2, _treme_orelha[k])
		_junta("orelha_" + ("e" if k == 0 else "d"), Basis(Vector3.RIGHT, -clampf(c["orelha"], -0.3, 1.1) * 1.05 + clampf(_orelha_lag.x, -0.45, 0.35)) * Basis(Vector3.BACK, -lado * maxf(0.0, c["orelha"]) * 0.30 + clampf(_orelha_lag.y, -0.3, 0.3) + tique))

# ---------- rabo: cada gomo é uma mola que persegue o anterior
func _cauda(dt: float) -> void:
	var quadril := _g[osso["quadril"]]
	var antes := quadril.basis
	var anda := smoothstep(0.1, 0.8, veloz)
	var sobe: float = c["rabo"] + _mistura("rabo") * anda
	var y := (_onde * quadril.origin).y
	var vy := clampf((y - _quadril_y) / dt, -1.6, 1.6)
	_quadril_y = y
	var ponto := quadril * (_piv[osso["rabo_1"]] - _piv[osso["quadril"]])
	var ponta := _onde * (ponto + (_no.basis * _rabo[1]) * _rabo_longo)
	var barranco: float = _chao.call(ponta.x, ponta.z, _onde.origin.y) - ponta.y
	_foge = lerpf(_foge, clampf((barranco + 0.15) * 3.0, 0.0, 1.6), 1.0 - exp(-(26.0 if barranco > -0.15 else 5.0) * dt))
	sobe += _foge
	for k in 4:
		var i: int = osso["rabo_%d" % (k + 1)]
		var fim: int = osso["rabo_%d" % (k + 2)] if k < 3 else osso["rabo_fim"]
		var osso_dele := _piv[fim] - _piv[i]
		var balanca: float = c["abana"] * (0.5 if k == 0 else 0.35) + sin(_t * (1.3 + 2.0 * anda) - k * 0.8) * (0.05 + 0.03 * k) * (1.0 - 0.8 * minf(1.0, c["teso"])) - _torce.y * 0.5
		var quer := (_onde.basis * antes * Basis(Vector3.UP, -balanca) * Basis(Vector3.RIGHT, sobe * [0.9, 0.35, 0.15, 0.1][k]) * osso_dele).normalized()
		quer = (quer + Vector3(0, -vy * 0.05 * (k + 1), 0)).normalized()
		var w: float = [20.0, 16.0, 13.0, 11.0][k] * (1.0 + 0.6 * c["teso"])
		var partes := ceili(dt / 0.012)
		for n in partes:
			_rabo_v[k] += ((quer - _rabo[k]) * w * w - _rabo_v[k] * w) * dt / partes
			_rabo[k] = (_rabo[k] + _rabo_v[k] * dt / partes).normalized()
		var torto := _rabo[k].dot(quer)
		if torto < 0.72:  # não quebra: no máximo uns 45 graus de atraso
			_rabo[k] = _rabo[k].slerp(quer, 0.5).normalized()
		var agora := (_no.basis * _rabo[k]).normalized()
		var vinha := (antes * osso_dele).normalized()
		var giro := Basis(Quaternion(vinha, agora)) * antes if vinha.dot(agora) > -0.99 else antes
		_g[i] = Transform3D(giro.orthonormalized(), ponto)
		ponto = _g[i] * osso_dele
		antes = _g[i].basis
	_g[osso["rabo_fim"]] = Transform3D(antes, ponto)
