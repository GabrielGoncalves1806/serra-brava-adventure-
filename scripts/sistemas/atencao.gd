extends RefCounted
class_name Atencao
# O que um bicho sabe de gente: nota, encara, fica bravo, procura quem sumiu e desiste. Só sabe o que viu ou ouviu.
# olho, em Animal.ESPECIES: ve = m à frente; abre = graus do que enxerga; ouve = m em volta, pra quem anda (correndo e batendo, mais);
# tolera = m: encarando, quem passa daqui acaba o pavio; pavio = s até partir pra cima; larga = m em que desiste de quem fugiu;
# persegue = m de onde a briga começou; cansa = s sem acertar ninguém; procura = s atrás de quem sumiu; insiste = s até ir em quem só ficou parado
# (0 = nunca); cacador = quem corre dali vira presa; alto = m do chão até o olho; som = o da ameaça. de_noite = o que muda no escuro.

enum Fase { CALMO, DESCONFIA, ENCARA, BRAVO, PROCURA }

const OLHA_A_CADA := 0.25   # s: ver custa caro, então não é todo quadro
const ANDAR := 4.0          # m acima ou abaixo em que já é outro andar da caverna, e não se ouve
const ALTO := 0.9           # m do chão até o olho dele
const CORRE := 5.5          # m/s: daqui pra cima a pessoa está correndo
const PASSO := 0.8          # m/s: daqui pra cima ela está vindo ou indo
const CHEGOU := 0.7         # m andados na direção dele: menos que isto, foi ele que veio
const ESPALHA_M := 14.0     # o bando perto dele vê junto
const ENCARA_S := 1.0        # nunca ataca sem encarar pelo menos isto, a não ser que apanhe
const SUMIU_S := 2.0        # sem ver, ainda sabe pra onde foi
const SOSSEGA_S := 3.5      # encarando quem não ameaça, até perder o interesse
const FARTO_S := 15.0       # depois de desistir, só liga pra quem chega muito perto
const AMEACA_A_CADA := [1.9, 2.8]  # s entre um rosnado e outro
const ESCOLTA := 2.5        # m que anda atrás de quem recua, só pra mostrar quem manda

var fase := Fase.CALMO
var certeza := 0.0          # 0 a 1: notando
var raiva := 0.0            # 0 a 1: encarando
var ultimo := Vector3.ZERO  # onde viu ou ouviu gente por último
var vendo := false
var _dono: Animal
var _olha_em := 0.0
var _passou := 0.0          # s desde a última olhada
var _na_fase := 0.0
var _sem_ver := 0.0
var _sossego := 0.0
var _farto := 0.0
var _veio := 0.0            # m que a pessoa andou na direção dele desde que ele notou
var _ameaca_em := 0.0
var _sem_acertar := 0.0
var _acertos := 0
var _comecou := Vector3.ZERO  # onde encarou, ou onde a briga começou
var _quem: Pessoa
var _de := Vector3.ZERO     # onde a pessoa estava na última olhada

func _init(dono: Animal) -> void:
	_dono = dono

func olho() -> Dictionary:
	var tudo: Dictionary = _dono.dados()["olho"]
	return tudo.merged(tudo["de_noite"], true) if tudo.has("de_noite") and Relogio.e_noite() else tudo

# Um passo. Devolve a velocidade dele, ou null: está calmo e cuida da vida.
func passo(dt: float) -> Variant:
	_olha_em -= dt
	_passou += dt
	_na_fase += dt
	_farto -= dt
	if _dono._brabo > 0 and fase != Fase.BRAVO:
		enfurecer()
	if _olha_em <= 0:
		_olha_em = OLHA_A_CADA
		_olhar(_passou)
		_passou = 0.0
	if fase != Fase.BRAVO:
		_dono._avanca = false  # a vez de bater é só de quem briga
	match fase:
		Fase.DESCONFIA:
			return _virado_pra(ultimo)
		Fase.ENCARA:
			_dono._encara = _dono._ate(ultimo).normalized()
			var segue: bool = vendo and raiva <= 0.0 and _dono._ate(ultimo).length() > olho()["tolera"] + 1.0
			return _dono._encara * _dono.dados()["passeio"] * 0.6 if segue and _dono._ate(_comecou).length() < ESCOLTA else _virado_pra(ultimo)
		Fase.BRAVO:
			_dono.estado = Animal.Estado.ATACA
			return _dono._investir()
		Fase.PROCURA:
			var falta := _dono._ate(ultimo)
			if falta.length() > 1.2 and _na_fase < olho()["procura"] * 0.6:
				_dono.estado = Animal.Estado.ANDA
				return falta.normalized() * _dono.dados()["corrida"] * 0.7
			# chegou onde a pessoa estava: olha pra um lado e pro outro
			return _virado_pra(_dono.corpo.position + _dono._frente().rotated(Vector3.UP, cos(_na_fase * 1.7) * 0.5))
	return null

func _virado_pra(p: Vector3) -> Vector3:
	_dono.estado = Animal.Estado.ATENTO
	_dono._encara = _dono._ate(p).normalized()
	return Vector3.ZERO

func _olhar(passou: float) -> void:
	var pessoa := Jogo.mais_perto(_dono.corpo.position)
	if pessoa == null:
		if fase != Fase.CALMO:
			desistir()
		return
	var como := olho()
	var falta := _dono._ate(pessoa.corpo.position)
	var longe := falta.length()
	var anda := (pessoa.corpo.position - _de) / passou if pessoa == _quem else Vector3.ZERO
	anda = Vector3(anda.x, 0, anda.z)
	if anda.length() > 15.0:  # não andou: foi posta em outro lugar
		anda = Vector3.ZERO
	_quem = pessoa
	_de = pessoa.corpo.position
	vendo = _enxerga(pessoa, longe, como)
	var ouviu := absf(pessoa.corpo.position.y - _dono.corpo.position.y) < ANDAR and longe < maxf(como["ouve"] * (2.2 if anda.length() > CORRE else 1.0 if anda.length() > PASSO else 0.3), pessoa.barulho())
	if vendo or ouviu:
		ultimo = _de
		_sem_ver = 0.0
	else:
		_sem_ver += passou
	_veio = 0.0 if fase == Fase.CALMO else _veio + maxf(0.0, -anda.dot(falta.normalized())) * passou
	match fase:
		Fase.CALMO, Fase.DESCONFIA:
			_notar(passou, longe, ouviu, como)
		Fase.ENCARA:
			_encarar(passou, longe, anda, como)
		Fase.BRAVO:
			_brigar(passou, longe, como)
		Fase.PROCURA:
			if vendo:
				enfurecer()
			elif _na_fase > como["procura"]:
				desistir()

# Quanto mais perto, mais depressa tem certeza. Só o barulho faz ele virar pra olhar, não encarar.
func _notar(passou: float, longe: float, ouviu: bool, como: Dictionary) -> void:
	if _farto > 0 and longe > como["tolera"]:
		return
	if vendo:
		certeza += passou * lerpf(4.0, 0.7, clampf(longe / como["ve"], 0.0, 1.0))
	elif ouviu:
		certeza = maxf(certeza, minf(0.7, certeza + passou * 2.5))
	else:
		certeza -= passou * 0.3
	certeza = clampf(certeza, 0.0, 1.0)
	if certeza >= 1.0:
		encarar()
	elif fase == Fase.CALMO and certeza > 0.3:
		_ir(Fase.DESCONFIA)
	elif fase == Fase.DESCONFIA and certeza <= 0.1:
		_ir(Fase.CALMO)
		_dono._pastar()

func _encarar(passou: float, longe: float, anda: Vector3, como: Dictionary) -> void:
	var vem := anda.dot(-_dono._ate(_de).normalized())  # m/s na direção dele
	var pavio: float = como["pavio"]
	if _sem_ver > SUMIU_S:
		desistir()
		return
	if not vendo:
		raiva -= passou * 0.3
	elif anda.length() > CORRE and como.get("cacador", false):
		raiva += passou / (pavio * 0.6)
	elif vem < -PASSO:
		raiva -= passou * 0.7
	elif longe < como["tolera"] and (_veio > CHEGOU or como["insiste"] > 0):
		raiva += passou / (pavio * lerpf(0.6, 1.0, longe / como["tolera"]))
	elif como["insiste"] > 0 and vem > -PASSO:
		raiva += passou / como["insiste"]
	else:
		raiva -= passou * 0.2
	raiva = clampf(raiva, 0.0, 1.0 if _dono.briga_em(_de) else 0.9)
	_ameaca_em -= passou
	if raiva > 0.0 and _ameaca_em <= 0:
		_ameacar()
	_sossego = _sossego + passou * (2.0 if vem < -PASSO else 1.0) if raiva <= 0.0 and vem < PASSO else 0.0
	if raiva >= 1.0 and _na_fase >= ENCARA_S:
		enfurecer()
	elif _sossego > SOSSEGA_S:
		desistir()

func _brigar(passou: float, longe: float, como: Dictionary) -> void:
	_sem_acertar = 0.0 if _dono.ataque.acertos != _acertos else _sem_acertar + passou
	_acertos = _dono.ataque.acertos
	if vendo:
		for outro in _bando():
			outro.atencao._viu_junto(self)
	if _dono._brabo > 0:
		return
	if longe > como["larga"] or _dono._ate(_comecou).length() > como["persegue"] or _sem_acertar > como["cansa"] or not _dono.briga_em(_de):
		desistir()
	elif _sem_ver > SUMIU_S:
		_ir(Fase.PROCURA)

func _viu_junto(quem: Atencao) -> void:
	if fase == Fase.BRAVO or fase == Fase.PROCURA:
		ultimo = quem.ultimo
		_sem_ver = 0.0
	# um acertou: valeu pra todos
	_sem_acertar = minf(_sem_acertar, quem._sem_acertar)

# Parou tudo, virou pra pessoa e ameaça. O bando inteiro nota junto.
func encarar(espalha := true) -> void:
	_ir(Fase.ENCARA)
	raiva = 0.0
	_sossego = 0.0
	_comecou = _dono.corpo.position
	if not espalha:
		return
	_ameacar()
	for outro in _bando():
		if outro.atencao.fase < Fase.ENCARA:
			outro.atencao._avisado(ultimo)
			outro.atencao.encarar(false)

# Um barulho ali: vira pra olhar.
func desconfiar(onde: Vector3) -> void:
	ultimo = onde
	certeza = maxf(certeza, 0.6)
	_ir(Fase.DESCONFIA)

func _ameacar() -> void:
	_ameaca_em = randf_range(AMEACA_A_CADA[0], AMEACA_A_CADA[1])
	Sons.tocar(olho()["som"], _dono.corpo.position)

func enfurecer(espalha := true) -> void:
	_ir(Fase.BRAVO)
	if ultimo == Vector3.ZERO and Jogo.mais_perto(_dono.corpo.position) != null:
		ultimo = Jogo.mais_perto(_dono.corpo.position).corpo.position
	certeza = 1.0
	_sem_acertar = 0.0
	_acertos = _dono.ataque.acertos
	_comecou = _dono.corpo.position
	if espalha:
		for outro in _bando():
			if outro.atencao.fase != Fase.BRAVO:
				outro.atencao._avisado(ultimo)
				outro.atencao.enfurecer(false)

func _avisado(onde: Vector3) -> void:
	ultimo = onde
	certeza = 1.0
	_sem_ver = 0.0

# Perdeu, cansou ou ganhou: volta pra vida dele e por um tempo não liga.
func desistir() -> void:
	_ir(Fase.CALMO)
	certeza = 0.0
	raiva = 0.0
	_farto = FARTO_S
	_dono.sossegar(ultimo)

func _ir(nova: int) -> void:
	fase = nova as Fase
	_na_fase = 0.0
	_sem_ver = 0.0

func _bando() -> Array[Animal]:
	var lista: Array[Animal] = []
	for a in _dono.fauna.bichos if _dono.bando != 0 else []:
		if a != _dono and a.bando == _dono.bando and a.atencao != null and _dono._ate(a.corpo.position).length() < ESPALHA_M:
			lista.append(a)
	return lista

# Depois que notou, acompanha mais longe e pra todo lado.
func _enxerga(pessoa: Pessoa, longe: float, como: Dictionary) -> bool:
	var ate: float = como["larga"] if fase == Fase.BRAVO or fase == Fase.ENCARA else como["ve"] * _dono.repara()
	if longe > ate:
		return false
	if fase < Fase.ENCARA and longe > 1.0 and _dono._frente().angle_to(_dono._ate(pessoa.corpo.position)) > deg_to_rad(como["abre"]) / 2.0:
		return false
	return ve_daqui(_dono.corpo.mundo, _dono.corpo.position + Vector3.UP * como.get("alto", ALTO), pessoa.corpo.position + Vector3.UP * 1.4)

# Nada no meio: morro, parede, tronco, pedra e arbusto tapam.
static func ve_daqui(mundo: Mundo, de: Vector3, ate: Vector3) -> bool:
	var n := ceili(de.distance_to(ate) / 0.7)
	for i in range(1, n):
		var c := Vector3i(de.lerp(ate, float(i) / n).floor())
		if mundo.barra(c) or mundo.ocupados.get(c) is ObjetoMundo and mundo.ocupados[c].tipo == "arbusto":
			return false
	return true
