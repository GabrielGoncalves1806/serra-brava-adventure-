extends RefCounted
class_name CorpoDeRainha
# Põe no esqueleto da Aranha-rainha a pose que a PoseDeRainha diz, com o que dá vida: cada pé planta no chão ou no fio e só sai quando ficou pra trás, em onda, nunca com o vizinho no ar;
# o corpo vai com as pernas, a barriga atrasa e balança, os olhos e a cabeça seguem quem está ali, os palpos tateiam, ela respira e pisca. Só desenho.

const LANCE := 1.2        # do ombro à ponta do pé, em vezes a distância do ombro ao tornozelo, no plano
const NO_AR := 4          # pés, ao mesmo tempo
const PASSADA := 0.46     # m que um pé fica pra trás antes de sair, correndo
const LEVA_S := 0.27      # no ar, andando devagar
const LEVANTA := 0.42     # m
const DE_VEZ := 1.15      # m: longe assim ele sai de qualquer jeito
const PARES := 4

class Perna:
	var par := 0
	var lado := 1.0
	var ossos: Array[String]
	var ombro := Vector3.ZERO     # em repouso, contado do pé dela
	var casa := Vector3.ZERO      # onde a ponta pisa com ela parada
	var fora := Vector3.ZERO      # pra onde a perna sai, no plano
	var ponta := Vector3.ZERO     # do tornozelo à ponta, em repouso
	var planta := Vector3.ZERO    # no mundo
	var de := Vector3.ZERO
	var ate := Vector3.ZERO
	var p := 1.0                  # 1 = apoiado
	var dura := 0.2
	var fase := 0.0               # cada uma na sua hora

var corpo: Esqueleto
var onde := Transform3D.IDENTITY  # o pé dela no mundo; em cena, é tirado sozinho
var segura := Callable()   # (Vector3) -> Vector3: onde um pé que quer pisar ali encosta de verdade: o chão, o teto ou o fio mais perto. Sem ela, onde quis
var pendurada := false
var pisou := 0
var brava := 0.0           # 0 a 1: na segunda fase a pálpebra não sobe mais
var _t := 0.0
var _agora: Dictionary = PoseDeRainha.EM_PE.duplicate()
var _pernas: Array[Perna] = []
var _barriga := Esqueleto.Corrente.new(["bunda", "rabicho"], 90.0, 48.0)
var _era_y := 0.0
var _caia := 0.0
var _virava := 0.0
var _mira := Vector2.ZERO      # pra baixo, pros lados: quanto a cabeça e os olhos já viraram
var _vai := Vector3.ZERO       # quanto o corpo segue os pés
var _pisca_em := 2.0
var _fecha := 0.0
var _montou := false

func montar(em: Node3D) -> void:
	corpo = Esqueleto.new("aranha_rainha", em)
	for k in PARES * 2:
		var q := Perna.new()
		var nome := "%d%s" % [k / 2 + 1, ["_e", "_d"][k % 2]]
		q.par = k / 2
		q.lado = 1.0 - 2.0 * (k % 2)
		q.ossos = ["coxa_" + nome, "canela_" + nome, "pe_" + nome]
		q.ombro = corpo.casa(q.ossos[0])
		var falta := corpo.casa(q.ossos[2]) - q.ombro
		falta.y = 0.0
		q.fora = falta.normalized()
		q.casa = Vector3(q.ombro.x, 0, q.ombro.z) + falta * LANCE
		q.ponta = q.casa - corpo.casa(q.ossos[2])
		q.fase = q.par * 1.9 + (k % 2) * 2.6
		_pernas.append(q)

# anda = a velocidade dela no mundo; olha = pra onde está a pessoa, contado da frente dela (Vector3.ZERO = ninguém)
func passar(ataque: Ataque, jeito: String, anda: Vector3, olha: Vector3, dt: float) -> void:
	_t += dt
	var nome: String = ataque.golpe["jeito"] if ataque.ativo() else jeito
	var alvo := PoseDeRainha.quadro(nome, ataque.fase, ataque.p, _t, clampf(anda.length() / 3.4, 0.0, 1.2), pendurada)
	var pressa := 7.0
	if ataque.ativo():
		pressa = {Ataque.Fase.AVISA: 10.0, Ataque.Fase.BATE: 24.0}.get(ataque.fase, 9.0)
	if nome in ["cai", "queda"]:
		pressa = 16.0
	_ir(alvo, 1.0 - exp(-pressa * dt))
	_achar()
	var vira := onde.basis.get_euler().y
	var virou := wrapf(vira - _virava, -PI, PI) if _montou else 0.0
	var caindo: float = (onde.origin.y + _agora["sobe"].y - _era_y) / dt if _montou else 0.0
	_virava = vira
	_era_y = onde.origin.y + _agora["sobe"].y
	if not _montou:
		_montou = true
		_plantar()
	_barriga.passar(_alvo_da_barriga(), Vector2(clampf((caindo - _caia) * 0.045, -0.3, 0.3) * _de_pe(), virou * 0.7), 1.6 if ataque.fase == Ataque.Fase.BATE else 1.0, dt)
	_caia = lerpf(_caia, caindo, 1.0 - exp(-30.0 * dt))
	_olhar(olha, dt)
	_piscar(dt)
	_caminhar(anda, dt)

func _ir(alvo: Dictionary, u: float) -> void:
	if _agora["corpo"].z > PI + 0.5 and alvo["corpo"].z < 1.0:  # deu a volta inteira pra se levantar: não desfaz
		_agora["corpo"].z -= TAU
	for nome: String in PoseDeRainha.EM_PE:
		_agora[nome] = _agora[nome].lerp(alvo[nome], u)

# Já na pose, parada no lugar: foto e teste.
func saltar(jeito: String, fase := Ataque.Fase.NADA, p := 0.0, t := 0.0) -> void:
	_t = t
	_agora = PoseDeRainha.quadro(jeito, fase, p, t, 0.0, pendurada)
	_barriga.saltar(_alvo_da_barriga())
	_fecha = _agora["olho"].x
	_montou = true
	_achar()
	_virava = onde.basis.get_euler().y
	_era_y = onde.origin.y + _agora["sobe"].y
	_plantar()

# 1 de pé, -1 de barriga pra cima.
func _de_pe() -> float:
	return cos(_agora["corpo"].z)

func _alvo_da_barriga() -> PackedVector2Array:
	var vivo: float = _agora["vivo"].x
	return PackedVector2Array([Vector2(_agora["bunda"].x + sin(_t * 1.3) * 0.03 * vivo, _agora["bunda"].y + sin(_t * 0.8) * 0.05 * vivo), Vector2(_agora["rabicho"].x + sin(_t * 1.3 - 0.8) * 0.04 * vivo, _agora["rabicho"].y + sin(_t * 0.8 - 0.8) * 0.06 * vivo)])

# A cabeça vai um pouco, os olhos vão o resto. Contado do corpo dela, então vale também de cabeça pra baixo.
func _olhar(olha: Vector3, dt: float) -> void:
	var quer: Vector2 = Vector2(sin(_t * 0.9) * 0.05, sin(_t * 0.47) * 0.35 + sin(_t * 1.13) * 0.15) * _agora["vivo"].x
	if olha != Vector3.ZERO:
		var d := (Basis.from_euler(_agora["corpo"]).inverse() * (olha - Vector3(0, 1.4 + _agora["sobe"].y, 0.6))).normalized()
		quer = Vector2(clampf(-asin(clampf(d.y, -1.0, 1.0)), -0.8, 0.8), clampf(atan2(d.x, d.z), -1.1, 1.1))
	_mira = _mira.lerp(quer, 1.0 - exp(-5.0 * dt))

func _piscar(dt: float) -> void:
	_pisca_em -= dt
	if _pisca_em < -0.13:
		_pisca_em = 1.4 + fposmod(_t * 7.31, 3.0)
	_fecha = move_toward(_fecha, 1.0 if _pisca_em < 0.0 and _agora["vivo"].x > 0.5 else _agora["olho"].x, dt * 13.0)
	if brava > 0.0 and _agora["olho"].x >= 0.0:
		_agora["olho"].x = maxf(_agora["olho"].x, 0.42 * brava)

# Quem está em cena diz onde está.
func _achar() -> void:
	var pai := corpo.pele.get_parent() as Node3D
	if pai.is_inside_tree():
		onde = pai.global_transform

# ---------- os pés

# Onde este pé quer pisar, no mundo, com ela aqui.
func _quer(q: Perna) -> Vector3:
	var pes: Vector3 = _agora["pes"]
	var p := onde * Vector3(lerpf(q.ombro.x, q.casa.x, pes.z), pes.y, lerpf(q.ombro.z, q.casa.z, pes.z))
	return p

func _apoio(p: Vector3) -> Vector3:
	return segura.call(p) if segura.is_valid() else p

func _plantar() -> void:
	for q in _pernas:
		q.planta = _apoio(_quer(q))
		q.p = 1.0

func _solta(q: Perna) -> float:
	return clampf(_agora["par_%d" % (q.par + 1)].x, 0.0, 1.0)

# Os vizinhos dela, do mesmo lado e o par do outro, estão apoiados?
func _livre(k: int) -> bool:
	for v: int in [k - 2, k + 2, k ^ 1]:
		if v >= 0 and v < _pernas.size() and _pernas[v].p < 0.62 and _solta(_pernas[v]) < 0.5:
			return false
	return true

func _caminhar(anda: Vector3, dt: float) -> void:
	var depressa := clampf(anda.length() / 3.0, 0.0, 1.6)
	var limite := lerpf(0.2, PASSADA, minf(depressa * 1.3, 1.0))
	var no_ar := 0
	var atrasada := -1
	var pior := 1.0
	for k in _pernas.size():
		var q := _pernas[k]
		if _solta(q) > 0.5:      # solta do apoio: quando voltar, pisa onde ela estiver
			q.planta = _apoio(_quer(q))
			q.p = 1.0
			continue
		if q.p < 1.0:
			q.p = minf(1.0, q.p + dt / q.dura)
			q.ate = _apoio(_quer(q) + anda * q.dura * (1.0 - q.p + 0.75))
			q.planta = q.de.lerp(q.ate, smoothstep(0.0, 1.0, q.p))
			if q.p >= 1.0:
				pisou += 1
			else:
				no_ar += 1
	for vez in NO_AR - no_ar:
		atrasada = -1
		pior = 1.0
		for k in _pernas.size():
			var q := _pernas[k]
			if q.p < 1.0 or _solta(q) > 0.5:
				continue
			var falta := (_apoio(_quer(q)) - q.planta).length()
			if falta > DE_VEZ or falta / limite > pior and _livre(k):
				pior = maxf(pior, falta / limite)
				atrasada = k
		if atrasada < 0:
			return
		var sai := _pernas[atrasada]
		sai.de = sai.planta
		sai.p = 0.0
		sai.dura = LEVA_S / (0.8 + 0.75 * depressa) * (0.92 + 0.05 * sai.par)

# ---------- vestindo o esqueleto

func vestir(inclina: float, treme: float) -> void:
	var c := corpo
	var vivo: float = _agora["vivo"].x
	var ar := sin(_t * 1.9) * vivo
	var passo := _balanco()
	var gira: Vector3 = _agora["corpo"]
	var sacode := sin(treme * 60.0) * treme * 0.08
	c.girar_em("peito", gira + Vector3(passo.z * 0.5 - sin(inclina * PI) * 0.1, 0, passo.x * 0.35 + sacode))
	c.deslocar("peito", _agora["sobe"] + Vector3(passo.x * 0.25, passo.y * 0.12 + ar * 0.02, passo.z * 0.2))
	c.girar_em("bunda", Vector3(_barriga.x[0].x, _barriga.x[0].y, 0))
	c.girar_em("rabicho", Vector3(_barriga.x[1].x, _barriga.x[1].y, 0))
	var enche: float = _agora["folego"].x + ar * 0.018 + 0.05 * sin(clampf(inclina, 0.0, 1.0) * PI)
	c.escalar("folego", Vector3(1.0 + enche, 1.0 + enche, 1.0 + enche * 0.6))
	c.girar_em("cabeca", _agora["cabeca"] + Vector3(_mira.x * 0.45, _mira.y * 0.45, sin(_t * 0.6) * 0.05 * vivo + sacode))
	var presas: Vector3 = _agora["presas"]
	var palpos: Vector3 = _agora["palpos"]
	for l in 2:
		var s := 1.0 - 2.0 * l
		var n: String = ["_e", "_d"][l]
		c.girar_em("olho" + n, Vector3(clampf(_mira.x * 0.7, -0.5, 0.5), clampf(_mira.y * 0.65, -0.55, 0.55), 0))
		var raiva := smoothstep(0.15, 0.45, _agora["olho"].x) if _agora["vivo"].x > 0.5 else 0.0
		c.girar_em("palpebra" + n, Vector3(lerpf(-0.72, 1.0, clampf(_fecha, 0.0, 1.0)) + minf(_fecha, 0.0), 0, s * lerpf(-0.14, 0.62, raiva)))  # parada, cai pra fora; brava, desce em V
		var masca := sin(_t * 2.6 + l * 0.9) * 0.03 * vivo
		c.girar_em("presa" + n, Vector3(-presas.y - masca, 0, presas.x * s + masca * s))
		c.girar_em("dente" + n, Vector3(-presas.z, 0, presas.x * 0.5 * s))
		var tateia := maxf(0.0, sin(_t * 3.1 + l * PI)) * 0.28 * vivo
		c.girar_em("palpo" + n, Vector3(-palpos.x * 0.7 - tateia, palpos.y * s, 0))
		c.girar_em("palpo_b" + n, Vector3(-palpos.x * 0.6 + tateia * 1.6, 0, 0))
	for q in _pernas:
		_por(q)
	c.pintar(&"fogo", 1.2)
	c.pintar(&"brasa", _agora["brilho"].x * (0.8 + 0.2 * sin(_t * 9.0)))
	c.vestir()

# O corpo segue os pés: pro lado e pra frente pra onde eles estão, e sobe um pouco quando um par está no ar.
func _balanco() -> Vector3:
	var soma := Vector3.ZERO
	var ergue := 0.0
	var volta := onde.basis.inverse()
	var n := 0
	for q in _pernas:
		if _solta(q) > 0.5:
			continue
		soma += (volta * (q.planta - _quer(q))).limit_length(0.6)
		ergue += sin(PI * q.p) if q.p < 1.0 else 0.0
		n += 1
	if n == 0:
		_vai = _vai.lerp(Vector3.ZERO, 0.2)
	else:
		_vai = _vai.lerp(Vector3(soma.x / n, ergue / n, soma.z / n), 0.25)
	return _vai

func _por(q: Perna) -> void:
	var t := corpo.agora("peito")
	var pose: Vector3 = _agora["par_%d" % (q.par + 1)]
	var solta := _solta(q)
	var cima := t.basis.y
	var alto := clampf(_agora["pes"].y / PoseDeRainha.ALTO, 0.0, 1.0)
	var ombro := t * (q.ombro - corpo.casa("peito"))
	var pousa := onde.affine_inverse() * q.planta
	var chao := Vector3.UP * (1.0 - 2.0 * alto)                        # pra que lado fica o corpo, visto do apoio
	if q.p < 1.0:
		pousa += chao * sin(PI * q.p) * LEVANTA
	var sai := (pousa - ombro) - chao * (pousa - ombro).dot(chao)
	sai = sai.normalized() if sai.length() > 0.05 else q.fora
	var aponta := (sai * 0.42 - chao).normalized()
	if q.p < 1.0:
		aponta = (aponta + sai * sin(PI * q.p) * 0.5).normalized()
	var dobra := cima + sai * 0.35
	if solta > 0.0:
		var leque: Vector3 = _agora["leque"]
		var vira := (leque.x * signf(q.fora.x) * -1.0 + leque.y)
		var fora := t.basis * q.fora.rotated(Vector3.UP, vira)
		var rema: Vector3 = _agora["rema"]
		var puxa: Vector3 = _agora["puxa"]
		var a := _t * rema.y * TAU * (0.85 + 0.05 * q.par) + q.fase * 2.3
		var no_ar := ombro + fora * (pose.y + sin(a) * rema.x) + cima * (pose.z + cos(a * 0.83 + q.fase) * rema.x)
		no_ar += t.basis.z * (puxa.z + sin(_t * puxa.y * TAU + q.fase) * puxa.x) * (1.0 if puxa.x > 0.0 else 0.0)
		var ang: float = _agora["unha"].x + sin(a * 0.9 + 1.0) * rema.x * 0.8
		pousa = pousa.lerp(no_ar, solta)
		aponta = (aponta.lerp(fora * sin(ang) - cima * cos(ang), solta)).normalized()
		var eixo := (no_ar - ombro).normalized()
		dobra = dobra.lerp(cima * eixo.dot(fora) - fora * eixo.dot(cima), solta)  # sempre de lado pra perna: na linha dela, o joelho não saberia pra onde ir
		sai = sai.lerp(fora, solta).normalized()
	var comprida := q.ponta.length()
	var pisa := Esqueleto.leva(q.ponta, q.fora.cross(Vector3.UP), aponta, sai.cross(cima))
	corpo.por_o_pe(q.ossos[0], q.ossos[1], q.ossos[2], pousa - aponta * comprida, dobra, pisa)
