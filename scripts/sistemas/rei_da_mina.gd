extends Animal
class_name ReiDaMina
# O goblin de coroa que manda na mina, dentro de um carrinho blindado. Bate sempre na mesma ordem, e usa a sala: dispara em linha reta até bater em alguma coisa,
# joga dinamite em quem está longe e, da metade da vida em diante, dá a volta no trilho. O ponto fraco é a lanterna do carrinho, que se abre no fim de cada golpe,
# e fica aberta por mais tempo quando ele bate de frente numa pedra. Os números moram em ESPECIES e em data/masmorras.json.

const RISO_S := 1.3
const FURIA_S := 1.7
const LARGA_S := 2.6     # correndo atrás de quem não deixa chegar perto: troca pela dinamite
const TRILHO_S := 5.0      # e procurando a ponta do trilho
const PRO_TRILHO := 6.0    # m/s
const NO_TRILHO := 9.5
const JOGA_A_CADA := 1.15  # s, dando a volta
const TREME_ATE := 18.0

var golpe_atual := ""
var furia := false
var bateu := false         # o golpe acabou numa pedra, ou no fim da linha
var _vez := 0
var _riso := 0.0
var _era := Atencao.Fase.CALMO
var _atras := 0.0          # há quanto tempo corre atrás do que quer fazer
var _linha: Array[Vector3] = []  # a volta do trilho, da ponta mais perto dele até a outra
var _joga_em := 0.0
var _rolou := 0.0
var _roda_em := 0.0
var _roda_onde := Vector3.ZERO
var _corpo_do_rei := PoseDoRei.new()
var _chao := MarcaNoChao.new()
var _aceso := MeshInstance3D.new()   # o trilho em brasa, avisando a volta

func _montar_modelo() -> void:
	var pivo := func(nome: String) -> Vector3: return Modelos.partes(modelo())[nome]["pivo"]
	var carro := _por_parte("corpo", _modelo)
	for k in 4:
		_por_parte("roda_%d" % (k + 1), carro, pivo.call("corpo"))
	var tronco := _por_parte("rei", carro, pivo.call("corpo"))
	_por_parte("cabeca", tronco, pivo.call("rei"))
	for lado: Array in [["_d", "picareta"], ["_e", "banana"]]:
		var braco := _por_parte("braco" + lado[0], tronco, pivo.call("rei"))
		var ante := _por_parte("ante" + lado[0], braco, pivo.call("braco" + lado[0]))
		_por_parte(lado[1], ante, pivo.call("ante" + lado[0]))
	_corpo_do_rei.montar(_partes)
	_aceso.top_level = true
	_aceso.visible = false
	_aceso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chao)
	add_child(_aceso)

func rindo() -> bool:
	return _riso > 0

func _decidir(dt: float) -> Vector3:
	_riso -= dt
	var quer: Variant = atencao.passo(dt)
	_era = atencao.fase if atencao.fase != Atencao.Fase.BRAVO else _era
	return Vector3.ZERO if quer == null else quer

func _rir(quanto: float) -> void:
	_riso = quanto
	Sons.tocar("rei_ri", corpo.position)

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida > 0 and not furia and vida < vida_cheia() * dados()["furia"]["abaixo"]:
		furia = true
		_vez = 0

func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if _era != Atencao.Fase.BRAVO:
		_era = Atencao.Fase.BRAVO
		_vez = 0
		_atras = 0.0
		_rir(RISO_S)
	if furia and _vez == 0 and _atras == 0.0 and _riso < -1.0:
		_rir(FURIA_S)
	if rindo() or not ataque.pronto():
		return Vector3.ZERO
	_atras += get_physics_process_delta_time() if is_inside_tree() else 1.0 / 60.0
	var qual := proximo()
	if qual == "volta":
		return _ir_pro_trilho()
	if falta.length() < dados()["golpes"][qual]["de"]:
		_bater(qual)
		return Vector3.ZERO
	if _atras > LARGA_S:
		_bater("dinamite")
		return Vector3.ZERO
	return _encara * (dados()["furia"]["corrida"] if furia else dados()["corrida"])

# O golpe da vez, na ordem de sempre.
func proximo() -> String:
	var ordem: Array = dados()["furia"]["sequencia"] if furia else dados()["sequencia"]
	var qual: String = ordem[_vez % ordem.size()]
	return "disparada" if qual == "volta" and (_volta().is_empty() or _atras > TRILHO_S) else qual

func _bater(qual: String) -> void:
	golpe_atual = qual
	bateu = false
	_vez += 1
	_atras = 0.0
	var golpe: Dictionary = dados()["golpes"][qual].duplicate()
	if furia:
		for tempo: String in ["avisa", "descansa"]:
			golpe[tempo] *= dados()["furia"][tempo]
	if qual == "volta":
		golpe["bate"] = _comprimento() / NO_TRILHO
		_acender_trilho()
	ataque.comecar(golpe)
	_chao.mesh = null
	if qual in ["picaretada", "disparada"]:
		_chao.comecar(self)

# ---------- a volta no trilho ----------
# Os pontos da linha da sala dele, da ponta mais perto até a outra. Sem trilho em volta, vazia.
func _volta() -> Array[Vector3]:
	if _linha.is_empty() and Jogo.masmorras != null:
		var d := Jogo.masmorras.em(Vector3i(corpo.position.floor()))
		if d != null:
			var tem := Recheio.trilho_de(d, Planta.CHEFE)
			var pontas := tem.keys().filter(func(c: Vector3i) -> bool: return tem[c] == "F")
			if not pontas.is_empty():
				_linha.assign(Trilhos.caminho(tem, pontas[0], {}).map(func(c: Vector3i) -> Vector3: return Vector3(c) + Vector3(0.5, 0, 0.5)))
	if ataque.ativo() or _linha.is_empty():
		return _linha
	if _ate(_linha[-1]).length() < _ate(_linha[0]).length():
		_linha.reverse()
	return _linha

func _comprimento() -> float:
	return _linha.size() - 1.0

func _ir_pro_trilho() -> Vector3:
	var falta := _ate(_volta()[0])
	if falta.length() < 0.7:
		_bater("volta")
		return Vector3.ZERO
	_encara = falta.normalized()
	return _encara * PRO_TRILHO

func _na_linha(m: float) -> Vector3:
	var k := clampi(floori(m), 0, _linha.size() - 2)
	return _linha[k].lerp(_linha[k + 1], clampf(m - k, 0.0, 1.0))

func _acender_trilho() -> void:
	var m := Molde.new()
	for k in _linha.size() - 1:
		var lado := (_linha[k + 1] - _linha[k]).cross(Vector3.UP) * Trilhos.BITOLA
		for s: float in [-1.0, 1.0]:
			m.viga(_linha[k] + lado * s + Vector3(0, 0.15, 0), _linha[k + 1] + lado * s + Vector3(0, 0.15, 0), 0.11, 0.05, Color("#d9481a"))
	_aceso.mesh = m.malha()
	_aceso.mesh.surface_set_material(0, Malha.material_aceso())

# ---------- batendo ----------
func _atacar(dt: float) -> Vector3:
	var antes := ataque.fase
	if golpe_atual == "disparada" and antes == Ataque.Fase.BATE and ataque.p > 0.08:
		var andou := (corpo.position - _de).length()
		if andou < float(ataque.golpe["avanca"]) / float(ataque.golpe["bate"]) * dt * 0.35:
			bateu = true
			ataque.p = 1.0
	var quer := super(dt)
	if golpe_atual == "volta":
		quer = _dar_a_volta(quer, dt)
	if antes == Ataque.Fase.AVISA and ataque.fase == Ataque.Fase.BATE and golpe_atual == "dinamite":
		for n in 2 if furia else 1:
			_jogar(n)
	if antes == Ataque.Fase.BATE and ataque.fase == Ataque.Fase.DESCANSA:
		_acabou()
	return quer

func _dar_a_volta(quer: Vector3, dt: float) -> Vector3:
	if ataque.fase == Ataque.Fase.AVISA:
		ataque.rumo = (_linha[1] - _linha[0]).normalized()
		return Vector3.ZERO
	if ataque.fase != Ataque.Fase.BATE:
		return quer
	var m := ataque.p * _comprimento()
	ataque.rumo = (_na_linha(m + 0.6) - _na_linha(m - 0.4)).normalized()
	_joga_em -= dt
	if _joga_em <= 0:
		_joga_em = JOGA_A_CADA
		_jogar(0)
	bateu = true
	return (_na_linha(m) - corpo.position) * Vector3(1, 0, 1) / dt

# A primeira vai em quem está jogando; a segunda, pra onde ele está indo.
func _jogar(n: int) -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null or get_parent() == null:
		return
	var alvo := pessoa.corpo.position
	if n > 0:
		alvo += (_ate(alvo).normalized() * 2.6).rotated(Vector3.UP, PI / 2.0 * _lado)
		_lado = -_lado
	if cerca.has_volume():
		alvo = alvo.clamp(cerca.position + Vector3(0.6, 0, 0.6), cerca.end - Vector3(0.6, 0, 0.6))
	Dinamite.jogar(get_parent(), corpo.mundo, corpo.position + Vector3.UP * 2.3 + _frente() * 0.6, alvo, dados()["golpes"]["dinamite"])

func _acabou() -> void:
	if golpe_atual == "dinamite":
		return
	var onde: Vector3 = corpo.position + ataque.rumo * (ataque.golpe["longe"] if golpe_atual == "picaretada" else 1.4)
	if golpe_atual == "picaretada":
		Sons.tocar("porretada", onde)
	elif bateu:
		Sons.tocar("batida_de_ferro", onde)
		Lascas.faisca(get_parent(), onde + Vector3.UP * 0.8, -ataque.rumo)
	Ogro.tremer(corpo.position, 4.5 if bateu or golpe_atual == "picaretada" else 1.2)
	for i in 4 if bateu else 2:
		Lascas.poeira(corpo.mundo, Mundo.Bloco.PEDRA, onde + Vector3.UP * 0.2, ataque.rumo.rotated(Vector3.UP, i * 1.6))

func _cair(_pra: Vector3) -> void:
	QuedaDoRei.cair(self, _modelo, _partes)

func _jeito_de_agora() -> String:
	return "ri" if rindo() and vida > 0 else super()

func _animar(dt: float) -> void:
	var andou := Vector2(corpo.position.x - _roda_onde.x, corpo.position.z - _roda_onde.z).length()
	_roda_onde = corpo.position
	_rolou += minf(andou, 1.0) / 0.3
	for k in 4:
		_partes["roda_%d" % (k + 1)].rotation.x = _rolou
	_roda_em -= dt
	if andou > 0.01 and _roda_em <= 0 and is_inside_tree():
		_roda_em = 1.5
		Sons.tocar("vagonete", corpo.position)
	_corpo_do_rei.passar(ataque, _jeito_de_agora(), bateu, clampf(andou / maxf(dt, 0.001) / 6.0, 0.0, 1.0), dt)
	_corpo_do_rei.vestir(_inclina * _forca, _treme)
	_modelo.position = Vector3.ZERO  # a Tontura balança o corpo por cima disto
	_modelo.rotation.x = 0.0
	_modelo.rotation.z = 0.0
	_chao.passar(ataque)
	var avisa := golpe_atual == "volta" and ataque.armado()
	_aceso.visible = avisa and (ataque.fase == Ataque.Fase.BATE or fmod(ataque.p * 5.0, 1.0) < 0.62)
