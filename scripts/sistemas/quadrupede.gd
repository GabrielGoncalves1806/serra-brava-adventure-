extends CorpoVivo
class_name Quadrupede
# O corpo vivo de um bicho de quatro patas (CorpoVivo). Serve pra qualquer um da família: as medidas saem dos ossos dele, o jeito de andar de `andar`, e as poses de quem estende.
# Quem estende diz de que modelo é e desenha as poses.

const PERNAS := ["f_e", "f_d", "t_e", "t_d"]  # da frente e de trás; "e" é a esquerda dele, +X
const RABO_SOBE: Array[float] = [0.9, 0.35, 0.15, 0.1]     # de cada gomo: quanto do gesto é dele
const RABO_DURO: Array[float] = [20.0, 16.0, 13.0, 11.0]   # e quão depressa persegue o anterior
var _o_lombo := 0
var _o_quadril := 0
var _o_peito := 0
var _o_costelas := 0
var _o_crista := 0
var _o_pescoco := 0
var _o_nuca := 0
var _o_cabeca := 0
var _o_mandibula := 0
var _o_olhos := 0
var _o_orelha := PackedInt32Array()  # esquerda, direita
var _o_rabo := PackedInt32Array()    # os quatro gomos, e o fim
var _z_quadril := 0.0
var _z_ombro := 0.0
var _rabo_longo := 0.4
var _gh := 0.0                       # o chão sob o quadril e sob o ombro
var _gs := 0.0
var _chao_h := 0.0
var _chao_s := 0.0
var _bob := Vector2.ZERO             # x frente, y trás
var _rola := Vector2.ZERO
var _torce := Vector2.ZERO
var _flex := 0.0
# os canais da pose: valor, velocidade e alvo
const CALMO := {"alto": 0.0, "inclina": 0.0, "avanca": 0.0, "lado": 0.0, "pesc": 0.0, "cab": 0.04, "olha": 0.0, "torce": 0.0, "boca": 0.0, "orelha": 0.0, "rabo": 0.0, "abana": 0.0, "crista": 0.0, "olho": 1.0,
	"frente": 0.0, "tras": 0.0, "abre": 0.0, "flex": 0.0, "tomba": 0.0, "deitado": 0.0, "pata": 0.0, "raspa": 0.0, "maos": 0.0, "teso": 0.0, "fole": 1.0}
const LIGEIROS := {"olha": true, "cab": true, "torce": true, "boca": true, "orelha": true, "olho": true}  # a cabeça chega antes do corpo
var c := CALMO.duplicate()
var _cv := {}                        # a velocidade dos que estão se mexendo
var ar_frente := Vector3(0, 0.33, 0.58)  # onde ficam os pés no salto, contado do lugar de descanso
var ar_tras := Vector3(0, 0.14, -0.40)
# vida própria
var _treme_orelha := [0.0, 0.0]
var _orelha_em := 1.5
var _orelha_lag := Vector2.ZERO
var _pende := 0.0                    # pra que lado descansa o peso
var _pende_em := 2.0
var _rabo: Array[Vector3] = []       # a direção de cada gomo, no mundo
var _rabo_v: Array[Vector3] = []
var _quadril_y := 0.0
var _foge := 0.0                     # rad: o rabo que ia entrar no barranco sobe
var _cab_antes := Basis()

func _init() -> void:
	_toca = [0.25, 0.75, 0.0, 0.5]
	andar = {
		"passo": {"toca": [0.25, 0.75, 0.0, 0.5], "chao": 0.63, "volta": [0.75, 0.62], "alto": 0.065, "sobe": 0.022, "salta": 0.0, "dobra": 0.10, "pesc": 0.26, "rabo": 0.05},
		"trote": {"toca": [0.5, 1.0, 0.0, 0.5], "chao": 0.45, "volta": [1.2, 0.5], "alto": 0.10, "sobe": -0.040, "salta": 0.0, "dobra": 0.15, "pesc": 0.14, "rabo": 0.22},
		"galope": {"toca": [0.60, 0.47, 0.0, 0.13], "chao": 0.29, "volta": [1.60, 0.18], "alto": 0.15, "sobe": -0.062, "salta": 0.0, "dobra": 1.15, "pesc": 0.34, "rabo": 0.42},
	}

func _tombado() -> bool:
	return c["tomba"] > 0.25

# Sentado, a da frente fica no peito.
func _ocupada(q: Perna) -> bool:
	var tinha := q.mao
	q.mao = c["maos"] > (0.15 if tinha else 0.3)
	if q.mao:
		q.u = 1.0
		q.carga = 0.0
	elif tinha:  # desce a mão de onde ela está
		_levantar(q, 0.10, 0.02)
	return q.mao

# Parado, em paz, com as quatro no chão: um quadro a menos não se nota.
func quieto() -> bool:
	return veloz < 0.05 and jeito in ["", "pasta", "deita"] and _caiu < 0.0 and not no_ar and pernas.all(func(q: Perna) -> bool: return q.u >= 1.0)

# As pernas cedem, tomba de lado, e a cabeça e o rabo chegam depois.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.34)
	alvo.merge({"alto": lerpf(-0.10, -0.535, u * u), "tomba": 1.45 * _lado * smoothstep(0.15, 1.0, u), "pesc": 0.1, "cab": 0.2, "boca": 0.22, "olho": 0.1, "orelha": 0.5, "rabo": -0.1, "flex": 0.12, "fole": 0.0}, true)
	pressa = 22.0

# Preso na teia: encolhe dentro dela e se contorce, de pé firme.
func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.6))
	alvo.merge({"alto": -0.06 - 0.03 * puxa, "lado": sin(_t * 13.0) * (0.012 + 0.030 * puxa), "inclina": sin(_t * 6.5) * 0.05, "avanca": -0.02, "pesc": 0.06, "cab": 0.10, "torce": sin(_t * 13.0 + 0.8) * (0.08 + 0.20 * puxa), "olha": sin(_t * 6.5) * 0.18, "orelha": 1.0,
		"boca": 0.10 + 0.16 * puxa, "olho": 1.12, "rabo": -0.2, "abana": sin(_t * 13.0) * 0.4, "crista": 0.6, "teso": 0.4, "flex": 0.10, "fole": 1.6}, true)
	treme = 0.008 + 0.012 * puxa
	pressa = 12.0

# ---------- o corpo
func montar(pai: Node3D) -> void:
	super(pai)
	_o_lombo = osso["lombo"]
	_o_quadril = osso["quadril"]
	_o_peito = osso["peito"]
	_o_costelas = osso["costelas"]
	_o_crista = osso["crista"]
	_o_pescoco = osso["pescoco"]
	_o_nuca = osso["nuca"]
	_o_cabeca = osso["cabeca"]
	_o_mandibula = osso["mandibula"]
	_o_olhos = osso["olhos"]
	_o_orelha = [osso["orelha_e"], osso["orelha_d"]]
	_o_rabo = [osso["rabo_1"], osso["rabo_2"], osso["rabo_3"], osso["rabo_4"], osso["rabo_fim"]]
	_z_quadril = _piv[osso["coxa_e"]].z
	_z_ombro = _piv[osso["umero_e"]].z
	for nome_p: String in PERNAS:
		var l := nome_p.right(1)
		var q := _nova_perna((["umero_", "ante_", "mao_", "dedos_f_"] if nome_p.begins_with("f") else ["coxa_", "canela_", "jarrete_", "dedos_t_"]).map(func(o: String) -> String: return o + l))
		q.frente = nome_p.begins_with("f")
		if q.frente:
			q.escapula = osso["escapula_" + l]
	_rabo_longo = _piv[osso["rabo_1"]].distance_to(_piv[osso["rabo_fim"]])
	for k in 4:
		_rabo.append(Vector3.BACK)
		_rabo_v.append(Vector3.ZERO)

func plantar(onde: Transform3D, chao: Callable) -> void:
	super(onde, chao)
	for k in 4:
		_rabo[k] = onde.basis * (_piv[osso["rabo_%d" % (k + 2) if k < 3 else "rabo_fim"]] - _piv[osso["rabo_%d" % (k + 1)]]).normalized()
	_quadril_y = onde.origin.y

# Onde o pé descansa agora, no modelo.
func _descanso(i: int) -> Vector3:
	var q := pernas[i]
	var lado := signf(q.pe0.x)
	return q.pe0 + Vector3(lado * c["abre"] * (1.0 if q.frente else 0.5), 0, (c["frente"] if q.frente else c["tras"]) * _k2)

# ---------- a pose
func _canais(dt: float) -> void:
	for nome: String in alvo:
		_mola(nome, alvo[nome], dt)
	for nome: String in _cv.keys():
		if not alvo.has(nome):
			_mola(nome, CALMO[nome], dt)

# Chega rápido e assenta. Só sai da lista quem assentou no CALMO: o resto ainda tem pra onde voltar.
func _mola(nome: String, a: float, dt: float) -> void:
	var x: float = c[nome]
	var v: float = _cv.get(nome, 0.0)
	if absf(a - x) < 0.0001 and absf(v) < 0.001:
		if a == CALMO[nome]:
			_cv.erase(nome)
		return
	var w := pressa * (1.7 if LIGEIROS.has(nome) else 1.0)
	var passos := ceili(w * dt / 0.5)
	var h := dt / passos
	for n in passos:
		v += (w * w * (a - x) - 1.7 * w * v) * h
		x += v * h
	_cv[nome] = v
	c[nome] = x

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
	var zh := _z_quadril
	var zs := _z_ombro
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
	var chao := _m_chao
	var media := chao * 4.0 / PI if _anda else 1.2
	var amp := _m_sobe if _anda else 0.0
	var firme := 1.0 - exp(-22.0 * dt)
	var f := [pernas[0].carga, pernas[1].carga, pernas[2].carga, pernas[3].carga]
	_bob = _bob.lerp(Vector2(f[0] + f[1] - media, f[2] + f[3] - media) * amp, firme)
	var anda := smoothstep(0.1, 0.8, veloz) * (0.0 if no_ar else 1.0)
	var vivo: float = (1.0 - anda) * (1.0 - c["deitado"]) * (1.0 - minf(1.0, c["teso"]))
	_rola = _rola.lerp(Vector2(f[0] - f[1], f[2] - f[3]) * 0.055 * anda * (1.0 - 0.6 * _galopa) + Vector2(0.02, 0.055) * _pende * vivo, firme * (1.0 if _anda else 0.12))
	_torce = _torce.lerp(Vector2(pernas[1].dz - pernas[0].dz, pernas[3].dz - pernas[2].dz) * 0.24 * anda, firme)
	var junta := (pernas[2].dz + pernas[3].dz - pernas[0].dz - pernas[1].dz) * 0.5  # patas juntas embaixo: a espinha arqueia; esticado: ela abre
	_flex = lerpf(_flex, clampf(junta * _m_dobra, -0.30, 0.42) * anda, firme)
	var flex: float = _flex + c["flex"]
	var morro := clampf(-atan2(_gs - _gh, zs - zh), -0.80, 0.70)
	var ladeira := morro - (_bob.x - _bob.y) / (zs - zh)
	var tremor := sin(_t * 47.0) * treme
	var vira := clampf(_virou * 0.07, -0.22, 0.22)
	var lombo := _piv[_o_lombo]
	_desce = lerpf(_desce, clampf(_desce + _curta, 0.0, 0.10 * _k2) if _curta > 0.0 else 0.0, 1.0 - exp(-(30.0 if _curta > 0.0 else 7.0) * dt))
	_curta = 0.0
	var voa := _anda and not (pernas[0].no_chao() or pernas[1].no_chao() or pernas[2].no_chao() or pernas[3].no_chao())
	_salto = lerpf(_salto, _m_salta if voa else 0.0, 1.0 - exp(-(16.0 if voa else 11.0) * dt))
	var mexe := Vector3(c["lado"] + _pende * 0.022 * vivo + (f[0] + f[2] - f[1] - f[3]) * 0.008 * anda, 0.0, c["avanca"] + sin(_t * 0.7) * 0.006 * vivo) * _k2
	var centro := Vector3(0, lombo.y + minf(_gh, _gs) + (zs - zh) * 0.5 * sin(absf(morro)) + (_bob.x + _bob.y) * 0.5 + c["alto"] * _k2 + absf(flex) * 0.05 * (1.0 if flex > 0 else -0.4) - 0.02 * _galopa * anda - _desce + _salto, lombo.z) + mexe
	var raiz := Basis(Vector3.UP, sin(_t * 8.0) * treme * 0.6) * Basis(Vector3.RIGHT, ladeira + c["inclina"] + tremor * 0.5) * Basis(Vector3.BACK, c["tomba"])
	_g[_o_lombo] = Transform3D(raiz, centro)
	_junta(_o_quadril, Basis(Vector3.UP, _torce.y - vira) * Basis(Vector3.RIGHT, -flex) * Basis(Vector3.BACK, _rola.y + tremor * 0.4))
	_junta(_o_peito, Basis(Vector3.UP, _torce.x + vira) * Basis(Vector3.RIGHT, flex * 0.8) * Basis(Vector3.BACK, _rola.x))
	var ar: float = 1.0 + sin(_folego) * lerpf(0.030, 0.045, c["deitado"]) * c["fole"] + 0.13 * c["crista"]
	_junta(_o_costelas, Basis.from_scale(Vector3(ar, ar, 1.0)))
	_junta(_o_crista, Basis())
	_g[_o_crista].origin -= _g[_o_peito].basis.y * 0.040 * _k2 * (1.0 - c["crista"])

# ---------- as pernas
func _perna(q: Perna) -> void:
	var raiz := _g[_o_lombo]
	var tronco := raiz.translated_local(-_piv[_o_lombo])
	var pe: Vector3
	if q.solta:
		pe = tronco * (q.pe0 + (ar_frente if q.frente else ar_tras) * _k2 * (1.0 if no_ar else 0.35) + Vector3(0, 0.0 if no_ar else 0.06, 0))
		pe = q.no_corpo.lerp(pe, 1.0 - exp(-48.0 * _dt))
		q.no_corpo = pe
		q.pe = _onde * pe
		q.dz = pe.z - q.pe0.z
		q.ponta = lerpf(q.ponta, 0.5 if q.frente else 1.1, 0.3)
	else:
		pe = _no * q.pe
		if q == pernas[0] and c["pata"] > 0.02:  # em guarda, uma pata fica no ar
			pe += Vector3(0, 0.15 * c["pata"], c["raspa"]) * _k2
			q.ponta = 0.9 * c["pata"]
		if q.mao:  # sentado nas de trás: as da frente vão junto com o peito
			pe = (_no * q.pe).lerp(tronco * (q.pe0 + Vector3(-signf(q.pe0.x) * 0.02, 0.30, 0.16) * _k2), 1.0 - exp(-14.0 * _dt))
			q.pe = _onde * pe
			q.ponta = 0.9 * c["maos"]
	if q.frente:  # a escápula desliza por cima das costelas
		var e := q.escapula
		var peito := _g[_pai[e]]
		var leva := clampf(q.dz * 0.95 / _k2, -0.5, 0.5)
		_g[e] = Transform3D(peito.basis * Basis(Vector3.RIGHT, -leva), peito * (_sai[e] + Vector3(0, (q.carga - 0.5) * 0.026 * _k2, 0)))
	var pai := _g[_pai[q.ossos[0]]]
	var quadril := pai * (_sai[q.ossos[0]])
	var teto := quadril.y - 0.17 * _k2  # pé nenhum passa por cima do próprio ombro
	if pe.y > teto and not q.solta:
		if q.no_chao() and _anda:
			_levantar(q, 0.16, 0.05)
			q.pode = false
		pe.y = teto
	# quanto o pé se levanta no calcanhar: pra trás, empurra; no ar, dobra
	var dobra := 0.0
	if q.solta:
		dobra = 0.5
	elif q.u < 1.0:
		dobra = (1.15 if q.frente else 0.85) * sin(PI * pow(q.u, 0.8)) * minf(1.0, q.alto / 0.09) - q.dz * 0.9
	else:
		dobra = clampf(-q.dz * 1.25 / _k2, -0.30, 0.75)
	if q == pernas[0]:
		dobra += 1.0 * c["pata"]
	var deita: float = c["deitado"] * (1.38 if q.frente else 1.42)
	dobra = lerpf(dobra, -deita, minf(1.0, c["deitado"]))
	_dobrar(q, pe, dobra, quadril, tronco.basis, tronco.basis if q.solta else Basis(), tronco.basis.z * (-1.0 if q.frente else 1.0))

# ---------- cabeça: olha pra onde quer, e o balanço do corpo não chega nela
func _cabeca(dt: float) -> void:
	var anda := smoothstep(0.1, 0.8, veloz) * (0.0 if no_ar else 1.0)
	var peito := _g[_o_peito].basis.get_euler(EULER_ORDER_YXZ)
	var pesc: float = c["pesc"] + _m["pesc"] * anda * (1.0 - minf(1.0, absf(c["pesc"]))) + _bob.x * 1.6 / _k2
	var olha: float = c["olha"] + clampf(_virou * 0.13, -0.4, 0.4)
	var solta: float = clampf(c["tomba"], 0.0, 1.0)  # caindo, vai com o corpo
	var tronco := _g[_o_peito].basis
	_erguer(_o_pescoco, Vector3(pesc + peito.x * 0.35, peito.y * 0.6 + olha * 0.35, peito.z * 0.5), solta, tronco)
	_erguer(_o_nuca, Vector3(pesc * 1.12 + peito.x * 0.12, peito.y * 0.3 + olha * 0.7, 0), solta, tronco)
	_erguer(_o_cabeca, Vector3(c["cab"] + peito.x * 0.05 + sin(_t * 47.0 + 1.0) * treme * 0.35, olha, c["torce"]), solta, tronco)
	var cab := _g[_o_cabeca].basis
	_junta(_o_mandibula, Basis(Vector3.RIGHT, maxf(0.0, c["boca"])))
	var fecha := sin(PI * clampf(_pisca / 0.16, 0.0, 1.0))
	_junta(_o_olhos, Basis.from_scale(Vector3(1.0, maxf(0.06, clampf(c["olho"], 0.0, 1.15) * (1.0 - fecha)), 1.0)))
	# a orelha fica pra trás quando a cabeça mexe
	var mexeu := (cab * _cab_antes.transposed()).get_euler() / dt
	_cab_antes = cab
	_orelha_lag += (Vector2(-mexeu.x * 0.10 - _bob.x * 9.0, -mexeu.y * 0.07) - _orelha_lag) * (1.0 - exp(-14.0 * dt))
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		var tique := sin(_treme_orelha[k] * 42.0) * 0.30 * smoothstep(0.0, 0.2, _treme_orelha[k])
		_junta(_o_orelha[k], Basis(Vector3.RIGHT, -clampf(c["orelha"], -0.3, 1.1) * 1.05 + clampf(_orelha_lag.x, -0.45, 0.35)) * Basis(Vector3.BACK, -lado * maxf(0.0, c["orelha"]) * 0.30 + clampf(_orelha_lag.y, -0.3, 0.3) + tique))

# giro = contado do bicho, e não do osso de trás; solta = quanto vai largado com o corpo.
func _erguer(i: int, giro: Vector3, solta: float, tronco: Basis) -> void:
	var b := Basis.from_euler(giro, EULER_ORDER_YXZ)
	if solta > 0.0:
		b = Basis(Quaternion(b.orthonormalized()).slerp(Quaternion((tronco * Basis(Vector3.RIGHT, 0.25)).orthonormalized()), solta))
	_g[i] = Transform3D(b, _g[_pai[i]] * _sai[i])

# ---------- rabo: cada gomo é uma mola que persegue o anterior
func _cauda(dt: float) -> void:
	var quadril := _g[_o_quadril]
	var antes := quadril.basis
	var anda := smoothstep(0.1, 0.8, veloz)
	var sobe: float = c["rabo"] + _m["rabo"] * anda
	var y := (_onde * quadril.origin).y
	var vy := clampf((y - _quadril_y) / dt, -1.6, 1.6)
	_quadril_y = y
	var ponto := quadril * _sai[_o_rabo[0]]
	var ponta := _onde * (ponto + (_no.basis * _rabo[1]) * _rabo_longo)
	var barranco: float = _chao.call(ponta.x, ponta.z, _onde.origin.y) - ponta.y
	_foge = lerpf(_foge, clampf((barranco + 0.15) * 3.0, 0.0, 1.6), 1.0 - exp(-(26.0 if barranco > -0.15 else 5.0) * dt))
	sobe += _foge
	for k in 4:
		var i := _o_rabo[k]
		var osso_dele := _sai[_o_rabo[k + 1]]
		var balanca: float = c["abana"] * (0.5 if k == 0 else 0.35) + sin(_t * (1.3 + 2.0 * anda) - k * 0.8) * (0.05 + 0.03 * k) * (1.0 - 0.8 * minf(1.0, c["teso"])) - _torce.y * 0.5
		var quer := (_onde.basis * antes * Basis(Vector3.UP, -balanca) * Basis(Vector3.RIGHT, sobe * RABO_SOBE[k]) * osso_dele).normalized()
		quer = (quer + Vector3(0, -vy * 0.05 * (k + 1), 0)).normalized()
		var w: float = RABO_DURO[k] * (1.0 + 0.6 * c["teso"])
		var partes := ceili(dt / 0.012)
		var h := dt / partes
		var aponta := _rabo[k]
		var v := _rabo_v[k]
		for n in partes:
			v += ((quer - aponta) * w * w - v * w) * h
			aponta = (aponta + v * h).normalized()
		if aponta.dot(quer) < 0.72:  # não quebra: no máximo uns 45 graus de atraso
			aponta = aponta.slerp(quer, 0.5).normalized()
		_rabo[k] = aponta
		_rabo_v[k] = v
		var agora := (_no.basis * aponta).normalized()
		var vinha := (antes * osso_dele).normalized()
		var giro := Basis(Quaternion(vinha, agora)) * antes if vinha.dot(agora) > -0.99 else antes
		_g[i] = Transform3D(giro.orthonormalized(), ponto)
		ponto = _g[i] * osso_dele
		antes = _g[i].basis
	_g[_o_rabo[4]] = Transform3D(antes, ponto)
