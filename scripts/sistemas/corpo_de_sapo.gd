extends CorpoVivo
class_name CorpoDeSapo
# O sapo gigante: não anda, pula. A perna dobra e estica, as mãos chegam primeiro, a barriga amassa na queda, o papo enche, e o nenúfar da cabeça fica pra trás de tudo.
# Na água os pés ficam soltos: parado ele boia, e nadando dá pernada.
# sobe, recua = m; inclina (+ é de cara pra baixo), torce, cabeca, olha = rad; boca = rad que ela abre; papo e incha = tamanho; estica = as de trás, de 0 dobradas a 1 esticadas;
# frente = as mãos: negativo é pra frente, em rad; solta = 1 com os pés fora do chão; abre = esparramado; olho = 1 fechado; brava = a pálpebra.

const CALMO := {"sobe": 0.0, "recua": 0.0, "inclina": 0.0, "torce": 0.0, "cabeca": 0.0, "olha": 0.0, "boca": 0.0, "papo": 1.0, "incha": 1.0, "estica": 0.0, "frente": 0.0, "solta": 0.0, "abre": 0.0, "olho": 0.0, "brava": 0.0}
const AFUNDA := 0.42        # m: boiando, só o olho fica de fora
const PULA := 0.55          # m do pulo de andar
const LONGE := 0.10         # m que um pé aguenta fora do lugar
const MOLA := 190.0
const FREIO := 11.0

class Pata:
	var tras := false
	var lado := 1.0
	var ossos := PackedInt32Array()
	var nasce: Vector3           # o ombro ou o quadril, em repouso
	var casa: Vector3            # o pulso ou o calcanhar, em repouso
	var polo: Vector3            # pra que lado o cotovelo ou o joelho aponta
	var cima := 0.0
	var baixo := 0.0
	var volta: Array[Basis] = []
	var planta: Vector3          # no mundo
	var de: Vector3
	var giro := 0.0              # pra onde o pé aponta, no mundo
	var u := 1.0

var pulo := 0.0             # 0 a 1, de um pulo de andar; quem manda é o Sapo
var na_agua := false
var coaxa := 0.0            # 0 a 1
var c := {}
var patas: Array[Pata] = []
var _quica := 0.0           # m: a mola da queda
var _v_quica := 0.0
var _papo := 1.0
var _v_papo := 0.0
var _lirio := Esqueleto.Corrente.new(["lirio"], 55.0, 55.0)
var _era_y := INF
var _caia := 0.0
var _voava := false
var _alto := 0.0
var _estica := 0.0
var _maos := 0.0

func modelo() -> String:
	return "sapo"

func montar(pai: Node3D) -> void:
	corpo = Esqueleto.new(modelo(), pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(FOLGA)
	_piv = corpo.casas()
	_pai = corpo.pais()
	for i in _piv.size():
		osso[corpo.nomes()[i]] = i
		_g.append(Transform3D(Basis(), _piv[i]))
		_sai.append(_piv[i] - (_piv[_pai[i]] if _pai[i] >= 0 else Vector3.ZERO))
	c = CALMO.duplicate()
	for k in 4:
		var q := Pata.new()
		var l: String = ["_e", "_d"][k % 2]
		q.tras = k > 1
		q.lado = 1.0 - 2.0 * (k % 2)
		for o: String in (["coxa", "canela", "pe", "dedos"] if q.tras else ["braco", "ante", "mao"]):
			q.ossos.append(osso[o + l])
		q.nasce = _piv[q.ossos[0]]
		q.casa = _piv[q.ossos[2]]
		var meio := _piv[q.ossos[1]]
		var eixo := (q.casa - q.nasce).normalized()
		q.polo = ((meio - q.nasce) - eixo * (meio - q.nasce).dot(eixo)).normalized()
		q.cima = q.nasce.distance_to(meio)
		q.baixo = meio.distance_to(q.casa)
		for d: Vector3 in [meio - q.nasce, q.casa - meio]:
			q.volta.append(_moldura(d, eixo.cross(q.polo)).transposed())
		patas.append(q)

func plantar(onde: Transform3D, chao: Callable) -> void:
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_rumo = onde.basis.get_euler().y
	_era_y = INF
	for q in patas:
		_fincar(q)

func quieto() -> bool:
	return veloz < 0.05 and jeito in ["", "pasta", "boia"] and _caiu < 0.0 and pulo <= 0.0 and coaxa <= 0.0 and absf(_v_quica) < 0.02 and patas.all(func(q: Pata) -> bool: return q.u >= 1.0)

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	dt = minf(dt, QUADRO)
	if dt <= 0.0:
		return
	_t += dt
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_vel = _vel.lerp(Vector3(vel.x, 0, vel.z), 1.0 - exp(-12.0 * dt))
	veloz = _vel.length()
	var rumo := onde.basis.get_euler().y
	var virou := wrapf(rumo - _rumo, -PI, PI)
	_rumo = rumo
	_piscar_olho(dt)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in c:
		c[nome] = lerpf(c[nome], alvo.get(nome, CALMO[nome]), u)
	_balancar(virou, dt)
	_membros(dt)
	_pisar_todas(dt)
	_tronco(dt)
	for q in patas:
		_dobrar_pata(q)
	corpo.vestir_pronto(_g)

# Quanto do pulo de andar já foi, só no ar.
func _voo() -> float:
	return clampf(pulo / Sapo.NO_AR, 0.0, 1.0) if pulo > 0.0 and pulo < Sapo.NO_AR else 0.0

# As molas: o corpo que afunda na queda, o papo que treme, o nenúfar que atrasa.
func _balancar(virou: float, dt: float) -> void:
	var voa: bool = _voo() > 0.0 or c["solta"] > 0.5 and not na_agua
	if _voava and not voa:
		_v_quica = -1.5
		_v_papo += 2.6
	_voava = voa
	var quer: float = c["papo"] + 0.9 * coaxa
	var partes := ceili(dt / 0.012)
	var h := dt / partes
	for vez in partes:
		_v_quica += (-_quica * MOLA - _v_quica * FREIO) * h
		_quica += _v_quica * h
		_v_papo += ((quer - _papo) * 260.0 - _v_papo * 15.0) * h
		_papo += _v_papo * h
	_quica = clampf(_quica, -0.16, 0.10)
	var y: float = _onde.origin.y + c["sobe"] + sin(_voo() * PI) * PULA + _quica
	var cai := (y - _era_y) / dt if _era_y != INF else 0.0
	_era_y = y
	_lirio.passar(PackedVector2Array([Vector2(sin(_t * 1.6) * 0.04, 0)]), Vector2(clampf((cai - _caia) * 0.07, -0.35, 0.35), virou), 1.0, dt)
	_caia = lerpf(_caia, cai, 1.0 - exp(-30.0 * dt))

func _piscar_olho(dt: float) -> void:
	_pisca_em -= dt
	if _pisca_em <= 0.0:
		_pisca_em = sorte.randf_range(1.8, 5.0)
	_pisca = move_toward(_pisca, 1.0 if _pisca_em < 0.16 or _caiu >= 0.0 else c["olho"], dt * 10.0)

# Quanto as pernas esticam e pra onde vão as mãos: da pose, do pulo ou da pernada.
func _membros(dt: float) -> void:
	var estica: float = c["estica"]
	var maos: float = c["frente"]
	var v := _voo()
	if v > 0.0:
		estica = maxf(estica, smoothstep(0.0, 0.22, v) * (1.0 - smoothstep(0.50, 0.95, v)))
		maos = lerpf(0.55, -0.95, smoothstep(0.15, 0.75, v))
	elif na_agua and c["solta"] < 0.5:
		if veloz > 0.35:
			fase = fposmod(fase + dt * 1.25, 1.0)
			estica = smoothstep(0.0, 0.18, fase) * (1.0 - smoothstep(0.45, 0.95, fase))
			maos = lerpf(-1.1, 0.7, estica)
		else:
			estica = 0.30 + 0.08 * sin(_t * 1.3)
			maos = 0.25 + 0.12 * sin(_t * 1.1)
	var u := 1.0 - exp(-26.0 * dt)
	_estica = lerpf(_estica, estica, u)
	_maos = lerpf(_maos, maos, u)

# ---------- os pés
func _solta() -> float:
	return 1.0 if na_agua or _voo() > 0.0 else float(c["solta"])

func _quer(q: Pata) -> Vector3:
	var larga: float = 1.0 + 0.30 * float(c["abre"])
	return _onde * Vector3(q.casa.x * larga, 0, q.casa.z * larga)

func _fincar(q: Pata) -> void:
	q.planta = _no_piso(_quer(q))
	q.giro = _rumo
	q.u = 1.0

func _no_piso(p: Vector3) -> Vector3:
	return Vector3(p.x, _chao.call(p.x, p.z, _onde.origin.y), p.z)

func _pisar_todas(dt: float) -> void:
	if _solta() > 0.5:
		for q in patas:
			_fincar(q)
		return
	var no_ar_agora: int = patas.reduce(func(n: int, q: Pata) -> int: return n + int(q.u < 1.0), 0)
	for q in patas:
		var ali := _quer(q)
		if q.u >= 1.0 and no_ar_agora < 2 and (_plano(q.planta, ali) > LONGE or absf(wrapf(_rumo - q.giro, -PI, PI)) > 0.35):
			q.de = q.planta
			q.u = 0.0
			no_ar_agora += 1
		if q.u < 1.0:
			q.u = minf(1.0, q.u + dt / 0.17)
			q.planta = q.de.lerp(_no_piso(ali), smoothstep(0.0, 1.0, q.u)) + Vector3.UP * sin(PI * q.u) * 0.09
			q.giro = lerp_angle(q.giro, _rumo, q.u)

# ---------- o corpo
func _tronco(dt: float) -> void:
	var v := _voo()
	var alto := 0.0
	for q in patas:
		alto += (_no * q.planta).y / 4.0 if q.u >= 1.0 else 0.0
	_alto = lerpf(_alto, clampf(alto, -0.4, 0.4) * (1.0 - _solta()), 1.0 - exp(-12.0 * dt))
	var junta := -0.07 * smoothstep(0.80, 0.97, pulo)   # se junta pro próximo pulo
	var tomba := lerpf(-0.46, 0.20, v) * minf(1.0, sin(v * PI) * 2.5)
	var tr: int = osso["tronco"]
	_g[tr] = Transform3D(Basis.from_euler(Vector3(c["inclina"] + tomba, 0, c["torce"] + sin(_t * 60.0) * treme)), _piv[tr] + Vector3(0, c["sobe"] + sin(v * PI) * PULA + _quica + _alto + junta, -c["recua"]))
	var cheio: float = c["incha"] + sin(_t * 2.6) * 0.022 - _quica * 1.1
	_junta(osso["folego"], Basis.from_scale(Vector3(cheio, lerpf(1.0, cheio, 0.6), cheio)))
	var olha := Basis(Vector3.UP, c["olha"])
	_junta(osso["cabeca"], olha * Basis(Vector3.RIGHT, c["cabeca"] - c["boca"] * 0.45 - _quica * 0.9))
	_junta(osso["queixo"], olha * Basis(Vector3.RIGHT, c["cabeca"] + c["boca"] * 0.55 - _quica * 0.9))
	var papo := maxf(0.6, _papo + sin(_t * 10.0) * 0.025)
	_junta(osso["papo"], Basis.from_scale(Vector3(papo, papo, papo)))
	_g[osso["papo"]].origin += _g[osso["queixo"]].basis * Vector3(0, -0.20, 0.07) * (papo - 1.0)   # cheio, desce: pra cima ele furaria a boca
	_junta(osso["lirio"], Basis.from_euler(Vector3(-_lirio.x[0].x, _lirio.x[0].y * 0.6, sin(_t * 1.1) * 0.03)))
	for l in 2:
		var s := 1.0 - 2.0 * l
		_junta(osso[["palpebra_e", "palpebra_d"][l]], Basis.from_euler(Vector3(lerpf(-0.28 + 0.40 * c["brava"], 1.05, _pisca), 0, s * 0.36 * c["brava"])))

func _dobrar_pata(q: Pata) -> void:
	var t := _g[osso["tronco"]]
	var nasce := t * (q.nasce - _piv[osso["tronco"]])
	var solta := _solta()
	var ali := _no * q.planta + Vector3.UP * q.casa.y
	var pe := Basis(Vector3.UP, wrapf(q.giro - _rumo, -PI, PI))
	if solta > 0.0:
		var vai: Vector3
		var gira: Basis
		if q.tras:
			var longe := Vector3(0.16 * q.lado, -0.26, -1.0).normalized() * (q.cima + q.baixo) * 0.97
			vai = (q.casa - q.nasce).lerp(longe, _estica)
			gira = Basis(Vector3.RIGHT, 2.35 * _estica)     # o pé aponta pra trás, com a sola pra cima
		else:
			gira = Basis(Vector3.RIGHT, _maos)
			vai = gira * (q.casa - q.nasce) + Vector3(0.10 * q.lado * absf(_maos), 0, 0)
		ali = ali.lerp(nasce + t.basis * vai, solta)
		pe = pe.slerp(t.basis * gira, solta)
	var falta := (ali - nasce).limit_length(q.cima + q.baixo - 0.005)
	var longe_dele := maxf(falta.length(), absf(q.cima - q.baixo) + 0.02)
	var eixo := falta.normalized()
	var polo := t.basis * q.polo
	polo = (polo - eixo * polo.dot(eixo)).normalized()
	var cosseno := clampf((q.cima * q.cima + longe_dele * longe_dele - q.baixo * q.baixo) / (2.0 * q.cima * longe_dele), -1.0, 1.0)
	var meio := nasce + eixo * q.cima * cosseno + polo * q.cima * sqrt(1.0 - cosseno * cosseno)
	var fim := nasce + eixo * longe_dele
	var lado := eixo.cross(polo)
	_g[q.ossos[0]] = Transform3D(_moldura(meio - nasce, lado) * q.volta[0], nasce)
	_g[q.ossos[1]] = Transform3D(_moldura(fim - meio, lado) * q.volta[1], meio)
	_g[q.ossos[2]] = Transform3D(pe, fim)
	if q.tras:
		_junta(q.ossos[3], Basis(Vector3.RIGHT, 0.7 * _estica * solta))

# De onde a língua sai, no mundo: do fundo da boca, entre os dois beiços.
func boca() -> Vector3:
	var fundo := Vector3(0, 0, 0.42)
	return _onde * ((_g[osso["cabeca"]] * fundo + _g[osso["queixo"]] * fundo) * 0.5)

# ---------- as poses
func _calmo() -> void:
	alvo = {"olha": sin(_t * 0.6) * 0.18, "sobe": sin(_t * 1.7) * 0.03 - 0.12 if na_agua else 0.0}

func _boia(_r: float) -> void:
	alvo = {"sobe": -AFUNDA + sin(_t * 1.4) * 0.03 if na_agua else -0.06, "olha": sin(_t * 0.6) * 0.3}

func _alerta(_r: float) -> void:
	alvo = {"sobe": 0.06, "cabeca": -0.16, "papo": 1.1}
	pressa = 9.0

# Encarando: o papo enche até quase estourar.
func _ameaca(raiva: float) -> void:
	alvo = {"sobe": 0.05 + 0.05 * raiva, "inclina": -0.1 - 0.12 * raiva, "papo": 1.35 + 0.55 * raiva + 0.08 * sin(_t * 20.0), "incha": 1.05 + 0.1 * raiva, "cabeca": 0.08, "brava": 0.5 + 0.5 * raiva}
	pressa = 8.0

func _procura(_r: float) -> void:
	alvo = {"olha": sin(_t * 2.6) * 0.5, "sobe": 0.03}

func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.8))
	alvo = {"sobe": -0.12, "torce": sin(_t * 15.0) * 0.12 * puxa, "inclina": sin(_t * 11.0) * 0.10 * puxa, "boca": 0.25 * puxa, "incha": 0.92, "papo": 0.9, "brava": 0.8, "abre": -0.6}
	pressa = 12.0

# A língua: senta pra trás, enche o papo e vai abrindo a boca; dá o bote com a cabeça; e fica de boca aberta até ela voltar.
func _lingua(fase_dele: int, p: float) -> void:
	var sai := 0.14 if na_agua else 0.0        # sai da água pra bater: é a pose que avisa
	match fase_dele:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.4, p)
			var prende := smoothstep(0.62, 0.8, p)
			alvo = {"sobe": sai, "inclina": -0.24 * s, "recua": 0.1 * s + 0.14 * prende, "papo": 1.0 + 0.9 * s - 0.5 * prende, "boca": 0.35 * s + 0.6 * prende, "incha": 1.0 + 0.1 * s, "torce": sin(_t * 38.0) * 0.02 * s, "brava": s}
			pressa = 12.0
		Ataque.Fase.BATE:
			alvo = {"sobe": sai, "inclina": 0.14, "recua": -0.18, "boca": 0.95, "papo": 0.9, "cabeca": -0.05, "olho": 0.55}
			pressa = 40.0
		_:
			alvo = {"sobe": sai, "boca": 0.7 * (1.0 - smoothstep(0.55, 0.9, p)), "inclina": 0.06 * (1.0 - p), "olha": sin(_t * 9.0) * 0.12 * (1.0 - p), "olho": 0.8 if p > 0.75 else 0.0}   # engole de olho fechado
			pressa = 12.0

# A barrigada: agacha fundo, salta com as pernas esticadas e se esparrama.
func _barrigada(fase_dele: int, p: float) -> void:
	var sai := 0.14 if na_agua else 0.0
	match fase_dele:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.5, p)
			alvo = {"sobe": sai - 0.02 * s, "inclina": -0.3 * s, "recua": 0.16 * s, "papo": 1.0 + 0.5 * s, "incha": 1.0 + 0.14 * s, "torce": sin(_t * 42.0) * 0.03 * smoothstep(0.6, 1.0, p), "brava": s}
			pressa = 12.0
		Ataque.Fase.BATE:
			alvo = {"solta": 1.0, "sobe": sin(minf(1.0, p * 1.25) * PI) * 1.0, "inclina": lerpf(-0.35, 0.3, p), "estica": 1.0, "frente": -1.2, "boca": 0.25}
			pressa = 40.0
		_:
			var fim := smoothstep(0.5, 1.0, p)
			alvo = {"sobe": sai - 0.10 * (1.0 - fim), "incha": 1.0 + 0.12 * (1.0 - fim), "abre": 1.0 - fim, "olha": sin(_t * 12.0) * 0.25 * (1.0 - fim), "olho": 0.7 * (1.0 - fim)}
			pressa = 12.0

# Acabou: vira de barriga pra cima, de boca aberta.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.34)
	pulo = 0.0
	na_agua = false
	alvo = {"solta": 1.0, "torce": _lado * 2.9, "sobe": 0.45 * sin(PI * u) + 0.30 * u, "estica": 0.35 * u, "frente": 0.9 * u, "boca": 0.5 * u, "cabeca": -0.2}
	pressa = 16.0
