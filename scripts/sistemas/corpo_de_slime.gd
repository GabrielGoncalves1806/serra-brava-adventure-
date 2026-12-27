extends CorpoVivo
class_name CorpoDeSlime
# O corpo do slime: sem perna nem espinha, uma gota de gosma. Duas molas fazem tudo: uma da altura (o que ele perde de altura ganha de largura, então nunca murcha) e uma do balanço, em que o alto dele atrasa.
# A pose só diz pra onde as molas puxam. Pular, cair e apanhar são trancos nelas: `tranco` e `levar`.
# alt = altura, 1 em repouso; largo = quanto engorda além disso; pende = m que o alto fica fora do pé; inclina = rad; boca e olho = abertura; bravo = a sobrancelha.

const CALMO := {"alt": 1.0, "largo": 1.0, "pende": Vector2.ZERO, "inclina": 0.0, "boca": 0.0, "olho": 1.0, "bravo": 0.0, "olha": 0.0, "sobe": 0.0}
const MOLA := 210.0         # da altura: uns dois balanços por segundo
const FREIO := 7.5
const MOLE := 130.0         # do balanço
const FREIO_MOLE := 6.5
const PASSO := 0.012        # s: a mola é dura demais pra um quadro lento
const BAIXO := 0.26         # do chão, nem esborrachado ele passa disto
const TOPO := 0.7           # m: a altura em que o `pende` vale inteiro
const PULO := 0.42          # m do pulo de andar
const NA_HORA := ["sobe"]   # a altura do pulo é a da conta: amaciada, ele não sairia do chão
const ENFEITES := ["broto", "flor", "cogumelo"]

var pulo := 0.0             # 0 a 1, de um pulo de andar; quem manda é o Slime
var enfeite := "broto"      # qual ele tem na cabeça; os outros não aparecem
var _alt := 1.0
var _v_alt := 0.0
var _pende := Vector2.ZERO
var _v_pende := Vector2.ZERO
var _era := Vector3.ZERO     # a velocidade do quadro passado, contada do corpo
var c := {}
var _no_ar := false
var _olha_em := 0.0
var _mira := 0.0
var _larguras := [1.0, 1.0, 1.0, 1.0]

func modelo() -> String:
	return "slime"

# Os que o modelo dele tem.
func enfeites() -> Array:
	return ENFEITES

func montar(pai: Node3D) -> void:
	corpo = Esqueleto.new(modelo(), pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(FOLGA)
	_piv = corpo.casas()
	for i in _piv.size():
		osso[corpo.nomes()[i]] = i
		_g.append(Transform3D(Basis(), _piv[i]))
	c = CALMO.duplicate()

func plantar(onde: Transform3D, chao: Callable) -> void:
	super(onde, chao)
	_era = Vector3.ZERO

func quieto() -> bool:
	return veloz < 0.05 and jeito in ["", "pasta"] and _caiu < 0.0 and pulo <= 0.0 and absf(_v_alt) < 0.05 and _v_pende.length() < 0.05

# Um empurrão na altura: negativo esborracha.
func tranco(quanto: float) -> void:
	_v_alt += quanto

# Levou uma, vinda de `de` (contado do corpo dele, no plano): a gosma vai pro outro lado e volta.
func levar(de: Vector3, forca: float) -> void:
	var foge := -Vector2(de.x, de.z).normalized()
	_v_pende += foge * 2.6 * forca
	_v_alt -= 2.2 * forca

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	dt = minf(dt, QUADRO)
	if dt <= 0.0:
		return
	_t += dt
	_onde = onde
	_chao = chao
	veloz = Vector2(vel.x, vel.z).length()
	_piscar_olho(dt)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in c:
		c[nome] = lerp(c[nome], alvo.get(nome, CALMO[nome]), u) if not nome in NA_HORA or not alvo.has(nome) else alvo[nome]
	_saltar()
	_balancar(dt, onde.basis.orthonormalized().inverse() * vel)
	_moldar()
	corpo.vestir_pronto(_g)

# O pulo de andar, em cima da pose: junta, estica no ar, e se esborracha na volta.
func _saltar() -> void:
	var ar := pulo > Slime.JUNTA and pulo < Slime.CAI
	if ar and not _no_ar:
		tranco(3.4)
	elif _no_ar and not ar:
		tranco(-4.2)
	_no_ar = ar
	if ar:
		var u := inverse_lerp(Slime.JUNTA, Slime.CAI, pulo)
		c["sobe"] = 4.0 * PULO * u * (1.0 - u)
		c["inclina"] = lerpf(-0.16, 0.14, u)
	elif pulo > 0.0 and pulo <= Slime.JUNTA:
		alvo["alt"] = 0.7

func _balancar(dt: float, vel: Vector3) -> void:
	var vai := Vector2(vel.x - _era.x, vel.z - _era.z)
	_era = vel
	_v_pende -= vai.limit_length(3.0) * 0.45   # arrancou: o alto fica pra trás; parou: passa da conta
	var quer: Vector2 = alvo.get("pende", Vector2.ZERO)
	var alto: float = alvo.get("alt", 1.0)
	var partes := ceili(dt / PASSO)
	var h := dt / partes
	for vez in partes:
		_v_alt += ((alto - _alt) * MOLA - _v_alt * FREIO) * h
		_alt += _v_alt * h
		_v_pende += ((quer - _pende) * MOLE - _v_pende * FREIO_MOLE) * h
		_pende += _v_pende * h
	if _alt < BAIXO:
		_alt = BAIXO
		_v_alt = maxf(0.0, _v_alt)
	_alt = minf(_alt, 1.7)
	_pende = _pende.limit_length(0.34)

# Onde um ponto do corpo em repouso está agora, e com que tamanho.
func _no_corpo(p: Vector3) -> Vector3:
	var sobe := clampf(p.y / TOPO, 0.0, 1.2)
	var i := 0
	while i < 2 and p.y > _piv[i + 1].y:
		i += 1
	var gordo := lerpf(_larguras[i], _larguras[i + 1], clampf((p.y - _piv[i].y) / (_piv[i + 1].y - _piv[i].y), 0.0, 1.0))
	return Vector3(p.x * gordo + _pende.x * sobe * sobe, p.y * _alt, p.z * gordo + _pende.y * sobe * sobe)

func _moldar() -> void:
	var fora := pow(_alt, -0.43) * float(c["largo"])
	var onda := clampf(_v_alt * 0.022, -0.16, 0.16)   # descendo, a barra do pé incha antes do alto
	for i in 4:
		_larguras[i] = fora * (1.0 - onda * (1.0 - i / 1.5))
	var giro := Basis(Vector3.RIGHT, c["inclina"])
	var alto := Vector3(0, c["sobe"], 0)
	var meio := Vector3(0, 0.3 * _alt, 0)
	var pousa := func(p: Vector3) -> Vector3: return giro * (p - meio) + meio + alto
	for i in 4:
		var gordo: float = _larguras[i]
		_g[i] = Transform3D(giro * Basis.from_scale(Vector3(gordo, _alt, gordo)), pousa.call(_no_corpo(_piv[i])))
	var olha := Basis(Vector3.UP, c["olha"])
	var chato := lerpf(1.0, _alt, 0.45)
	var aberto := clampf(float(c["olho"]) * (1.0 - _pisca), 0.1, 1.25)
	for l: String in ["e", "d"]:
		var lado := 1.0 if l == "e" else -1.0
		var bravo: float = c["bravo"]
		_na_cara("olho_" + l, giro, olha, pousa, Vector3(1.0, aberto * chato, 1.0), Vector3.ZERO, 0.0)
		_na_cara("sobr_" + l, giro, olha, pousa, Vector3.ONE * maxf(0.02, bravo), Vector3(0, -0.035 * bravo, 0.004), lado * 0.48 * bravo)
	var boca: float = c["boca"]
	_na_cara("boca", giro, olha, pousa, Vector3(lerpf(0.62, 1.25, boca), lerpf(0.24, 1.3, boca) * chato, 1.0), Vector3.ZERO, 0.0)
	# o enfeite vai no alto, e verga mais que o corpo
	var topo: Vector3 = pousa.call(_no_corpo(_piv[osso[enfeites()[0]]]))
	var verga := Basis.from_euler(Vector3(_pende.y * 1.6 - _v_pende.y * 0.09, sin(_t * 1.1) * 0.12, -_pende.x * 1.6 + _v_pende.x * 0.09))
	for nome: String in enfeites():
		_g[osso[nome]] = Transform3D(giro * verga * Basis.from_scale(Vector3.ONE * (1.0 if nome == enfeite else 0.001)), topo)

func _na_cara(nome: String, giro: Basis, olha: Basis, pousa: Callable, tamanho: Vector3, sai: Vector3, torce: float) -> void:
	var p := olha * (_piv[osso[nome]] + sai)
	_g[osso[nome]] = Transform3D(giro * olha * Basis(Vector3.BACK, torce) * Basis.from_scale(tamanho), pousa.call(_no_corpo(p)))

func _piscar_olho(dt: float) -> void:
	_pisca_em -= dt
	if _pisca_em <= 0.0:
		_pisca_em = sorte.randf_range(1.6, 4.5)
	_pisca = 1.0 if _pisca_em < 0.12 else 0.0

# ---------- as poses
func _calmo() -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.55, 0.55) if sorte.randf() < 0.65 else 0.0
		_olha_em = sorte.randf_range(0.8, 2.4)
	alvo = {"alt": 1.0 + sin(_t * 2.3) * 0.035, "olha": _mira * (1.0 if veloz < 0.2 else 0.2), "boca": 0.12}

# À toa: respira fundo, se espreguiça de vez em quando, e balança de contente.
func _pasta(_r: float) -> void:
	_calmo()
	var feliz := smoothstep(0.55, 0.8, sin(_t * 0.6 + 1.0))
	alvo["pende"] = Vector2(sin(_t * 3.6) * 0.10 * feliz, 0.0)
	alvo["boca"] = lerpf(0.12, 0.55, feliz)
	alvo["olho"] = lerpf(1.0, 0.12, feliz)

func _alerta(_r: float) -> void:
	alvo = {"alt": 1.14, "olho": 1.2, "boca": 0.3}
	pressa = 12.0

# Encarando: incha, treme e fecha a cara, cada vez mais.
func _ameaca(raiva: float) -> void:
	alvo = {"alt": 1.04 + 0.05 * sin(_t * 15.0) * raiva, "largo": 1.03 + 0.09 * raiva, "bravo": 0.5 + 0.5 * raiva, "olho": 0.85, "boca": 0.15 + 0.35 * raiva, "pende": Vector2(sin(_t * 21.0) * 0.022 * raiva, 0.05)}
	pressa = 10.0

func _procura(_r: float) -> void:
	alvo = {"alt": 1.1, "olha": sin(_t * 2.4) * 0.8, "bravo": 0.3, "olho": 1.1}

func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.8))
	alvo = {"alt": 0.86 + 0.14 * sin(_t * 9.0) * puxa, "largo": 0.86, "pende": Vector2(sin(_t * 12.0) * 0.13 * puxa, 0.0), "olho": 0.35, "boca": 0.35, "bravo": 0.6}

# O golpe: vira uma panqueca que treme, prende, salta de boca aberta e se esparrama.
func _esborracha(fase: int, p: float) -> void:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.45, p)
			var prende := smoothstep(0.7, 0.92, p)
			alvo = {"alt": lerpf(1.0, 0.52, s) - 0.14 * prende, "largo": 1.0 + 0.06 * s, "bravo": 1.0, "olho": 0.85, "boca": 0.55 * s, "pende": Vector2(sin(_t * 34.0) * 0.03 * s, -0.05 * s)}
			pressa = 14.0
		Ataque.Fase.BATE:
			alvo = {"alt": lerpf(1.42, 1.0, p), "bravo": 1.0, "boca": 1.0, "olho": 1.1, "sobe": 4.0 * 0.62 * p * (1.0 - p), "inclina": lerpf(-0.42, 0.38, p)}
			pressa = 34.0
		_:
			if _ha_golpe != fase:
				tranco(-6.5)
				_v_pende.y += 1.6
			var fim := smoothstep(0.45, 1.0, p)
			alvo = {"alt": lerpf(0.66, 1.0, fim), "olho": lerpf(0.3, 1.0, fim), "boca": 0.4 * (1.0 - fim), "bravo": 0.4}
			if tonto:
				alvo["pende"] = Vector2(cos(_t * 6.0), sin(_t * 6.0)) * 0.12
			pressa = 14.0
	_ha_golpe = fase
var _ha_golpe := 0

# Acabou: estoura no chão e vira poça.
func _cai() -> void:
	var u := minf(1.0, _caiu / 0.3)
	alvo = {"alt": lerpf(0.7, BAIXO, u), "largo": 1.0 + 0.12 * u, "olho": 0.06, "boca": 0.8 * (1.0 - u)}
	pulo = 0.0
	pressa = 24.0
