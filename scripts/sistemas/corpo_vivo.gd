extends RefCounted
class_name CorpoVivo
# O que todo corpo de pele inteira (Esqueleto) que anda com os próprios pés tem em comum: o tempo dos passos, o pé preso no mundo e a perna que dobra.
# O pé que está no chão fica preso num ponto do mundo até a hora de levantar: não escorrega, nem virando, nem mudando de passo. O corpo é que passa por cima dele.
# Quem estende: Quadrupede e Bipede. Por quadro: posar, e passar(dt, onde está, velocidade no mundo, altura do chão). Só desenho: nada aqui muda onde o bicho está.

const QUADRIL := 0.67      # m: a perna de quem serviu de régua (o lobo). Bicho maior dá passada maior e mais lenta
const FOLGA := 0.9          # m em volta da pele: o quanto a pose sai da de repouso
const QUADRO := 0.1         # s: o maior passo que a conta aguenta
const PARADO := 0.12       # m/s: abaixo disto não anda, só acerta os pés
const ERRO := 0.055        # m que o pé aguenta fora do lugar, parado
# em que ponto da volta cada pata toca o chão (na ordem de `pernas`), quanto da volta ela fica nele, voltas por segundo (fixo + por m/s), quanto a pata sobe,
# quanto o corpo sobe (+) ou afunda (-) em cima da pata de apoio, quanto ele salta com as quatro no ar, e quanto a espinha dobra
var andar := {}
var troca := [1.95, 3.2]   # m/s: do passo pro trote, e do trote pro galope. Em duas pernas são o passo, o passo ligeiro e a corrida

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
	var volta: Array[Basis] = []      # desfaz a direção de repouso de cada osso
	var meta_giro := 0.0
	var mao := false                  # no peito, e não no chão
	func no_chao() -> bool: return u >= 1.0 and not solta and not mao

var estica := 1.07          # quanto a perna presa passa do tamanho antes de largar o chão
var corpo: Esqueleto
var pernas: Array[Perna] = []
var osso := {}
var _piv: PackedVector3Array
var _pai: PackedInt32Array
var _g: Array[Transform3D] = []      # cada osso, no espaço do modelo
var _sai: PackedVector3Array         # de cada osso, contado do pai
var _k := 1.0
var _k2 := 1.0                       # _k ao quadrado: o tamanho dele perto do lobo
var fase := 0.0
var _toca: Array = []
var _peso := {"passo": 1.0, "trote": 0.0, "galope": 0.0}
var _m := {"chao": 0.0, "alto": 0.0, "sobe": 0.0, "salta": 0.0, "dobra": 0.0, "pesc": 0.0, "rabo": 0.0}  # o de agora: ver _misturar
var _misturado := false
var _m_chao := 0.5                   # os mais usados, já no tamanho dele
var _m_alto := 0.0
var _m_sobe := 0.0
var _m_salta := 0.0
var _m_dobra := 0.0
var _galopa := 0.0
var _volta_fixa := 1.0
var _volta_vel := 0.0
var _volta := 1.0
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
var _perguntou := Vector3.INF
var _curta := 0.0                    # m que faltou de perna no último quadro, e quanto o corpo desce por isso
var _desce := 0.0
var _salto := 0.0
var alvo := {}                       # o que a pose pede; o que ela não diz volta pro CALMO
var pressa := 9.0                    # quão rápido o corpo chega na pose
var treme := 0.0
var tonto := false                   # apararam o golpe dele
var no_ar := false
var jeito := ""                      # a pose de agora
var _ha := 0.0                       # s nela
var _passo := 0.0                    # s deste quadro
var _caiu := -1.0
var _lado := 1.0
var _de_cara := 0.0
var _presos := {}
var sorte := RandomNumberGenerator.new()
var _pisca := 0.0
var _pisca_em := 1.0
var _folego := 0.0
var _acerta := -1                    # a pata que muda de lugar por gosto

# ---------- quem estende
# O nome do GLB dele. As juntas têm sempre os mesmos nomes: ver o gerador do lobo e o do goblin, em referencia/modelos/.
func modelo() -> String:
	return ""

func _tombado() -> bool:
	return false

# Este pé está fazendo outra coisa, e não anda?
func _ocupada(_q: Perna) -> bool:
	return false

# O que cada família desenha, nesta ordem, por quadro.
func _viver(_dt: float) -> void: pass
func _canais(_dt: float) -> void: pass
func _descanso(i: int) -> Vector3: return pernas[i].pe0
func _tronco(_dt: float) -> void: pass
func _perna(_q: Perna) -> void: pass
func _cabeca(_dt: float) -> void: pass
func _cauda(_dt: float) -> void: pass
func _cai() -> void: pass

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
	alvo = {}
	tonto = ataque != null and ataque.tonto > 0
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

# lado: 1 ou -1, pra que lado ele tomba; frente: a pancada veio de trás (1) ou de frente (-1).
func derrubar(lado: float, frente := 0.0) -> void:
	_caiu = 0.0
	_lado = lado
	_de_cara = frente

# ---------- o corpo
func montar(pai: Node3D) -> void:
	corpo = Esqueleto.new(modelo(), pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(FOLGA)
	_piv = corpo.casas()
	_pai = corpo.pais()
	for i in _piv.size():
		osso[corpo.nomes()[i]] = i
		_g.append(Transform3D(Basis(), _piv[i]))
		_sai.append(_piv[i] - (_piv[_pai[i]] if _pai[i] >= 0 else Vector3.ZERO))
	_k2 = _piv[osso["coxa_e"]].y / QUADRIL
	_k = sqrt(_k2)

# nomes = as quatro juntas dela, do quadril aos dedos.
func _nova_perna(nomes: Array) -> Perna:
	var q := Perna.new()
	for o: String in nomes:
		q.ossos.append(osso[o])
	q.coxa = _piv[q.ossos[0]].distance_to(_piv[q.ossos[1]])
	q.canela = _piv[q.ossos[1]].distance_to(_piv[q.ossos[2]])
	q.pe0 = _piv[q.ossos[3]]
	q.meta = _piv[q.ossos[2]] - q.pe0
	q.meta_giro = atan2(q.meta.z, q.meta.y)
	for par: Vector3 in [_piv[q.ossos[1]] - _piv[q.ossos[0]], _piv[q.ossos[2]] - _piv[q.ossos[1]], -q.meta]:
		q.volta.append(_moldura(par, Vector3.RIGHT).transposed())
	pernas.append(q)
	return q

# Põe no lugar de uma vez, sem andar até lá.
func plantar(onde: Transform3D, chao: Callable) -> void:
	_onde = onde
	_no = onde.affine_inverse()
	_chao = chao
	_rumo = onde.basis.get_euler().y
	for q in pernas:
		q.pe = _pisar(onde * q.pe0, q)
		q.u = 1.0

# Um lugar preso a uma junta, em que se pendura coisa.
func prender(junta: String) -> Node3D:
	if not _presos.has(junta) or not is_instance_valid(_presos[junta]):
		_presos[junta] = corpo.prender(junta)
	return _presos[junta]

# Onde a flecha que vem de `de` crava, contado do pé dele: [o que ela segue, ponto], ou [] se passou ao largo do desenho.
func onde_crava(de: Vector3, dir: Vector3) -> Array:
	var bateu := corpo.encostar(de, dir)
	return [prender(bateu[0]), bateu[1]] if not bateu.is_empty() else []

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
	if not _misturado or _peso[qual] < 1.0:
		for nome: String in _peso:
			_peso[nome] = move_toward(_peso[nome], 1.0 if nome == qual else 0.0, dt * 4.5)
		_misturar()
	_volta = (_volta_fixa + _volta_vel * v) / _k
	var quer: Array = andar[qual]["toca"]
	if _toca != quer:
		for i in _toca.size():
			_toca[i] = move_toward(_toca[i], quer[i], dt * 1.8)
	var andava := _anda
	_anda = v > PARADO * (0.7 if _anda else 1.0) and not no_ar and jeito != "enrolado"
	if _anda and not andava:  # sai com a pata que está mais pra trás
		var pior := pernas.size() - 2
		for i: int in [pernas.size() - 2, pernas.size() - 1]:
			if pernas[i].dz < pernas[pior].dz:
				pior = i
		fase = _toca[pior] + _m_chao - 0.02
	if _anda:
		fase = fposmod(fase + _volta * dt, 1.0)

# O jeito de andar de agora: o do passo dele, ou a mistura de dois enquanto troca. Só se refaz enquanto está trocando.
func _misturar() -> void:
	var tudo: float = _peso["passo"] + _peso["trote"] + _peso["galope"]
	_galopa = _peso["galope"]
	_volta_fixa = 0.0
	_volta_vel = 0.0
	for o_que: String in _m:
		_m[o_que] = 0.0
	for nome: String in _peso:
		var quanto: float = _peso[nome] / maxf(0.01, tudo)
		if quanto > 0.0:
			var dele: Dictionary = andar[nome]
			_volta_fixa += quanto * dele["volta"][0]
			_volta_vel += quanto * dele["volta"][1]
			for o_que: String in _m:
				_m[o_que] += quanto * dele[o_que]
	_m_chao = _m["chao"]
	_m_alto = _m["alto"] * _k2
	_m_sobe = _m["sobe"] * _k2
	_m_salta = _m["salta"] * _k2
	_m_dobra = _m["dobra"] / _k2
	_misturado = is_equal_approx(_peso[qual], 1.0) and is_equal_approx(tudo, 1.0)

func _andar(dt: float) -> void:
	var chao := _m_chao
	var depressa := 1.0 - exp(-30.0 * dt)
	var firme := 1.0 - exp(-24.0 * dt)
	var solta := no_ar or _tombado()
	for i in pernas.size():
		var q := pernas[i]
		var descanso := _descanso(i)
		if solta:
			if not q.solta:
				q.no_corpo = _no * q.pe
			q.solta = true
			q.u = 0.0
			q.carga = lerpf(q.carga, 0.0, depressa)
			continue
		if q.solta:  # voltou pro chão: a da frente chega antes
			q.solta = false
			_levantar(q, 0.24 if jeito == "enrolado" else 0.07 if q.frente else 0.13, 0.03)  # preso no ar, desce com calma
		if q.frente and _ocupada(q):
			continue
		var p := fposmod(fase - _toca[i], 1.0)
		if _anda:
			if p < chao:
				q.pode = true
			if q.u >= 1.0 and q.pode and p >= chao:
				_levantar(q, (1.0 - chao) / _volta, _m_alto)
				q.pode = false
		elif q.u >= 1.0 and jeito != "enrolado":  # na teia, fica como foi pego
			q.pode = true
			var longe := _plano(_no * q.pe, descanso)
			var fora := longe > ERRO * minf(1.0, _k2)
			var ja := pressa > 15.0 and fora  # golpe: os dois da frente de uma vez
			if ja or (fora or _acerta == i) and _so_ela(q):
				_levantar(q, 0.13 if ja else 0.22 if longe > 0.12 else 0.28, clampf(longe * 0.5, 0.035, 0.09) * minf(1.0, _k2))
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
			q.carga = lerpf(q.carga, 0.0, depressa)
		else:
			q.ponta = lerpf(q.ponta, 0.0, depressa)
			q.carga = lerpf(q.carga, sin(PI * clampf(p / chao, 0.0, 1.0)) if _anda else 0.6, firme)
		q.dz = (_no * q.pe).z - q.pe0.z

# Os outros já estão no chão, ou chegando?
func _so_ela(q: Perna) -> bool:
	for o in pernas:
		if o != q and o.u < 0.75:
			return false
	return true

func _levantar(q: Perna, dura: float, alto: float) -> void:
	q.de = q.pe
	q.u = 0.0
	q.dura = dura
	q.alto = alto

func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _junta(i: int, giro: Basis) -> void:
	var pai := _g[_pai[i]]
	_g[i] = Transform3D(pai.basis * giro, pai * _sai[i])

# A altura do chão embaixo de um ponto do corpo, alisada: degrau vira ladeira.
func _rampa(z: float, onde: Array) -> float:
	var soma := 0.0
	for k: float in onde:
		var p := _onde * Vector3(0, 0, z + k * _k)
		soma += _chao.call(p.x, p.z, _onde.origin.y)
	return soma / 4.0

# Um giro com o y em d e o x perto de x. Vezes o contrário do de repouso (Perna.volta), leva o osso da direção de antes pra nova, sem torcer.
func _moldura(d: Vector3, x: Vector3) -> Basis:
	var y := d.normalized()
	var xx := (x - y * x.dot(y)).normalized()
	return Basis(xx, y, xx.cross(y))

# A perna, do quadril até a ponta do pé. pe = onde a bola do pé vai; dobra = quanto o calcanhar sobe (rad); tronco = o giro do corpo; gira = o do pé; polo = pra que lado o joelho aponta.
func _dobrar(q: Perna, pe: Vector3, dobra: float, quadril: Vector3, tronco: Basis, gira: Basis, polo: Vector3) -> void:
	var x := tronco.x
	var alcance := (q.coxa + q.canela) * 0.995
	var jarrete := pe
	jarrete = pe + gira * (Basis(Vector3.RIGHT, dobra) * q.meta)
	if jarrete.distance_to(quadril) > alcance:  # vai esticando o pé, até dar
		var reto := atan2(quadril.z - pe.z, quadril.y - pe.y) - q.meta_giro
		for k in range(1, 6):
			jarrete = pe + gira * (Basis(Vector3.RIGHT, lerpf(dobra, reto, k / 5.0)) * q.meta)
			if jarrete.distance_to(quadril) <= alcance:
				break
	var falta := jarrete - quadril
	var longe := falta.length()
	if q.no_chao() or q.u > 0.8 and not q.solta:
		_curta = maxf(_curta, longe - alcance)
	if q.no_chao() and longe > alcance and longe < alcance * estica:  # um tico além: a pele estica, e a pata fica
		alcance = longe
	if longe > alcance:  # perna curta: o pé sai do chão antes da hora
		var puxa := falta * (1.0 - alcance / longe)
		if q.no_chao():
			q.pode = true
			if _anda:
				_levantar(q, (1.0 - _m_chao) / _volta, _m_alto)
				q.pode = false
		jarrete -= puxa
		pe -= puxa
		falta = jarrete - quadril
		longe = alcance
	longe = maxf(longe, absf(q.coxa - q.canela) + 0.01)
	var d := falta.normalized()
	polo = (polo - d * polo.dot(d)).normalized()
	var cosseno := clampf((q.coxa * q.coxa + longe * longe - q.canela * q.canela) / (2.0 * q.coxa * longe), -1.0, 1.0)
	var joelho := quadril + d * q.coxa * maxf(cosseno, longe / (q.coxa + q.canela)) + polo * q.coxa * sqrt(1.0 - cosseno * cosseno)
	_g[q.ossos[0]] = Transform3D(_moldura(joelho - quadril, x) * q.volta[0], quadril)
	_g[q.ossos[1]] = Transform3D(_moldura(jarrete - joelho, x) * q.volta[1], joelho)
	_g[q.ossos[2]] = Transform3D(_moldura(pe - jarrete, x) * q.volta[2], jarrete)
	_g[q.ossos[3]] = Transform3D(gira * Basis(Vector3.RIGHT, q.ponta), pe)
