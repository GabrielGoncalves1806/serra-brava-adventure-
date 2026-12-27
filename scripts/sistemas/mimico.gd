extends Animal
class_name Mimico
# Um baú que não é baú. Fica fechado num canto de caverna ou de ruína; quem repara vê a tampa respirar, e de bem perto um olho espiando pela fresta.
# Quem tenta abrir, ou bate nele, acorda ele. Vencido, solta o que um baú teria. Onde fica: BausFalsos.

const ESPIA_DE := 3.4       # m
const VE_DE := 26.0         # m
const SALTO_S := 0.62
const ESCONDE_S := 6.0      # calmo, em casa, sem ninguém: fecha de novo
const RANGE_A_CADA := [7.0, 13.0]   # s entre um rangido e outro, de quem está fingindo

# O que a mão acha que é: a Interacao recebe isto no lugar do bicho.
class Isca extends Node3D:
	var dono: Mimico
	func texto_acao() -> String:
		return "Abrir baú" if dono.fechado else ""
	func interagir(quem: Node) -> void:
		dono.acordar(quem as Pessoa)

var fechado := true
var isca := Isca.new()
var frente := 0.0            # rad: pra onde o fecho aponta, fechado
var _salto := 0.0
var _em_paz_s := 0.0
var _range_em := 4.0

func configurar(nova: String, onde: Vector3, da_fauna: Fauna, mundo: Mundo) -> void:
	super(nova, onde, da_fauna, mundo)
	casa = onde
	quintal = 1.0
	isca.dono = self
	isca.position = onde
	isca.top_level = true
	isca.add_to_group("interagivel")
	add_child(isca)
	virar_pra(roundf(_modelo.rotation.y / (PI / 2.0)) * PI / 2.0)

# Baú de verdade está sempre reto: ele também.
func virar_pra(giro: float) -> void:
	frente = giro
	_modelo.rotation.y = giro

func _boca() -> CorpoDeMimico:
	return _vivo as CorpoDeMimico

func disfarcado() -> bool:
	return fechado

func repara() -> float:
	return 0.0 if fechado else 1.0

func acordar(quem: Pessoa = null) -> void:
	if not fechado:
		return
	fechado = false
	_em_paz_s = 0.0
	Sons.tocar("mimico_abre", corpo.position)
	if atencao == null:
		return
	if quem != null:
		atencao.ultimo = quem.corpo.position
	atencao.enfurecer(false)
	if quem != null and ataque.pronto() and _ate(quem.corpo.position).length() < dados()["golpe"]["de"] + 0.8:
		ataque.comecar(dados()["golpe"])   # já abre a boca: é o aviso

func _decidir(dt: float) -> Vector3:
	if fechado and _brabo > 0.0:   # mexeram com ele sem encostar
		acordar()
	if fechado:
		atencao.fase = Atencao.Fase.CALMO
		corpo.position.x = casa.x
		corpo.position.z = casa.z
		_ranger(dt)
		var perto := Jogo.mais_perto(corpo.position)
		jeito = "espia" if perto != null and _ate(perto.corpo.position).length() < ESPIA_DE else "finge"
		return Vector3.ZERO
	jeito = ""
	var quer: Variant = atencao.passo(dt)
	if quer != null:
		_em_paz_s = 0.0
		return _aos_pulos(quer, dt)
	var falta := _ate(casa)
	if falta.length() > 0.35:
		return _aos_pulos(falta.limit_length(dados()["corrida"] * SALTO_S) / SALTO_S, dt)   # o pulo não passa do canto
	_em_paz_s += dt
	if _em_paz_s > ESCONDE_S and _salto <= 0.0 and _ninguem_ve():
		fechado = true
		vida = vida_cheia()
		virar_pra(frente)
	return _aos_pulos(Vector3.ZERO, dt)   # termina o pulo em que chegou

# De longe não dá pra dizer se a tampa estava aberta.
func _ninguem_ve() -> bool:
	var perto := Jogo.mais_perto(corpo.position)
	return perto == null or _ate(perto.corpo.position).length() > VE_DE or not fauna.a_vista(corpo.position + Vector3.UP * 0.5)

func _ranger(dt: float) -> void:
	_range_em -= dt
	if _range_em <= 0.0:
		_range_em = fauna.sorte.randf_range(RANGE_A_CADA[0], RANGE_A_CADA[1])
		Sons.tocar("mimico_range", corpo.position)

func _atacar(dt: float) -> Vector3:
	_salto = 0.0
	var antes := ataque.fase
	var quer := super(dt)
	if antes == Ataque.Fase.BATE and ataque.fase == Ataque.Fase.DESCANSA:
		Sons.tocar("mimico_fecha", corpo.position)
	return quer

func _aos_pulos(quer: Vector3, dt: float) -> Vector3:
	if quer.length() < 0.05 and _salto <= 0.0 or ataque.ativo():
		return Vector3.ZERO
	var era := _salto
	_salto += dt / SALTO_S
	if era < 0.75 and _salto >= 0.75:
		Sons.tocar("mimico_fecha", corpo.position, 1.25)
	if _salto >= 1.0:
		_salto = 0.0
	return quer / 0.55 if _salto > 0.2 and _salto < 0.75 else Vector3.ZERO

# Quanto tem de espaço atrás, na largura da tampa e nas alturas por onde ela passa.
func _folga_atras() -> float:
	var atras := -_frente()
	var lado := atras.cross(Vector3.UP)
	var menor := CorpoDeMimico.LIVRE
	for l: float in [-0.44, 0.0, 0.44]:
		for alto: float in [0.3, 1.1]:
			var de := corpo.position + lado * l + Vector3.UP * alto
			var d := 0.2
			while d < menor:
				if corpo.mundo.barra(Vector3i((de + atras * d).floor())):
					menor = d
				d += 0.06
	return menor - 0.06

func _animar_vivo(dt: float) -> void:
	_boca().pulo = _salto
	_boca().folga = _folga_atras() if not fechado else CorpoDeMimico.LIVRE
	super(dt)

func _physics_process(dt: float) -> void:
	super(dt)
	if fechado and vida > 0:
		_modelo.rotation.y = frente

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	if fechado:
		acordar()
	super(dano, de, forca, rende)

func ouvir_flecha(onde: Vector3, de: Vector3) -> void:
	if not fechado:
		super(onde, de)

func _jeito_de_agora() -> String:
	return jeito if fechado else super()
