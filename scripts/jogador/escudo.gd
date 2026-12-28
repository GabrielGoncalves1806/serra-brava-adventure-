extends RefCounted
class_name Escudo
# O escudo na segunda mão: enquanto a pessoa segura, o que vem de frente quase não passa. Os números de cada um moram em data/itens.json:
# segura = quanto do dano fica nele (0 a 1); cansa = fôlego gasto por ponto de dano.

enum Defesa { PASSOU, SEGUROU, APAROU, ABRIU }

const ARCO := 140.0        # graus na frente que ele cobre
const APARA_S := 0.3       # levantou há menos que isto quando o golpe chegou: aparou. O item pode ter o seu, em `apara`
const DESCANSA_S := 0.35   # quanto tem que ter ficado abaixado pra valer aparar: martelar o botão não serve
const NOVO_S := 0.12       # e o aperto tem que ser de agora, não de antes do rolamento
const LENTO := 0.5         # da velocidade de andar
const ABRE_S := 0.9        # sem fôlego, quanto fica sem poder levantar
const ABERTA := 0.5        # quanto passa do golpe que abriu a guarda
const OFEGA_S := 0.4       # depois de abaixar, o fôlego espera isto pra voltar

var erguido := false
var numero := 0            # muda a cada golpe que ele leva
var defesa := Defesa.PASSOU  # e no que deu o último
var passou := 0.0          # quanto do dano passou nele
var _ha := INF             # s desde que levantou, ou abaixou
var _fora := INF           # s em que ficou abaixado antes desta vez
var _aberta := 0.0         # s que faltam pra guarda poder subir
var _queria := false
var _aperto := INF         # s desde o aperto
var _colocando := false    # este aperto do botão direito começou com coisa de colocar na mão
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

func tem() -> bool:
	return Dados.item(_quem.segunda()).get("tool", "") == "shield"

# Sem fôlego, a guarda abriu e ainda não pode subir.
func aberta() -> bool:
	return _aberta > 0

func ofegante() -> bool:
	return erguido or _ha < OFEGA_S

func largar() -> void:
	_queria = false
	_abaixar()

# Chamar a cada passo, depois do rolamento e antes de andar.
func ouvir(dt: float) -> void:
	_ha += dt
	_aperto += dt
	_aberta -= dt
	var quer := _quer()
	if quer and not _queria:
		_aperto = 0.0
	_queria = quer
	if not quer or not tem() or aberta() or _quem.rolamento.ativo():
		_abaixar()
	elif not erguido:
		erguido = true
		_fora = _ha
		_ha = 0.0
		_quem.golpe.parar()
		_quem.arco.parar()

func _abaixar() -> void:
	if erguido:
		erguido = false
		_ha = 0.0

# O botão do celular é só dele. O de colocar serve quando não há o que colocar: arma, ferramenta ou mão vazia.
func _quer() -> bool:
	if not Input.is_action_pressed("colocar"):
		_colocando = false
	elif not _livre():
		_colocando = true
	return Input.is_action_pressed("defender") or Input.is_action_pressed("colocar") and not _colocando

func _livre() -> bool:
	var id := _quem.mao()
	return id == &"" or Dados.item(id).has("tool")

# Pra onde ele aponta, no plano: pra onde a câmera olha.
func frente() -> Vector3:
	return Basis(Vector3.UP, _quem.camera_rig._yaw) * Vector3.FORWARD

# Um golpe chegou, vindo de `de`. Decide no que deu, gasta o fôlego e diz em `passou` quanto dói.
func receber(golpe: Dictionary, de: Vector3) -> Defesa:
	var dano: float = golpe["dano"]
	var vem := (de - _quem.corpo.position) * Vector3(1, 0, 1)
	passou = dano
	if not erguido or frente().angle_to(vem) > deg_to_rad(ARCO) / 2.0:
		return Defesa.PASSOU
	numero += 1
	defesa = _segurar(golpe, dano)
	_mostrar(vem.normalized(), golpe.get("esmaga", false))
	if _quem == Jogo.jogador and defesa in [Defesa.SEGUROU, Defesa.APAROU]:
		Eventos.fez.emit("defendeu", 1)
		if defesa == Defesa.APAROU:
			Eventos.fez.emit("aparou", 1)
	return defesa

func _segurar(golpe: Dictionary, dano: float) -> Defesa:
	if golpe.get("esmaga", false):
		if _quem.inventario.pecas_de("ferro") < 3 or _quem.estamina <= 0.0:
			return _abrir(dano)
		_quem.estamina = 0.0
		passou = dano * Armadura.ESMAGA
		return Defesa.SEGUROU
	if _ha <= Dados.item(_quem.segunda()).get("apara", APARA_S) and _fora >= DESCANSA_S and _aperto - _ha <= NOVO_S:
		passou = 0.0
		return Defesa.APAROU
	var dele := Dados.item(_quem.segunda())
	var custa: float = dano * dele["cansa"] * _quem.status.da("luta") * Armadura.escudo_cansa(_quem.inventario)
	if custa > _quem.estamina:
		return _abrir(dano * ABERTA)
	_quem.estamina -= custa
	passou = dano * (1.0 - dele["segura"])
	return Defesa.SEGUROU

func _abrir(dano: float) -> Defesa:
	passou = dano
	_quem.estamina = 0.0
	_aberta = ABRE_S
	_abaixar()
	return Defesa.ABRIU

# O barulho, a lasca e o tranco. pra = de onde veio.
func _mostrar(pra: Vector3, esmagou: bool) -> void:
	var onde := _quem.corpo.position + Vector3.UP * 1.1 + pra * 0.6
	var ferro := _quem.segunda() != &"escudo_madeira"
	Sons.tocar("segura_ferro" if ferro else "segura_madeira", onde)
	Lascas.do_objeto(_quem.corpo.mundo, "aparo" if defesa == Defesa.APAROU else String(_quem.segunda()), onde, pra, defesa != Defesa.SEGUROU)
	_quem.golpe.tranco = {Defesa.SEGUROU: 1.0, Defesa.APAROU: 0.7, Defesa.ABRIU: 2.4}[defesa]
	if defesa == Defesa.APAROU:
		Sons.tocar("apara", onde)
	elif defesa == Defesa.ABRIU:
		Sons.tocar("abre_guarda", onde)
		Eventos.aviso.emit("Essa o escudo não segura: role" if esmagou else "Sem fôlego, a guarda abriu")
