extends Slime
class_name SlimeRei
# O slime que engoliu uma coroa. Mora num canto do campo, encolhe a cada pedaço que perde, e do que ele perde nascem slimes pequenos.
# A luta ensina uma coisa só: saia de onde ele vai cair, e bata enquanto ele está esparramado. Onde mora e quando volta: Redutos.
# Na linha dele em ESPECIES: tamanho = [vencido, inteiro]; perde = a cada quanto da vida ele solta filhotes; sequencia, furia, coleira e cura_s, como no Ogro.

const FILHOS := 2            # de cada vez
const FILHOS_MAX := 4        # vivos ao mesmo tempo
const URRO_S := 1.1
const LANCA := 9.0           # m/s com que joga pra fora quem ele esmagou
const LANCA_S := 0.28
const PERTO_DE_CASA := 4.0
const TREME := 4.0

var furia := false
var voltando := false
var _vez := 0
var _urro_s := 0.0
var _era := Atencao.Fase.CALMO
var _soltou := 0             # quantas levas de filhotes já saíram
var _chao: MarcaNoChao
var _lancado: Pessoa
var _lanca_s := 0.0
var _tam := 3.0

func _montar_modelo() -> void:
	super()
	_chao = MarcaNoChao.new()
	add_child(_chao)
	_crescer(1.0)

func configurar(nova: String, onde: Vector3, da_fauna: Fauna, mundo: Mundo) -> void:
	super(nova, onde, da_fauna, mundo)
	_gosma().enfeite = "coroa"

# u = 1 chega de uma vez no tamanho que a vida diz.
func _crescer(u: float) -> void:
	var de: Array = dados()["tamanho"]
	_tam = lerpf(_tam, lerpf(de[0], de[1], clampf(vida / vida_cheia(), 0.0, 1.0)), u)
	_modelo.scale = Vector3.ONE * _tam

func parte() -> float:
	return _tam / float(dados()["tamanho"][1])

func caixa() -> AABB:
	var t: Vector3 = dados()["caixa"] * parte()
	return AABB(corpo.position - Vector3(t.x / 2.0, 0, t.z / 2.0), t)

func _decidir(dt: float) -> Vector3:
	_urro_s -= dt
	var longe := _ate(casa).length() if casa != Vector3.INF else 0.0
	if voltando and longe < PERTO_DE_CASA:
		voltando = false
	if longe > dados()["coleira"] and atencao.fase >= Atencao.Fase.ENCARA:
		_brabo = 0.0
		atencao.desistir()
	if _nao_chega > 0 and not _alcanca(Jogo.mais_perto(corpo.position)):  # atiram nele lá de cima: vai pra casa e sara
		_brabo = 0.0
		if atencao.fase >= Atencao.Fase.ENCARA:
			atencao.desistir()
	var quer: Variant = null if voltando else atencao.passo(dt)
	_era = atencao.fase
	if quer == null:
		_sarar(dt)
		quer = _ate(casa).normalized() * dados()["corrida"] if voltando else _passear()
	return _aos_pulos(quer, dt)

func _alcanca(pessoa: Pessoa) -> bool:
	return pessoa != null and absf(pessoa.corpo.position.y - corpo.position.y) < Ogro.SUBIDO

func _desistir_da_flecha() -> void:
	if _nao_chega <= 0:
		Eventos.aviso.emit("Ele não te alcança aí, e vai sarar. Desça pra brigar")
	super()
	_some = 0.0
	atencao.desistir()

func _sarar(dt: float) -> void:
	vida = minf(vida_cheia(), vida + vida_cheia() * dt / dados()["cura_s"])
	if vida >= vida_cheia():
		furia = false
		_soltou = 0

func sossegar(_de_quem: Vector3) -> void:
	_avanca = false
	voltando = true
	_pensa_em = 0.0

func urrando() -> bool:
	return _urro_s > 0.0

func _urrar() -> void:
	_urro_s = URRO_S
	Sons.tocar("slime_rei_urra", corpo.position)
	Ogro.tremer(corpo.position, 1.4)

func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if _era != Atencao.Fase.BRAVO:
		_era = Atencao.Fase.BRAVO
		_vez = 0
		_urrar()
	if urrando() or not ataque.pronto() or _salto > 0.0:
		return Vector3.ZERO
	var sequencia: Array = dados()["furia"]["sequencia"] if furia else dados()["sequencia"]
	var qual: String = sequencia[_vez % sequencia.size()]
	var golpe: Dictionary = dados()["golpes"][qual].duplicate()
	if falta.length() > golpe["de"]:
		return _encara * dados()["corrida"]
	if furia:
		for tempo: String in ["avisa", "descansa"]:
			golpe[tempo] *= dados()["furia"][tempo]
	_vez += 1
	ataque.comecar(golpe)
	_chao.comecar(self)
	if golpe.has("pula"):
		_mirar_o_pulo()
	return Vector3.ZERO

# O círculo anda com quem ele mira, até a mira travar.
func _mirar_o_pulo() -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return
	var ate: Array = ataque.golpe["pula"]
	ataque.golpe["longe"] = clampf(_ate(pessoa.corpo.position).length(), ate[0], ate[1])
	_chao.cair_a(ataque.golpe["longe"])

func _atacar(dt: float) -> Vector3:
	var pula: bool = ataque.golpe.has("pula")
	if pula and ataque.fase == Ataque.Fase.AVISA and not ataque.preso():
		_mirar_o_pulo()
	var antes := ataque.fase
	var quer := super(dt)
	if pula and antes == Ataque.Fase.BATE:   # no ar ninguém segura ele
		quer = ataque.rumo * ataque.golpe["longe"] / ataque.golpe["bate"]
		if ataque.fase == Ataque.Fase.DESCANSA:
			_cair_no_chao()
	if _lanca_s > 0.0:
		_lanca_s -= dt
		if is_instance_valid(_lancado):
			var pra := -_longe_de(_lancado.corpo.position) if _ate(_lancado.corpo.position).length() > 0.2 else ataque.rumo
			_lancado.arrastar(pra * LANCA * dt)
	return quer

func _cair_no_chao() -> void:
	Sons.tocar("slime_rei_cai", corpo.position)
	Ogro.tremer(corpo.position, TREME * parte())
	for i in 6:
		var pra := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0)
		Lascas.do_objeto(get_parent(), "slime_rei", corpo.position + pra * _tam * 0.45 + Vector3.UP * 0.25, pra + Vector3.UP * 0.7, true)

func acertou(pessoa: Pessoa, deu: Escudo.Defesa) -> void:
	super(pessoa, deu)
	_lancado = pessoa
	_lanca_s = LANCA_S

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	var primeira := Jogo.progressao == null or not Jogo.progressao.feito("matou:" + especie)
	super(dano, de, forca, rende)
	corpo.largura = dados()["corpo"].x * lerpf(0.6, 1.0, vida / vida_cheia())
	if vida <= 0:
		if rende and Jogo.drops != null and (primeira or fauna.sorte.randf() < dados()["depois"]):
			Jogo.drops.soltar(StringName(dados()["so_dele"]), 1, corpo.position + Vector3.UP * 1.2)
		return
	if not furia and vida < vida_cheia() * dados()["furia"]["abaixo"]:
		furia = true
		if not ataque.ativo():
			_urrar()
	var levas := floori((1.0 - vida / vida_cheia()) / dados()["perde"])
	if levas > _soltou:
		_soltou = levas
		_soltar_filhos(de)

func _filhos() -> int:
	return fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == "slimezinho" and a.bando == bando and bando != 0).size()

func _soltar_filhos(de: Vector3) -> void:
	if bando == 0:
		bando = -int(get_instance_id() % 100000) - 7
	var quantos := mini(FILHOS, FILHOS_MAX - _filhos())
	for i in quantos:
		_parir("slimezinho", _longe_de(de).rotated(Vector3.UP, lerpf(-1.4, 1.4, i / maxf(1.0, quantos - 1.0))), de, corpo.largura * 0.5 + 0.2, i)
	if quantos > 0:
		Sons.tocar("slime", corpo.position, 0.7)

func _cair(_pra: Vector3) -> void:
	QuedaDoSlimeRei.cair(self, _modelo, _gosma())

func _jeito_de_agora() -> String:
	return "urro" if urrando() and vida > 0 else super()

func _process(dt: float) -> void:
	_crescer(1.0 - exp(-5.0 * dt))
	super(dt)

func _animar(dt: float) -> void:
	super(dt)
	_chao.passar(ataque)
