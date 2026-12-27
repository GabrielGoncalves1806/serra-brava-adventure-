extends CorpoVivo
class_name CorpoDeMimico
# O corpo do mímico: um baú com dobradiça. Fechado, a única coisa que mexe é a tampa, que respira. Aberto, é boca: os dentes saem, a língua pende e balança, os olhos acendem lá dentro, e ele anda aos pulos, batendo a tampa.
# Pose escreve em `alvo`: abre = rad da tampa; lingua = 0 guardada, 1 pra fora; olho; alt = altura da caixa, 1 em repouso; sobe = m; inclina e torce = rad.

const CALMO := {"abre": 0.0, "lingua": 0.0, "olho": 0.0, "alt": 1.0, "sobe": 0.0, "inclina": 0.0, "torce": 0.0, "olha": 0.0}
const NA_HORA := ["sobe"]
const LINGUAS := ["lingua_1", "lingua_2", "lingua_3", "lingua_4"]
const PULO := 0.30
const LIVRE := 1.3
const RESPIRA := 0.050       # rad da tampa: é por aí que se repara nele

var pulo := 0.0              # 0 a 1, de um pulo de andar
var folga := LIVRE           # m do meio dele até a pedra que está atrás: quem mede é o Mimico
var fechado := true          # fingindo
var c := CALMO.duplicate()
var _cv := 0.0               # a tampa é pesada: passa da conta e volta
var _abre := 0.0
var _cantos: Array[Vector3] = []   # da tampa, contados da dobradiça
var _solta: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]   # cada gomo da língua: pra cima e pros lados
var _sv: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

func modelo() -> String:
	return "mimico"

func montar(pai: Node3D) -> void:
	corpo = Esqueleto.new(modelo(), pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(FOLGA)
	_piv = corpo.casas()
	for i in _piv.size():
		osso[corpo.nomes()[i]] = i
		_g.append(Transform3D(Basis(), _piv[i]))
	_achar_os_cantos()

func _achar_os_cantos() -> void:
	var a := corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var de: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var tampa: int = osso["tampa"]
	var dela := AABB()   # a dobradiça entra na conta, e não atrapalha: é um canto dela
	for i in pontos.size():
		if int(de[i * 4]) == tampa:
			dela = dela.expand(pontos[i] - _piv[tampa])
	for i in 8:
		_cantos.append(dela.get_endpoint(i))

# A tampa aberta passa da caixa pra trás. Com pedra ali, o corpo sai pra frente o tanto que falta: fechado, nada, e ele fica onde um baú ficaria.
func _empurra(raiz: Transform3D, abre: Basis) -> float:
	if _abre < 0.2:   # respirando e espiando, nem um dedo
		return 0.0
	var fundo := 0.0
	var tampa := raiz * Transform3D(abre, _piv[osso["tampa"]])
	for p in _cantos:
		fundo = minf(fundo, (tampa * p).z)
	return maxf(0.0, -folga - fundo) * smoothstep(0.2, 0.3, _abre)

func quieto() -> bool:
	return false   # a respiração não pode engasgar: é ela que entrega

func abertura() -> float:
	return _abre

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	dt = minf(dt, QUADRO)
	if dt <= 0.0:
		return
	_t += dt
	_onde = onde
	_chao = chao
	veloz = Vector2(vel.x, vel.z).length()
	_pisca_em -= dt
	if _pisca_em <= 0.0:
		_pisca_em = sorte.randf_range(1.8, 4.0)
	if pulo > 0.0 and not alvo.has("sobe"):
		var u := clampf((pulo - 0.2) / 0.55, 0.0, 1.0)
		alvo["sobe"] = 4.0 * PULO * u * (1.0 - u)
		alvo["abre"] = float(alvo.get("abre", 0.4)) + 0.55 * sin(u * PI)
		alvo["inclina"] = lerpf(-0.18, 0.16, u)
	var u2 := 1.0 - exp(-pressa * dt)
	for nome: String in c:
		c[nome] = alvo[nome] if nome in NA_HORA and alvo.has(nome) else lerpf(c[nome], alvo.get(nome, CALMO[nome]), u2)
	_bater_a_tampa(dt)
	_moldar(dt)
	corpo.vestir_pronto(_g)

func _bater_a_tampa(dt: float) -> void:
	var partes := ceili(dt / 0.012)
	for vez in partes:
		var h := dt / partes
		_cv += ((float(c["abre"]) - _abre) * 420.0 - _cv * 22.0) * h
		_abre += _cv * h
		if _abre < 0.0:   # bateu na caixa
			_abre = 0.0
			_cv = absf(_cv) * 0.22

func _moldar(dt: float) -> void:
	var giro := Basis.from_euler(Vector3(c["inclina"], c["olha"], c["torce"]))
	var alt: float = c["alt"]
	var raiz := Transform3D(giro * Basis.from_scale(Vector3(1.0 + (1.0 - alt) * 0.35, alt, 1.0 + (1.0 - alt) * 0.35)), Vector3(0, c["sobe"], 0))
	raiz.origin.z += _empurra(raiz, Basis(Vector3.RIGHT, -_abre))
	_g[osso["caixa"]] = raiz
	var tampa := raiz * Transform3D(Basis(Vector3.RIGHT, -_abre), _piv[osso["tampa"]])
	_g[osso["tampa"]] = tampa
	var boca := smoothstep(0.03, 0.30, _abre)
	for par: Array in [["dentes_c", tampa * Transform3D(Basis(), _piv[osso["dentes_c"]] - _piv[osso["tampa"]])], ["dentes_b", raiz * Transform3D(Basis(), _piv[osso["dentes_b"]])]]:
		_g[osso[par[0]]] = par[1] * Transform3D(Basis.from_scale(Vector3(1, maxf(0.05, boca), 1)), Vector3.ZERO)
	for k in range(1, 5):
		var pe := raiz * _piv[osso["pe_%d" % k]]
		var anda := sin(_t * 16.0 + k * 1.6) * 0.25 if c["sobe"] > 0.02 else 0.0
		_g[osso["pe_%d" % k]] = Transform3D(giro * Basis(Vector3.RIGHT, anda), pe)
	var olho := maxf(0.01, float(c["olho"]) * boca)
	var aberto := 0.12 if _pisca_em < 0.12 else 1.0
	for l: String in ["olho_e", "olho_d"]:
		_g[osso[l]] = raiz * Transform3D(Basis.from_scale(Vector3(olho, olho * aberto, olho)), _piv[osso[l]])
	_por_a_lingua(raiz, dt, boca)

# Guardada, ela é um nada dentro da boca. Pra fora, cada gomo cai mais que o anterior, e atrasa quando ele vira.
func _por_a_lingua(raiz: Transform3D, dt: float, boca: float) -> void:
	var fora: float = c["lingua"]
	var t := raiz * Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.02, minf(1.0, fora * 1.6) * boca)), _piv[osso["lingua_1"]])
	_g[osso["lingua_1"]] = t
	for k in range(1, 4):
		var quer := Vector2(0.10 + 0.42 * k * (1.0 - smoothstep(0.6, 1.0, fora)) + (0.32 * k - 0.1) * fora + 0.10 * sin(_t * 5.0 - k), sin(_t * 3.4 - k * 0.9) * 0.16 * fora)
		_sv[k] += ((quer - _solta[k]) * 120.0 - _sv[k] * 9.0) * minf(dt, 0.03)
		_solta[k] += _sv[k] * minf(dt, 0.03)
		var passo := _piv[osso[LINGUAS[k]]] - _piv[osso[LINGUAS[k - 1]]]
		t = t * Transform3D(Basis.from_euler(Vector3(_solta[k].x, _solta[k].y, 0)), passo)
		_g[osso[LINGUAS[k]]] = t

# ---------- as poses
# Fingindo: a tampa sobe um tico, devagar, e desce.
func _finge(_r: float) -> void:
	alvo = {"abre": RESPIRA * pow(maxf(0.0, sin(_t * 1.5)), 2.0)}
	pressa = 6.0

# Alguém bem perto: um olho espia pela fresta.
func _espia(_r: float) -> void:
	alvo = {"abre": 0.13 + 0.02 * sin(_t * 1.7), "olho": 0.75}
	pressa = 4.0

func _calmo() -> void:
	alvo = {"abre": 0.32 + 0.07 * sin(_t * 2.6), "lingua": 0.75, "olho": 1.0, "torce": sin(_t * 1.8) * 0.03}
	pressa = 9.0

func _pasta(_r: float) -> void:
	_calmo()

func _alerta(_r: float) -> void:
	alvo = {"abre": 0.45, "lingua": 0.5, "olho": 1.1, "alt": 1.05}

func _ameaca(raiva: float) -> void:
	alvo = {"abre": 0.45 + 0.35 * raiva + 0.12 * absf(sin(_t * 13.0)) * raiva, "lingua": 0.9, "olho": 1.1, "inclina": -0.10, "torce": sin(_t * 17.0) * 0.03 * raiva}
	pressa = 11.0

func _procura(_r: float) -> void:
	alvo = {"abre": 0.35, "lingua": 0.6, "olho": 1.0, "olha": sin(_t * 2.2) * 0.6}

func _enrolado(_r: float) -> void:
	alvo = {"abre": 0.10 + 0.10 * maxf(0.0, sin(_t * 9.0)), "torce": sin(_t * 12.0) * 0.07, "olho": 0.6}

# Susto em quem abriu: a tampa salta, tudo aparece, e aí vem a dentada. É o aviso inteiro, como o de qualquer bicho.
func _dentada(fase: int, p: float) -> void:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.25, p)
			var prende := smoothstep(0.72, 0.94, p)
			alvo = {"abre": 1.55 * s, "lingua": 1.0 - 0.6 * prende, "olho": 1.25, "alt": 1.0 - 0.16 * prende, "inclina": -0.24 * s, "torce": sin(_t * 30.0) * 0.03 * s}
			pressa = 20.0
		Ataque.Fase.BATE:
			alvo = {"abre": 1.5 if p < 0.55 else 0.0, "lingua": 0.1, "olho": 1.2, "sobe": 4.0 * 0.45 * p * (1.0 - p), "inclina": lerpf(-0.35, 0.45, p)}
			pressa = 40.0
		_:
			var solta := smoothstep(0.35, 0.8, p)
			alvo = {"abre": 0.75 * solta + (0.10 * absf(sin(_t * 9.0)) if tonto else 0.0), "lingua": solta, "olho": lerpf(0.4, 1.0, solta), "inclina": 0.20 * (1.0 - solta), "torce": sin(_t * 5.0) * 0.12 if tonto else 0.0}
			pressa = 12.0

# Vencido: a tampa cai aberta, a língua escorre, os olhos fecham.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.35)
	alvo = {"abre": 1.9 * u, "lingua": 1.0, "olho": 1.0 - u, "alt": 1.0 - 0.22 * u, "inclina": -0.12 * u, "torce": 0.12 * _lado * u}
	pressa = 16.0
