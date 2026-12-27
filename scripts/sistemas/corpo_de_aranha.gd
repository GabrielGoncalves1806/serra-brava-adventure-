extends CorpoVivo
class_name CorpoDeAranha
# A aranha da mata: oito pernas que plantam no chão e saem em duas turmas de quatro, barriga que atrasa e balança, palpos que tateiam, olhos que piscam.
# No fio (`no_fio`) os pés ficam soltos: descendo ela pende da barriga; subindo (`sobe_fio`), puxa o fio com as da frente.
# sobe, recua = m; inclina (+ é de cara pra baixo), torce, cabeca, olha, bunda = rad; ergue = as da frente pro alto, em rad; abre = no chão, pernas espalhadas; soltas, todas pra cima, em rad;
# solta = 1 com os pés fora do chão; rema = balançam no ar; junta = recolhidas; presa = os dentes abertos, em rad; lava = a cara, com as mãos; puxa = o fio.

const CALMO := {"sobe": 0.0, "recua": 0.0, "inclina": 0.0, "torce": 0.0, "cabeca": 0.0, "olha": 0.0, "bunda": 0.0, "incha": 1.0, "ergue": 0.0, "abre": 0.0, "solta": 0.0, "rema": 0.0, "junta": 0.0, "presa": 0.0, "brava": 0.0, "lava": 0.0, "puxa": 0.0}
const PASSADA := 0.62       # quanto da volta o pé fica no chão, devagar; correndo, metade
const LEVANTA := 0.13       # m
const LONGE := 0.09         # m que um pé aguenta fora do lugar, parada
const ERGUE := [1.0, 0.3, 0.0, 0.0]   # quanto cada par sobe quando ela ergue as da frente

class Pata:
	var par := 0
	var lado := 1.0
	var toca := 0.0              # em que ponto da volta ela pisa
	var ossos := PackedInt32Array()
	var ombro: Vector3           # em repouso, contado do pé dela
	var casa: Vector3            # onde a ponta pisa com ela parada
	var fora: Vector3            # pra onde a perna sai, no plano
	var ponta: Vector3           # do tornozelo à ponta, em repouso
	var coxa := 0.0
	var canela := 0.0
	var volta: Array[Basis] = []
	var planta: Vector3          # no mundo
	var de: Vector3
	var u := 1.0                 # 1 = apoiada
	var dura := 0.12
	var pode := true
	var solta := 0.0

var no_fio := false
var sobe_fio := false
var c := {}
var patas: Array[Pata] = []
var _barriga := Esqueleto.Corrente.new(["bunda", "rabicho"], 120.0, 60.0)
var _era_y := INF
var _caia := 0.0
var _balanca := Vector2.ZERO     # quanto o corpo fica pra trás de quem arranca: pra frente, pros lados
var _era_vel := Vector3.ZERO
var _alto := 0.0                 # m: o chão embaixo dela, visto do pé
var _ladeira := 0.0              # rad

func modelo() -> String:
	return "aranha"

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
	for k in 8:
		var q := Pata.new()
		var nome := "%d%s" % [k / 2 + 1, ["_e", "_d"][k % 2]]
		q.par = k / 2
		q.lado = 1.0 - 2.0 * (k % 2)
		q.toca = (0.0 if (q.par + k % 2) % 2 == 0 else 0.5) + 0.05 * q.par   # quatro no chão, quatro no ar, as de trás um tico depois
		for o: String in ["coxa_", "canela_", "pe_"]:
			q.ossos.append(osso[o + nome])
		q.ombro = _piv[q.ossos[0]]
		var falta := _piv[q.ossos[2]] - q.ombro
		q.fora = Vector3(falta.x, 0, falta.z).normalized()
		q.casa = Vector3(q.ombro.x, 0, q.ombro.z) + q.fora * Vector2(falta.x, falta.z).length() * 1.21
		q.ponta = q.casa - _piv[q.ossos[2]]
		q.coxa = q.ombro.distance_to(_piv[q.ossos[1]])
		q.canela = _piv[q.ossos[1]].distance_to(_piv[q.ossos[2]])
		var lado := q.fora.cross(Vector3.UP)
		for d: Vector3 in [_piv[q.ossos[1]] - q.ombro, _piv[q.ossos[2]] - _piv[q.ossos[1]], q.ponta]:
			q.volta.append(_moldura(d, lado).transposed())
		patas.append(q)

func plantar(onde: Transform3D, chao: Callable) -> void:
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_rumo = onde.basis.get_euler().y
	_era_y = INF
	for q in patas:
		q.planta = _no_piso(_quer(q))
		q.u = 1.0

func quieto() -> bool:
	return veloz < 0.05 and jeito in ["", "pasta"] and _caiu < 0.0 and not no_fio and c["lava"] < 0.02 and patas.all(func(q: Pata) -> bool: return q.u >= 1.0)

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	dt = minf(dt, QUADRO)
	if dt <= 0.0:
		return
	_t += dt
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_vel = _vel.lerp(Vector3(vel.x, 0, vel.z), 1.0 - exp(-16.0 * dt))
	veloz = _vel.length()
	var rumo := onde.basis.get_euler().y
	var virou := wrapf(rumo - _rumo, -PI, PI)
	_rumo = rumo
	_piscar_olho(dt)
	if no_fio and not alvo.has("solta"):
		alvo["solta"] = 1.0
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in c:
		c[nome] = lerpf(c[nome], alvo.get(nome, CALMO[nome]), u)
	_atrasar(virou, dt)
	_pisar_todas(dt)
	_tronco(dt)
	for q in patas:
		_dobrar_pata(q)
	corpo.vestir_pronto(_g)

# A barriga e o corpo ficam pra trás do que ela faz.
func _atrasar(virou: float, dt: float) -> void:
	var y: float = _onde.origin.y + c["sobe"]
	var cai := (y - _era_y) / dt if _era_y != INF else 0.0
	_era_y = y
	var arranca := _no.basis * (_vel - _era_vel) / maxf(dt, 0.004)
	_era_vel = _vel
	_balanca = _balanca.lerp(Vector2(clampf(arranca.z * 0.012, -0.16, 0.16), clampf(arranca.x * 0.012, -0.16, 0.16)), 1.0 - exp(-9.0 * dt))
	var respira: float = sin(_t * 2.3) * 0.035
	var quer := PackedVector2Array([Vector2(c["bunda"] + respira, sin(_t * 0.9) * 0.04), Vector2(c["bunda"] * 0.6 + sin(_t * 2.3 - 0.8) * 0.04, sin(_t * 0.9 - 0.8) * 0.06)])
	_barriga.passar(quer, Vector2(clampf((cai - _caia) * 0.05, -0.3, 0.3), virou * 0.8), 1.0, dt)
	_caia = lerpf(_caia, cai, 1.0 - exp(-30.0 * dt))

func _piscar_olho(dt: float) -> void:
	_pisca_em -= dt
	if _pisca_em <= 0.0:
		_pisca_em = sorte.randf_range(1.4, 4.2)
	_pisca = move_toward(_pisca, 1.0 if _pisca_em < 0.12 or _caiu >= 0.0 else 0.0, dt * 14.0)

# ---------- os pés
# Onde este pé quer pisar, no mundo.
func _quer(q: Pata) -> Vector3:
	var larga: float = 1.0 + 0.45 * float(c["abre"]) - 0.35 * float(c["junta"]) if not c.is_empty() else 1.0
	return _onde * Vector3(q.casa.x * larga, 0, q.casa.z * larga)

func _no_piso(p: Vector3) -> Vector3:
	return Vector3(p.x, _chao.call(p.x, p.z, _onde.origin.y), p.z)

# Quanto desta perna está solta do chão.
func _quanto_solta(q: Pata) -> float:
	var ergue: float = c["ergue"] * ERGUE[q.par]
	return clampf(maxf(maxf(c["solta"], ergue * 4.0 - 0.8), maxf(c["lava"], c["puxa"]) if q.par == 0 else 0.0), 0.0, 1.0)

func _pisar_todas(dt: float) -> void:
	var tam := _onde.basis.get_scale().x
	var v := veloz / tam
	var volta := 1.8 + 0.8 * v
	var no_chao := lerpf(PASSADA, 0.5, clampf(v / 4.0, 0.0, 1.0))
	_anda = v > 0.12 and not no_fio
	if _anda:
		fase = fposmod(fase + volta * dt, 1.0)
	var no_ar_agora := 0
	for q in patas:
		no_ar_agora += int(q.u < 1.0)
	for k in patas.size():
		var q := patas[k]
		q.solta = _quanto_solta(q)
		if q.solta > 0.6:      # quando voltar, pisa onde ela estiver
			q.planta = _no_piso(_quer(q))
			q.u = 1.0
			continue
		var ali := _quer(q)
		var p := fposmod(fase - q.toca, 1.0)
		if q.u >= 1.0 and _anda:
			if p < no_chao:
				q.pode = true
			elif q.pode:
				_erguer(q, (1.0 - no_chao) / volta)
				q.pode = false
		elif q.u >= 1.0 and no_ar_agora < 3 and patas[k ^ 1].u >= 1.0 and _plano(q.planta, ali) > LONGE * tam:
			_erguer(q, 0.12)
			no_ar_agora += 1
		if q.u < 1.0:
			q.u = minf(1.0, q.u + dt / q.dura)
			var falta := (1.0 - q.u) * q.dura
			if _anda:
				ali += _vel * (falta + no_chao / volta * 0.5)
			var pra := _no_piso(ali)
			q.planta = q.de.lerp(pra, smoothstep(0.0, 1.0, q.u))
			q.planta.y = maxf(q.planta.y, lerpf(q.de.y, pra.y, smoothstep(0.0, 0.5, q.u))) + sin(PI * q.u) * LEVANTA * tam

func _erguer(q: Pata, dura: float) -> void:
	q.de = q.planta
	q.u = 0.0
	q.dura = dura

# ---------- o corpo
func _tronco(dt: float) -> void:
	# o chão de verdade embaixo dos pés: degrau e ladeira
	var frente := 0.0
	var tras := 0.0
	for q in patas:
		var y := (_no * q.planta).y if q.u >= 1.0 else 0.0
		if q.par < 2:
			frente += y / 4.0
		else:
			tras += y / 4.0
	var firme := 1.0 - exp(-12.0 * dt)
	_alto = lerpf(_alto, clampf((frente + tras) * 0.5, -0.4, 0.4) * (1.0 - c["solta"]), firme)
	_ladeira = lerpf(_ladeira, atan2(tras - frente, 0.75) * 0.7 * (1.0 - c["solta"]), firme)
	var ritmo := clampf(veloz / 3.0, 0.0, 1.0) if _anda else 0.0
	var treme_z := sin(_t * 60.0) * treme
	var baixa: float = -0.17 * float(c["abre"]) * (1.0 - c["solta"])
	var giro := Basis.from_euler(Vector3(c["inclina"] + _ladeira - _balanca.x, 0, c["torce"] + _balanca.y + sin(fase * TAU) * 0.05 * ritmo + treme_z))
	var pe: int = osso["peito"]
	_g[pe] = Transform3D(giro, _piv[pe] + Vector3(-_balanca.y * 0.3, c["sobe"] + _alto + baixa + absf(sin(fase * TAU)) * 0.03 * ritmo + sin(_t * 2.3) * 0.008, -c["recua"] - _balanca.x * 0.3))
	_junta(osso["bunda"], Basis.from_euler(Vector3(_barriga.x[0].x, _barriga.x[0].y, 0)))
	var cheio: float = c["incha"] + sin(_t * 2.3) * 0.018
	_junta(osso["folego"], Basis.from_scale(Vector3(cheio, cheio, lerpf(1.0, cheio, 0.5))))
	_junta(osso["rabicho"], Basis.from_euler(Vector3(_barriga.x[1].x, _barriga.x[1].y, 0)))
	_junta(osso["cabeca"], Basis.from_euler(Vector3(c["cabeca"] - c["inclina"] * 0.25, c["olha"], sin(_t * 0.7) * 0.04)))
	for l in 2:
		var s := 1.0 - 2.0 * l
		var n: String = ["_e", "_d"][l]
		var bravo: float = c["brava"]
		_junta(osso["palpebra" + n], Basis.from_euler(Vector3(lerpf(-0.30 + 0.34 * bravo, 1.15, _pisca), 0, s * 0.42 * bravo)))
		var masca := sin(_t * 3.0 + l * 0.9) * 0.05
		_junta(osso["presa" + n], Basis.from_euler(Vector3(-c["presa"] * 0.5 - masca, 0, s * (c["presa"] + masca))))
		var tateia: float = maxf(0.0, sin(_t * 3.6 + l * PI)) * 0.4 * (1.0 - c["solta"])
		_junta(osso["palpo" + n], Basis.from_euler(Vector3(-c["presa"] * 0.9 - tateia, s * c["presa"] * 0.5, 0)))

# Do ombro à ponta. Plantada, o pé está preso no mundo; solta, a perna vai com o corpo.
func _dobrar_pata(q: Pata) -> void:
	var t := _g[osso["peito"]]
	var ombro := t * (q.ombro - _piv[osso["peito"]])
	var pisa := _no * q.planta
	var aponta := (q.fora * 0.42 - Vector3.UP).normalized()
	if q.u < 1.0:
		aponta = (aponta + q.fora * sin(PI * q.u) * 0.5).normalized()
	if q.solta > 0.0:
		var a: float = c["abre"] + c["ergue"] * ERGUE[q.par] + sin(_t * 7.0 + q.par * 1.9 + q.lado) * 0.28 * c["rema"]
		if q.par == 0:
			a += sin(_t * 17.0 + q.lado) * 0.10 * minf(1.0, c["ergue"])
		var leque := Basis(Vector3.UP, -q.lado * 0.30 * float(c["ergue"]) * ERGUE[q.par])
		var fora := leque * q.fora
		var levanta := Basis(fora.cross(Vector3.UP), a)
		var vai: Vector3 = levanta * (leque * (q.casa - q.ombro)) * (1.0 - 0.12 * c["rema"])
		vai = vai.lerp(fora * 0.16 - Vector3.UP * 0.30 + Vector3(0, 0, -0.35 * q.ombro.z), c["junta"])     # recolhida: a ponta debaixo da barriga
		var ali: Vector3 = ombro + t.basis * vai
		var unha: Vector3 = t.basis * (Basis(fora.cross(Vector3.UP), a * 1.15 - 0.5 * c["junta"]) * (leque * q.ponta)).normalized()
		if q.par == 0:
			var boca: Vector3 = t.basis.inverse() * (_g[osso["cabeca"]] * Vector3(0.07 * q.lado, -0.10, 0.42) - ombro)
			var fio := t.basis.inverse() * Vector3(0.03 * q.lado, 0.62 + 0.20 * sin(_t * 9.0 + q.lado * PI / 2.0), 0.10)
			var esfrega := Vector3(0, 0.09 * sin(_t * 11.0 + q.lado * PI / 2.0), 0.03 * cos(_t * 11.0))
			ali = ali.lerp(ombro + t.basis * (boca + esfrega), c["lava"]).lerp(ombro + t.basis * fio, c["puxa"])
			unha = unha.lerp(t.basis * Vector3(-q.lado * 0.55, -0.35, 0.3), c["lava"]).lerp(Vector3(-q.lado * 0.3, 1, 0), c["puxa"]).normalized()
		pisa = pisa.lerp(ali, q.solta)
		aponta = aponta.lerp(unha, q.solta).normalized()
	var tornozelo := pisa - aponta * q.ponta.length()
	var falta := tornozelo - ombro
	var alcance := q.coxa + q.canela - 0.005
	if falta.length() > alcance:
		falta = falta.limit_length(alcance)
		if q.u >= 1.0 and q.solta < 0.1:   # não estica: anda antes da hora
			q.pode = true
			_erguer(q, 0.09)
	var longe := maxf(falta.length(), absf(q.coxa - q.canela) + 0.01)
	var eixo := falta.normalized()
	var fora_dela := t.basis * q.fora
	var polo := t.basis.y * maxf(0.15, eixo.dot(fora_dela)) - fora_dela * eixo.dot(t.basis.y)   # sempre de lado pra perna, e pra cima
	polo = (polo - eixo * polo.dot(eixo)).normalized()
	var cosseno := clampf((q.coxa * q.coxa + longe * longe - q.canela * q.canela) / (2.0 * q.coxa * longe), -1.0, 1.0)
	var joelho := ombro + eixo * q.coxa * cosseno + polo * q.coxa * sqrt(1.0 - cosseno * cosseno)
	tornozelo = ombro + eixo * longe
	var lado := eixo.cross(polo)
	_g[q.ossos[0]] = Transform3D(_moldura(joelho - ombro, lado) * q.volta[0], ombro)
	_g[q.ossos[1]] = Transform3D(_moldura(tornozelo - joelho, lado) * q.volta[1], joelho)
	_g[q.ossos[2]] = Transform3D(_moldura(aponta, lado) * q.volta[2], tornozelo)

# De onde sai o fio, no mundo: descendo, da ponta da barriga; subindo, de entre as mãos.
func ponta_do_fio() -> Vector3:
	var atras := _g[osso["rabicho"]] * Vector3(0, -0.05, -0.19)
	var maos := (_g[patas[0].ossos[2]] * patas[0].ponta + _g[patas[1].ossos[2]] * patas[1].ponta) * 0.5
	return _onde * atras.lerp(maos, c["puxa"])

# ---------- as poses
func _calmo() -> void:
	alvo = {"bunda": sin(_t * 2.2) * 0.05, "olha": sin(_t * 0.8) * 0.3}
	if no_fio:
		alvo = _no_ar()

# À toa: de vez em quando lava a cara.
func _pasta(_r: float) -> void:
	_calmo()
	if not no_fio and veloz < 0.1:
		var lava := smoothstep(0.55, 0.7, sin(_t * 0.55))
		alvo.merge({"lava": lava, "inclina": -0.10 * lava, "cabeca": 0.12 * lava, "olha": alvo["olha"] * (1.0 - lava)}, true)

# Pendurada no teto, encolhida, de cabeça pra baixo; subindo, mão depois de mão.
func _no_ar() -> Dictionary:
	if sobe_fio:
		return {"solta": 1.0, "puxa": 1.0, "inclina": -0.9, "rema": 0.6, "abre": 0.1, "torce": sin(_t * 9.0) * 0.07}
	return {"solta": 1.0, "junta": 0.55, "inclina": 1.05, "rema": 0.25, "abre": 0.3, "torce": sin(_t * 1.4) * 0.12, "olha": sin(_t * 0.7) * 0.3, "cabeca": -0.35}

func _alerta(_r: float) -> void:
	alvo = {"sobe": 0.06, "cabeca": -0.25, "abre": -0.12, "bunda": 0.10}
	pressa = 11.0
	if no_fio:
		alvo = _no_ar()

# Encarando: levanta as da frente e balança; quanto mais raiva, mais alto, e mais abertos os dentes.
func _ameaca(raiva: float) -> void:
	alvo = {"inclina": -0.12 - 0.2 * raiva, "ergue": 0.7 + 0.7 * raiva, "torce": sin(_t * 6.0) * 0.08, "cabeca": 0.1, "incha": 1.0 + 0.08 * raiva, "bunda": 0.08 + 0.22 * raiva, "presa": 0.15 + 0.3 * raiva, "brava": 0.5 + 0.5 * raiva}
	pressa = 9.0
	if no_fio:
		alvo = _no_ar()

func _procura(_r: float) -> void:
	alvo = {"cabeca": 0.15, "olha": sin(_t * 3.0) * 0.7, "sobe": -0.04, "brava": 0.3}

# Presa na teia: encolhe e se debate aos trancos.
func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.8))
	alvo = {"junta": 0.7, "solta": 0.85, "sobe": -0.10, "torce": sin(_t * 15.0) * 0.16 * puxa, "inclina": sin(_t * 11.0) * 0.12 * puxa, "presa": 0.3, "brava": 0.8, "rema": 0.5 * puxa}
	pressa = 12.0

# No fio: desce de cabeça pra pessoa, balança e abre as pernas. Caindo, junta tudo na frente. No chão, esparrama.
func _queda(fase_dele: int, p: float) -> void:
	match fase_dele:
		Ataque.Fase.AVISA:
			var prende := smoothstep(0.7, 0.85, p)
			alvo = {"solta": 1.0, "inclina": 0.45 + 0.25 * prende, "torce": sin(_t * 5.0) * 0.18 * (1.0 - prende), "ergue": 0.45 + 0.6 * prende, "abre": 0.35 + 0.3 * prende, "rema": 1.0 - 0.7 * prende, "cabeca": -0.45, "incha": 1.0 + 0.1 * prende, "presa": 0.2 + 0.4 * prende, "brava": 1.0}
			pressa = 14.0
		Ataque.Fase.BATE:
			alvo = {"solta": 1.0, "inclina": 0.25, "ergue": 0.6, "abre": 0.5, "cabeca": -0.3, "presa": 0.6, "brava": 1.0}
			pressa = 40.0
		_:
			var fim := smoothstep(0.6, 1.0, p)
			alvo = {"sobe": -0.06 * (1.0 - fim), "abre": 0.75 * (1.0 - fim), "cabeca": 0.2, "olha": sin(_t * 11.0) * 0.35 * (1.0 - fim), "torce": sin(_t * 9.0) * 0.06 * (1.0 - fim), "bunda": -0.2 * (1.0 - fim)}
			pressa = 12.0

# O bote: senta nas de trás, com as da frente lá em cima; pula; e fica achatada.
func _bote(fase_dele: int, p: float) -> void:
	match fase_dele:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.4, p)
			var prende := smoothstep(0.75, 1.0, p)
			alvo = {"inclina": -0.5 * s, "sobe": 0.05 * s, "recua": 0.08 * s + 0.16 * prende, "ergue": 1.35 * s, "cabeca": 0.3 * s, "torce": sin(_t * 40.0) * 0.03 * s, "incha": 1.0 + 0.1 * s, "bunda": 0.42 * s, "presa": 0.5 * s, "brava": 1.0}
			pressa = 14.0
		Ataque.Fase.BATE:
			alvo = {"solta": 1.0, "inclina": lerpf(-0.2, 0.3, p), "sobe": sin(p * PI) * 0.45, "ergue": 0.8 * (1.0 - p), "abre": 0.3, "cabeca": -0.2, "presa": 0.7, "brava": 1.0}
			pressa = 40.0
		_:
			alvo = {"abre": 0.6 * (1.0 - p), "cabeca": 0.15, "olha": sin(_t * 10.0) * 0.3 * (1.0 - p) if tonto else 0.0, "torce": sin(_t * 8.0) * 0.12 * (1.0 - p) if tonto else 0.0}
			pressa = 12.0

# Acabou: vira de barriga pra cima e as pernas se fecham.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.32)
	no_fio = false
	alvo = {"solta": 1.0, "torce": _lado * 2.95, "sobe": 0.30 * sin(PI * u) + 0.04, "junta": smoothstep(0.35, 1.0, u), "abre": 0.5 * (1.0 - u), "rema": 0.4 * (1.0 - u), "cabeca": -0.3}
	pressa = 16.0
