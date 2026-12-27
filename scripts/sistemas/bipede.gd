extends CorpoVivo
class_name Bipede
# O corpo vivo de quem anda em duas pernas, de pele inteira (CorpoVivo). As medidas saem dos ossos, e quem estende traz o jeito de andar e as poses.
# Uma pose escreve em `alvo` os canais que mudam, cada um um Vector3; o que ela não diz volta pro CALMO.
# Ângulos em rad, x negativo leva braço pra frente e cabeça pra cima. "_d" é o lado da arma, -X; "_e" é a esquerda dele, +X.

const CALMO := {
	"quadril": Vector3.ZERO,   # m que o quadril sai do lugar
	"corpo": Vector3.ZERO,     # o tronco inteiro: dobra aos poucos no quadril, na cintura e no peito
	"cabeca": Vector3.ZERO,    # contado do tronco
	"braco_d": Vector3.ZERO, "braco_e": Vector3.ZERO,
	"cotovelo": Vector3(-0.25, -0.25, 0),   # x o direito, y o esquerdo: negativo dobra pra frente
	"punho_d": Vector3.ZERO, "punho_e": Vector3.ZERO,
	"arma": Vector3.ZERO,      # contado da mão
	"orelha": Vector3.ZERO,    # as duas, espelhadas: x cai pra frente, y dobra pra trás, z sobe
	"rosto": Vector3(0, 1, 0), # x boca aberta (rad), y olho aberto (0 a 1), z sobrancelha (1 brava, -1 com medo)
	"pes": Vector3.ZERO,       # m: x abre os dois, y o esquerdo pra frente e o direito pra trás, z os dois pra frente
	"ponta": Vector3.ZERO,     # x: fica na ponta dos pés (0 a 1)
	"balanca": Vector3(1, 1, 0),  # quanto o braço direito e o esquerdo balançam andando
	"pega": Vector3.ZERO,      # 0 a 1: x a mão direita vai a `alvo_d`, y a esquerda a `alvo_e`, z a esquerda segura a arma também
	"alvo_d": Vector3.ZERO, "alvo_e": Vector3.ZERO,   # pontos na junta de `pega_em`, no lugar em que ela foi modelada
	"chuta": Vector3.ZERO,     # m: x o pé direito sai do chão, y vai pra frente (-, pra trás)
	"tomba": Vector3.ZERO,     # x de cara (+) ou de costas (-), z de lado
}
const LIGEIROS := {"cabeca": true, "orelha": true, "rosto": true}  # a cabeça chega antes do corpo
const TORCE := [0.30, 0.36, 0.34]  # quanto da dobra do tronco é do quadril, da cintura e do peito

var c := CALMO.duplicate()
var _cv := {}
var toques := 0                    # quantas vezes um pé bateu no chão, andando
var _no_ar_antes := [false, false]
var pula := 0.0                    # m do chão, com os dois pés: a pose diz a cada quadro
var joelho_abre := 0.25            # quanto o joelho aponta pra fora
var segura := Vector3(0, 0.12, 0)  # onde a outra mão pega na arma, contado da empunhadura
var pega_em := ["cabeca", "cabeca"]   # de que junta são os pontos da mão direita e da esquerda
var _bracos: Array[Dictionary] = []
var _rumo_do_pe := PackedFloat32Array([0, 0])
# as juntas que toda pose usa, por número; -1 em quem não tem
var _o_quadril := -1
var _o_cintura := -1
var _o_peito := -1
var _o_barriga := -1
var _o_pescoco := -1
var _o_cabeca := -1
var _o_mandibula := -1
var _o_olhos := -1
var _o_testa := -1
var _gh := 0.0
var _chao_h := 0.0
var _bob := 0.0
var _rola := 0.0
var _torce := 0.0
var _vai := 0.0                    # m: o corpo passa por cima do pé que apoia
var _anda_s := 0.0
var _pende := 1.0
var _pende_em := 2.0
var _tique := Vector2.ZERO
var _tique_em := 1.5
var _lag := Vector2.ZERO           # a orelha e o topete ficam pra trás: x cabeça sobe e desce, y vira
var _lag_v := Vector2.ZERO
var _sacode := 0.0                 # a barriga
var _sacode_v := 0.0
var _antes_y := 0.0
var _cab_antes := Basis()

func _init() -> void:
	_toca = [0.0, 0.5]
	troca = [2.6, 4.2]
	andar = {
		"passo": {"toca": [0.0, 0.5], "chao": 0.60, "volta": [0.85, 0.50], "alto": 0.10, "sobe": 0.030, "salta": 0.0, "dobra": 0.0, "pesc": 0.05, "rabo": 0.0},
		"trote": {"toca": [0.0, 0.5], "chao": 0.44, "volta": [1.15, 0.38], "alto": 0.15, "sobe": -0.045, "salta": 0.02, "dobra": 0.4, "pesc": 0.14, "rabo": 0.0},
		"galope": {"toca": [0.0, 0.5], "chao": 0.31, "volta": [1.55, 0.17], "alto": 0.24, "sobe": -0.075, "salta": 0.05, "dobra": 1.0, "pesc": 0.34, "rabo": 0.0},
	}

func montar(pai: Node3D) -> void:
	super(pai)
	_o_quadril = osso.get("quadril", -1)
	_o_cintura = osso.get("cintura", -1)
	_o_peito = osso.get("peito", -1)
	_o_barriga = osso.get("barriga", -1)
	_o_pescoco = osso.get("pescoco", -1)
	_o_cabeca = osso.get("cabeca", -1)
	_o_mandibula = osso.get("mandibula", -1)
	_o_olhos = osso.get("olhos", -1)
	_o_testa = osso.get("testa", -1)
	for l: String in ["e", "d"]:
		_nova_perna(["coxa_" + l, "canela_" + l, "pe_" + l, "dedos_" + l])
	for l: String in ["d", "e"]:
		var a := {"braco": osso["braco_" + l], "ante": osso["ante_" + l], "mao": osso["mao_" + l]}
		a["l1"] = _piv[a["braco"]].distance_to(_piv[a["ante"]])
		a["l2"] = _piv[a["ante"]].distance_to(_piv[a["mao"]])
		a["v1"] = _moldura(_piv[a["ante"]] - _piv[a["braco"]], Vector3.RIGHT).transposed()
		a["v2"] = _moldura(_piv[a["mao"]] - _piv[a["ante"]], Vector3.RIGHT).transposed()
		_bracos.append(a)

func plantar(onde: Transform3D, chao: Callable) -> void:
	super(onde, chao)
	_rumo_do_pe.fill(_rumo)
	_antes_y = onde.origin.y

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	super(dt, onde, vel, chao)
	for i in 2:
		var ar := not pernas[i].no_chao()
		toques += int(_anda and _no_ar_antes[i] and not ar)
		_no_ar_antes[i] = ar

func quieto() -> bool:
	return veloz < 0.05 and jeito == "" and _caiu < 0.0 and not no_ar and pula <= 0.0 and pernas.all(func(q: Perna) -> bool: return q.u >= 1.0)

func posar(novo: String, ataque: Ataque, raiva: float, dt: float) -> void:
	pula = 0.0
	super(novo, ataque, raiva, dt)

func _tombado() -> bool:
	return _caiu >= 0.0

# O joelho cede, e ele vai pro lado em que a pancada empurrou.
func _cai() -> void:
	var u := smoothstep(0.0, 1.0, minf(1.0, _caiu / 0.36))
	var pra := signf(_de_cara) if absf(_de_cara) > 0.35 else -1.0
	alvo.merge({"quadril": Vector3(0, -(_piv[_o_quadril].y - 0.13 * _k2 * 2.0) * u, 0), "tomba": Vector3(1.35 * pra * u, 0, 0.35 * _lado * u), "cabeca": Vector3(-0.3 * pra * u, 0.3 * _lado, 0), "rosto": Vector3(0.45, 0.08, -1),
		"braco_d": Vector3(-1.4 * u, 0, -1.1 * u), "braco_e": Vector3(-1.2 * u, 0, 1.2 * u), "orelha": Vector3(0, 0.3, 0.5 * (1.0 - u))}, true)
	pressa = 24.0

# ---------- a pose
func _canais(dt: float) -> void:
	for nome: String in alvo:
		_mola(nome, alvo[nome], dt)
	for nome: String in _cv.keys():
		if not alvo.has(nome):
			_mola(nome, CALMO[nome], dt)

# Chega rápido e assenta. Só sai da lista quem assentou no CALMO: o resto ainda tem pra onde voltar.
func _mola(nome: String, a: Vector3, dt: float) -> void:
	var x: Vector3 = c[nome]
	var v: Vector3 = _cv.get(nome, Vector3.ZERO)
	if x.distance_squared_to(a) < 0.0000001 and v.length_squared() < 0.00001:
		if a == CALMO[nome]:
			_cv.erase(nome)
		return
	var w := pressa * (1.6 if LIGEIROS.has(nome) else 1.0)
	var passos := ceili(w * dt / 0.5)
	var h := dt / passos
	for n in passos:
		v += (w * w * (a - x) - 1.6 * w * v) * h
		x += v * h
	_cv[nome] = v
	c[nome] = x

# Pisca, mexe a orelha, troca o peso de perna: ninguém manda.
func _viver(dt: float) -> void:
	_folego += dt * (2.4 + 8.0 * smoothstep(1.5, 5.0, veloz))
	_pisca_em -= dt
	if _pisca_em <= 0:
		_pisca = 0.15
		_pisca_em = 0.26 if sorte.randf() < 0.25 else sorte.randf_range(1.4, 4.2)
	_pisca = maxf(0.0, _pisca - dt)
	_tique_em -= dt
	if _tique_em <= 0:
		_tique[sorte.randi() % 2] = 0.4
		_tique_em = sorte.randf_range(1.0, 3.6)
	_tique = Vector2(maxf(0.0, _tique.x - dt), maxf(0.0, _tique.y - dt))
	_pende_em -= dt
	if _pende_em <= 0:
		_pende = -signf(_pende) * sorte.randf_range(0.6, 1.0)
		_pende_em = sorte.randf_range(2.2, 5.0)

func _descanso(i: int) -> Vector3:
	var q := pernas[i]
	var lado := signf(q.pe0.x)
	var pes: Vector3 = c["pes"]
	return q.pe0 + Vector3(lado * pes.x, 0, pes.z + lado * pes.y)

# ---------- o tronco
func _tronco(dt: float) -> void:
	var firme := 1.0 - exp(-24.0 * dt)
	if veloz > 0.05 or not _onde.origin.is_equal_approx(_perguntou):  # parado, o chão é o mesmo
		_perguntou = _onde.origin
		_chao_h = minf(_rampa(0.0, [-0.2, 0.0, 0.0, 0.2]), _onde.origin.y + 0.2)
	var gh := maxf(_chao_h - _onde.origin.y, -0.35)
	_gh = gh if absf(gh - _gh) > 1.5 else lerpf(_gh, gh, 1.0 - exp(-15.0 * dt))
	_anda_s = smoothstep(0.1, 0.8, veloz) * (0.0 if no_ar or _caiu >= 0.0 else 1.0)
	var e := pernas[0].carga
	var d := pernas[1].carga
	var media := _m_chao * 4.0 / PI if _anda else 1.2
	_bob = lerpf(_bob, (e + d - media) * (_m_sobe if _anda else 0.0), firme)
	var vivo := 1.0 - _anda_s
	_vai = lerpf(_vai, (e - d) * 0.030 * _k2 * _anda_s + _pende * 0.016 * _k2 * vivo * (1.0 - minf(1.0, pula * 9.0)), firme * (1.0 if _anda else 0.14))
	_rola = lerpf(_rola, (e - d) * 0.11 * _anda_s + _pende * 0.05 * vivo, firme * (1.0 if _anda else 0.14))
	_torce = lerpf(_torce, (pernas[1].dz - pernas[0].dz) / _k2 * 0.62 * _anda_s, firme)
	var voa := _anda and not pernas[0].no_chao() and not pernas[1].no_chao()
	_salto = lerpf(_salto, _m_salta if voa else 0.0, 1.0 - exp(-(16.0 if voa else 11.0) * dt))
	_desce = lerpf(_desce, clampf(_desce + _curta, 0.0, 0.16 * _k2) if _curta > 0.0 else 0.0, 1.0 - exp(-(30.0 if _curta > 0.0 else 7.0) * dt))
	_curta = 0.0
	var tremor := sin(_t * 47.0) * treme
	var corpo_dele: Vector3 = c["corpo"] + Vector3(_m_dobra * 0.30 * _k2 * _anda_s, 0, clampf(-_virou * veloz * 0.035, -0.25, 0.25))
	var o := _o_quadril
	var sobe: float = (0.055 * _k2 / 0.52) * c["ponta"].x
	var centro: Vector3 = _piv[o] + c["quadril"] + Vector3(_vai, _gh + _bob + _salto - _desce + pula + sobe, 0)
	var t: Vector3 = c["tomba"]
	_g[o] = Transform3D(Basis.from_euler(Vector3(t.x, 0, t.z)) * Basis.from_euler(corpo_dele * TORCE[0] + Vector3(0, _torce, _rola)), centro)
	_junta(_o_cintura, Basis.from_euler(corpo_dele * TORCE[1] + Vector3(tremor * 0.4, -_torce * 0.8, -_rola * 0.9)))
	_junta(_o_peito, Basis.from_euler(corpo_dele * TORCE[2] + Vector3(tremor * 0.4, -_torce * 0.9, -_rola * 0.5)))
	if _o_barriga >= 0:  # respira, e sacode depois do passo
		var y := centro.y + _onde.origin.y
		var empurra := clampf((y - _antes_y) / dt, -2.0, 2.0)
		_antes_y = y
		var partes := ceili(dt / 0.012)
		for n in partes:
			_sacode_v += ((-empurra * 0.020 - _sacode) * 420.0 - _sacode_v * 14.0) * dt / partes
			_sacode += _sacode_v * dt / partes
		var ar := 1.0 + sin(_folego) * 0.030
		_junta(_o_barriga, Basis.from_scale(Vector3(ar, ar, 1.0 + sin(_folego) * 0.045)))
		_g[_o_barriga].origin += _g[o].basis.y * clampf(_sacode, -0.03, 0.03) * _k2 * 2.0

# ---------- as pernas
func _perna(q: Perna) -> void:
	var lado := signf(q.pe0.x)
	var i := 0 if lado > 0 else 1
	var bacia: Transform3D = _g[_pai[q.ossos[0]]]
	var quadril := bacia * _sai[q.ossos[0]]
	var pe: Vector3
	var dobra := 0.0
	var gira := Basis()
	if q.solta:
		var tronco := bacia.translated_local(-_piv[_pai[q.ossos[0]]])
		pe = tronco * (q.pe0 + (Vector3(lado * 0.05, 0.10, 0.10 * lado) if _caiu < 0.0 else Vector3(lado * 0.10, 0.02, 0.0)) * _k2 * 2.0)
		pe.y = maxf(pe.y, q.pe0.y if _caiu >= 0.0 else -INF)
		pe = q.no_corpo.lerp(pe, 1.0 - exp(-40.0 * _dt))
		q.no_corpo = pe
		q.pe = _onde * pe
		q.dz = pe.z - q.pe0.z
		dobra = 0.6
		gira = bacia.basis
		_rumo_do_pe[i] = _rumo
	else:
		pe = _no * q.pe
		if q.no_chao() and not _anda and _plano(pe, _descanso(i)) > 0.24 * _k2:  # girou depressa: troca o pé, em vez de arrastar
			_levantar(q, 0.12, 0.05 * _k2)
		if q.u < 1.0:
			_rumo_do_pe[i] = lerp_angle(_rumo_do_pe[i], _rumo, q.u)
			dobra = 1.15 * sin(PI * pow(q.u, 0.75)) * minf(1.0, q.alto / (0.08 * _k2)) * (1.0 - 0.4 * q.u)
		elif _anda:  # empurra o chão com a ponta; pousa de calcanhar
			dobra = clampf(-q.dz * 1.9 / _k2, 0.0, 0.95)
			pe.y += clampf(q.dz * 0.9 / _k2, 0.0, 0.30) * absf(q.meta.z)
			q.ponta = -clampf(q.dz * 0.9 / _k2, 0.0, 0.30)
		dobra += 0.55 * c["ponta"].x
		if lado < 0.0 and c["chuta"] != Vector3.ZERO:
			pe += Vector3(0, absf(c["chuta"].x), c["chuta"].y)
			dobra += absf(c["chuta"].y) * 1.6
		if pula > 0.0:
			pe.y += pula * 0.80
			dobra += minf(0.8, pula * 5.0)
			q.ponta = minf(0.7, pula * 5.0)
		var torto := clampf(wrapf(_rumo_do_pe[i] - _rumo, -PI, PI), -0.7, 0.7)
		gira = Basis(Vector3.UP, torto + lado * 0.16)
		pe.y = minf(pe.y, maxf(quadril.y - 0.06 * _k2, q.pe0.y))
	var polo := bacia.basis * Vector3(lado * joelho_abre, 0, 1)
	_dobrar(q, pe, maxf(0.0, dobra), quadril, bacia.basis, gira, polo)
	var no_pe := _g[q.ossos[3]].origin
	_g[q.ossos[2]].basis = _moldura(no_pe - _g[q.ossos[2]].origin, gira.x) * q.volta[2]

# ---------- cabeça e braços: a cabeça não recebe o balanço do quadril
func _cabeca(dt: float) -> void:
	var t: Vector3 = c["tomba"]
	var tronco := Basis.from_euler(Vector3(t.x, 0, t.z)) * Basis.from_euler(c["corpo"])
	var olha: Vector3 = c["cabeca"] + Vector3(-_m["pesc"] * _anda_s, clampf(_virou * 0.12, -0.45, 0.45), 0)
	var tremor := sin(_t * 47.0 + 1.0) * treme
	var cab := tronco * Basis.from_euler(olha + Vector3(_bob * 1.2 / _k2, 0, tremor))
	var peito: Transform3D = _g[_o_peito]
	var meio := Basis(Quaternion(peito.basis.orthonormalized()).slerp(Quaternion(cab.orthonormalized()), 0.5))
	_g[_o_pescoco] = Transform3D(meio, peito * _sai[_o_pescoco])
	_g[_o_cabeca] = Transform3D(cab, _g[_o_pescoco] * _sai[_o_cabeca])
	var rosto: Vector3 = c["rosto"]
	if _o_mandibula >= 0:
		_junta(_o_mandibula, Basis(Vector3.RIGHT, maxf(0.0, rosto.x)))
	if _o_olhos >= 0:
		var fecha := sin(PI * clampf(_pisca / 0.15, 0.0, 1.0))
		_junta(_o_olhos, Basis.from_scale(Vector3(1.0, maxf(0.06, clampf(rosto.y, 0.0, 1.2) * (1.0 - fecha)), 1.0)))
	if _o_testa >= 0:
		_junta(_o_testa, Basis())
		_g[_o_testa].origin += cab.y * (-0.010 * rosto.z - 0.008 * (1.0 - minf(1.0, rosto.y))) * _k2 * 2.0
	# a orelha e o cabelo ficam pra trás quando a cabeça mexe
	var mexeu := (cab * _cab_antes.transposed()).get_euler() / dt
	_cab_antes = cab
	var puxa := Vector2(clampf(-mexeu.x * 0.06 - _bob * 7.0 / _k2 - _sacode * 16.0, -0.6, 0.6), clampf(-mexeu.y * 0.06, -0.5, 0.5))
	var partes := ceili(dt / 0.012)
	for n in partes:
		_lag_v += ((puxa - _lag) * 260.0 - _lag_v * 15.0) * dt / partes
		_lag += _lag_v * dt / partes
	for k in 2:
		_braco(k)
	_enfeites()

# Braço, antebraço e mão. Primeiro a pose; se a mão tem aonde ir, o cotovelo se acerta.
func _braco(k: int) -> void:
	var b := _bracos[k]
	var l := "d" if k == 0 else "e"
	var peito: Transform3D = _g[_o_peito]
	var giro: Vector3 = c["braco_" + l]
	var perna_de_la := pernas[k]  # o braço vai com a perna do outro lado: 0 é o direito aqui, e a esquerda lá
	giro.x -= clampf(perna_de_la.dz / _k2 * 2.1, -0.9, 0.9) * c["balanca"][k] * _anda_s
	var dobra: float = c["cotovelo"][k] - 0.35 * _galopa * _anda_s * c["balanca"][k]
	var ergue := smoothstep(1.2, 2.6, -giro.x) * 0.030 * _k2 * 2.0
	var ombro: Vector3 = peito * _sai[b["braco"]] + peito.basis.y * ergue
	var b1 := peito.basis * Basis.from_euler(giro)
	var b2 := b1 * Basis(Vector3.RIGHT, dobra)
	var cotovelo := ombro + b1 * _sai[b["ante"]]
	var mao := cotovelo + b2 * _sai[b["mao"]]
	var pega: Vector3 = c["pega"]
	var quer := mao
	if pega[k] > 0.01:
		var junta: int = osso[pega_em[k]]
		quer = mao.lerp(_g[junta] * (c["alvo_" + l] - _piv[junta]), clampf(pega[k], 0.0, 1.0))
	if k == 1 and pega.z > 0.01:
		quer = quer.lerp(_na_arma() * segura, clampf(pega.z, 0.0, 1.0))
	if quer != mao:
		var falta := quer - ombro
		var longe := clampf(falta.length(), absf(b["l1"] - b["l2"]) + 0.01, (b["l1"] + b["l2"]) * 0.998)
		var dir := falta.normalized()
		var sai := (cotovelo - ombro) - dir * (cotovelo - ombro).dot(dir)
		if sai.length() < 0.01:
			sai = -peito.basis.y - dir * (-peito.basis.y).dot(dir)
		var m: float = (b["l1"] * b["l1"] - b["l2"] * b["l2"] + longe * longe) / (2.0 * longe)
		cotovelo = ombro + dir * m + sai.normalized() * sqrt(maxf(0.0, b["l1"] * b["l1"] - m * m))
		mao = ombro + dir * longe
		b1 = _moldura(cotovelo - ombro, b1.x) * b["v1"]
		b2 = _moldura(mao - cotovelo, b2.x) * b["v2"]
	_g[b["braco"]] = Transform3D(b1, ombro)
	_g[b["ante"]] = Transform3D(b2, cotovelo)
	_g[b["mao"]] = Transform3D(b2 * Basis.from_euler(c["punho_" + l]), mao)
	if k == 0:
		_arma()

# ---------- quem estende
# Põe as armas na mão direita. Vem antes do braço esquerdo, que pode ir segurar também.
func _arma() -> void:
	pass

# Onde está a arma em uso.
func _na_arma() -> Transform3D:
	return _g[_bracos[0]["mao"]]

# Orelha, cabelo, chapéu: o que sai da cabeça.
func _enfeites() -> void:
	pass
