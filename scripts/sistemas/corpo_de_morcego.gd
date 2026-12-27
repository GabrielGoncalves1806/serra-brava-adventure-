extends CorpoVivo
class_name CorpoDeMorcego
# O morcego: a asa tem braço, punho e três dedos. Desce aberta e sobe meio recolhida, com a ponta atrasada, e o corpo sobe quando ela desce. Pendurado, dorme embrulhado nela.
# vira = 1 de cabeça pra baixo; fecha = 1 embrulhado; asa e ponta = rad pra cima; bate = quanto a asa bate; aberta = 1 com ela em pé, de frente pra quem olha (no voo ela vai deitada);
# tras = 1 com ela varrida pra trás; inclina (+ é de cara pra baixo), torce, cabeca, olha = rad; sobe e leva = m, pra cima e pra frente; boca = rad que abre; orelha = rad, deitada pra trás; olho = 1 fechado.

const CALMO := {"vira": 0.0, "fecha": 0.0, "asa": 0.1, "ponta": -0.1, "bate": 1.0, "aberta": 0.0, "tras": 0.0, "inclina": 0.35, "torce": 0.0, "cabeca": -0.3, "olha": 0.0, "sobe": 0.0, "incha": 1.0, "leva": 0.0, "boca": 0.0, "orelha": 0.0, "olho": 0.0}
const BATIDA := [15.0, 24.0]   # rad/s, parado no ar e na corrida
const DEITA := 1.05            # rad: a asa mais o corpo, no voo

var pendurado := false
var altura := 0.55             # m do corpo: pendurado, o pé fica lá em cima
var ritmo := 0.0               # 0 a 1
var c := {}
var _bate_em := 0.0
var _atras := Vector2.ZERO     # quanto orelha e pé ficam pra trás: pra frente, pros lados
var _v_atras := Vector2.ZERO
var _era_vel := Vector3.ZERO
var _comecou := false

func modelo() -> String:
	return "morcego"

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

func plantar(onde: Transform3D, chao: Callable) -> void:
	super(onde, chao)
	_era_vel = Vector3.ZERO
	if not _comecou:      # cada um na sua hora: um bando não respira junto
		_comecou = true
		_t = sorte.randf() * 9.0
		_bate_em = sorte.randf() * TAU
		if pendurado:
			c.merge({"vira": 1.0, "fecha": 1.0, "bate": 0.0, "inclina": 0.0, "cabeca": 0.0}, true)

func quieto() -> bool:
	return pendurado and jeito in ["", "pasta", "dorme"] and _caiu < 0.0 and c["fecha"] > 0.97

func passar(dt: float, onde: Transform3D, vel: Vector3, _chao_dele: Callable) -> void:
	dt = minf(dt, QUADRO)
	if dt <= 0.0:
		return
	_t += dt
	_onde = onde
	_no = onde.affine_inverse()
	_vel = _vel.lerp(vel, 1.0 - exp(-12.0 * dt))
	veloz = _vel.length()
	var rumo := onde.basis.get_euler().y
	_virou = lerpf(_virou, wrapf(rumo - _rumo, -PI, PI) / dt if _rumo != INF else 0.0, 1.0 - exp(-8.0 * dt))
	_rumo = rumo
	_bate_em = fposmod(_bate_em + dt * lerpf(BATIDA[0], BATIDA[1], ritmo), TAU * 100.0)
	_piscar_olho(dt)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in c:
		c[nome] = lerpf(c[nome], alvo.get(nome, CALMO[nome]), u)
	_atrasar(dt)
	_tronco(dt)
	for l in 2:
		_asa(["_e", "_d"][l], 1.0 - 2.0 * l)
	corpo.vestir_pronto(_g)

func _piscar_olho(dt: float) -> void:
	_pisca_em -= dt
	if _pisca_em <= 0.0:
		_pisca_em = sorte.randf_range(1.2, 4.0)
	_pisca = move_toward(_pisca, 1.0 if _pisca_em < 0.10 or _caiu >= 0.0 else c["olho"], dt * 11.0)

# Orelha e pé são leves: quem arranca ou para deixa eles pra trás.
func _atrasar(dt: float) -> void:
	var arranca := _no.basis.orthonormalized() * (_vel - _era_vel) / maxf(dt, 0.004)
	_era_vel = _vel
	var quer := Vector2(clampf(arranca.z * 0.035 + ritmo * 0.30, -0.6, 0.7), clampf(arranca.x * 0.03, -0.5, 0.5))
	var partes := ceili(dt / 0.012)
	var h := dt / partes
	for vez in partes:
		_v_atras += ((quer - _atras) * 150.0 - _v_atras * 11.0) * h
		_atras += _v_atras * h

func _tronco(_dt: float) -> void:
	var vira: float = c["vira"]
	var bate: float = sin(_bate_em) * float(c["bate"])
	var tr: int = osso["tronco"]
	var tomba := clampf(-_virou * 0.10, -0.45, 0.45) * (1.0 - vira) * minf(1.0, float(c["bate"]) + float(c["tras"]))   # na curva, deita pro lado
	_g[tr] = Transform3D(Basis(Vector3.BACK, c["torce"] + tomba + vira * PI + sin(_t * 60.0) * treme) * Basis(Vector3.RIGHT, c["inclina"]),
		Vector3(0, lerpf(0.3, altura - 0.29, vira) - bate * 0.055 + c["sobe"], c["leva"]))
	var cheio: float = c["incha"] + sin(_t * (1.8 if pendurado else 5.0)) * 0.03
	_junta(osso["folego"], Basis.from_scale(Vector3(cheio, lerpf(1.0, cheio, 0.4), cheio)))
	_junta(osso["cabeca"], Basis.from_euler(Vector3(c["cabeca"] + bate * 0.05, c["olha"], sin(_t * 0.8) * 0.05)))
	_junta(osso["mandibula"], Basis(Vector3.RIGHT, c["boca"]))
	for l in 2:
		var s := 1.0 - 2.0 * l
		var n: String = ["_e", "_d"][l]
		var treme_orelha := sin(_t * 26.0) * 0.16 * smoothstep(0.965, 0.99, sin(_t * 1.3 + l * 2.0))   # de vez em quando uma dá um tique
		_junta(osso["orelha" + n], Basis.from_euler(Vector3(-c["orelha"] - _atras.x * 0.7, 0, s * (treme_orelha - 0.25 * c["orelha"]) + _atras.y * 0.4)))
		_junta(osso["palpebra" + n], Basis.from_euler(Vector3(lerpf(-0.22, 1.72, _pisca), 0, 0)))
		_junta(osso["perna" + n], Basis.from_euler(Vector3((0.35 + _atras.x + 0.10 * sin(_bate_em + l)) * (1.0 - vira), 0, s * 0.12 * (1.0 - vira) + _atras.y * 0.5)))

func _asa(n: String, s: float) -> void:
	var fecha: float = c["fecha"]
	if jeito in ["", "pasta", "dorme"] and pendurado and s > 0.0:   # dormindo, uma hora se espreguiça
		fecha *= 1.0 - 0.75 * smoothstep(0.93, 0.985, sin(_t * 0.62))
	var forca: float = float(c["bate"]) * (1.0 - fecha)
	var bate := sin(_bate_em) + 0.18 * sin(2.0 * _bate_em)
	var volta := maxf(0.0, cos(_bate_em)) * forca        # subindo, ela se recolhe
	var solta: float = 1.0 - fecha
	var tras: float = c["tras"]
	var sobe: float = lerpf(c["asa"] + bate * 0.88 * forca, -0.10, fecha)
	var frente: float = (0.18 - 0.20 * bate * forca) * solta + 0.55 * fecha - 0.75 * tras
	var deita: float = clampf(DEITA - float(c["inclina"]), 0.0, DEITA) * (1.0 - float(c["aberta"])) * solta
	_junta(osso["braco" + n], Basis(Vector3.BACK, s * sobe) * Basis(Vector3.UP, -s * frente) * Basis(Vector3.RIGHT, deita))
	_junta(osso["ante" + n], Basis(Vector3.UP, -s * 0.80 * fecha) * Basis(Vector3.BACK, s * (volta * 0.55 + 0.35 * tras)))
	var atrasa: float = c["ponta"] * solta + sin(_bate_em - 1.1) * 0.55 * forca
	var punho := Basis(Vector3.UP, -s * (1.50 * fecha - 0.55 * tras)) * Basis(Vector3.BACK, s * (atrasa - volta * 0.75 - 0.5 * tras))
	_junta(osso["mao" + n], punho)
	# os dedos de baixo abrem o leque: descendo ficam esticados, subindo chegam perto do primeiro
	_junta(osso["dedo_b" + n], punho * Basis(Vector3.BACK, s * (volta * 0.30 + 0.45 * tras)) * Basis(Vector3.RIGHT, 0.12 * bate * forca))
	_junta(osso["dedo_c" + n], Basis(Vector3.UP, -s * (1.15 * fecha - 0.35 * tras)) * Basis(Vector3.BACK, s * (atrasa * 0.6 - volta * 0.15 + 0.35 * tras)) * Basis(Vector3.RIGHT, 0.18 * bate * forca))

# ---------- as poses
func _voando() -> Dictionary:
	return {"inclina": 0.2 + 0.55 * ritmo, "cabeca": -0.15 - 0.5 * ritmo, "orelha": 0.35 * ritmo}

func _dormindo() -> Dictionary:
	return {"vira": 1.0, "fecha": 1.0, "bate": 0.0, "inclina": 0.0, "cabeca": 0.12, "aberta": 1.0, "torce": sin(_t * 1.1) * 0.05, "incha": 1.0 + 0.04 * sin(_t * 1.8), "olho": 1.0, "orelha": 0.25}

func _calmo() -> void:
	alvo = _dormindo() if pendurado else _voando()
	pressa = 9.0

# Pendurado, abriu o olho: a cabeça sai de dentro das asas.
func _alerta(_r: float) -> void:
	_calmo()
	pressa = 12.0
	if pendurado:
		alvo.merge({"fecha": 0.70, "cabeca": -0.35, "olha": sin(_t * 2.4) * 0.5, "olho": 0.0, "orelha": -0.12}, true)

# Abre as asas ainda pendurado, balança e guincha.
func _ameaca(raiva: float) -> void:
	_calmo()
	pressa = 11.0
	if pendurado:
		alvo.merge({"fecha": 0.25 * (1.0 - raiva), "asa": 0.35 + 0.35 * raiva, "ponta": 0.1, "cabeca": -0.5, "torce": sin(_t * 7.0) * 0.16, "bate": 0.12 + 0.3 * raiva, "olho": 0.0, "orelha": 0.3 * raiva, "boca": 0.25 + 0.35 * raiva}, true)

func _procura(_r: float) -> void:
	_calmo()
	alvo["olha"] = sin(_t * 3.4) * 0.8
	alvo["olho"] = 0.0

func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.8))
	alvo = {"fecha": 0.85, "bate": 0.0, "inclina": -0.1, "torce": sin(_t * 16.0) * 0.25 * puxa, "cabeca": 0.1, "boca": 0.4 * puxa, "orelha": 0.5}
	pressa = 12.0

# O aviso: para no ar, empina, abre tudo, guincha e treme. Mergulha de cabeça com as asas pra trás. Depois, zonzo e baixinho.
func _mergulho(fase_dele: int, p: float) -> void:
	match fase_dele:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.25, p)
			var prende := smoothstep(0.55, 0.75, p)
			alvo = {"inclina": -0.45 * s - 0.2 * prende, "asa": 0.45 * s + 0.35 * prende, "ponta": 0.25 * s, "bate": 0.45 * (1.0 - s) + 0.1, "aberta": s, "cabeca": 0.2 * s, "sobe": 0.12 * s + 0.12 * prende, "leva": -0.25 * prende, "incha": 1.0 + 0.12 * s, "torce": sin(_t * 44.0) * 0.05 * s, "boca": 0.65 * s, "orelha": 0.15 * s}
			pressa = 15.0
		Ataque.Fase.BATE:
			alvo = {"inclina": 1.25, "asa": -0.10, "ponta": -0.3, "bate": 0.0, "tras": 1.0, "cabeca": -1.0, "leva": 0.1, "boca": 0.5, "orelha": 0.9}
			pressa = 40.0
		_:
			alvo = {"inclina": 0.1, "asa": -0.1, "bate": 0.7, "cabeca": 0.15, "olha": sin(_t * 10.0) * 0.45 * (1.0 - p), "torce": sin(_t * 7.0) * 0.3 * (1.0 - p)}
			if tonto:
				alvo.merge({"asa": -0.5, "ponta": -0.4, "bate": 0.12, "cabeca": 0.3, "olha": sin(_t * 8.0) * 0.6, "torce": sin(_t * 5.0) * 0.25, "olho": 0.4, "orelha": 0.4}, true)
			pressa = 12.0

# Acabou: dá uma cambalhota no ar, com as asas soltas pra cima, e cai.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.5)
	pendurado = false
	alvo = {"torce": _lado * 2.6 * u, "inclina": 0.6, "bate": 0.0, "asa": 0.9, "ponta": 0.5, "aberta": 0.4, "sobe": 0.18 * sin(PI * minf(1.0, u * 2.0)) - 0.55 * u * u, "cabeca": 0.4, "boca": 0.4, "orelha": 0.5}
	pressa = 18.0
