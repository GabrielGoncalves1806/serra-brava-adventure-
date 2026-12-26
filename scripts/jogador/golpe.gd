extends RefCounted
class_name Golpe
# O golpe de luta: levanta, a lâmina passa e volta. O dano só sai quando ela passa.

enum Jeito { DIREITA, ESQUERDA, CIMA, ESTOCADA, PANCADA, SOCO }

const SEQUENCIA := {"sword": [Jeito.DIREITA, Jeito.ESQUERDA, Jeito.CIMA], "spear": [Jeito.ESTOCADA], "": [Jeito.SOCO]}  # o resto é PANCADA
const PASSA := 0.36       # em que pedaço do golpe a lâmina passa
const RITMO := 0.42       # s, de quem não diz o seu em itens.json
const EMENDA_S := 0.45    # parou mais que isto, a sequência recomeça
const FORTE := 1.5        # o de cima: dano e empurrão
const LENTO := 1.4        # e quanto ele demora a mais
const ALTURA := 1.6       # diferença de chão entre os dois
const SOPRO := 0.24       # em que pedaço a arma começa a cortar o ar
const RISCO := 0.56       # e onde o rastro acaba
const DE_LADO := 1.1      # m: a espada empurra o bicho pro lado em que ela ia

var item: StringName = &""
var jeito := Jeito.SOCO
var dura := 0.0
var p := 1.0              # de 0 a 1; 1 = acabou
var mirado: Animal
var em_bicho := false     # começou mirando num
var numero := 0           # muda a cada golpe
var tranco := 0.0         # o tranco da câmera: 1 na pancada, 0 parado
var _vez := 0
var _parado := INF        # s desde o último
var _trava := 0.0
var _saiu := true
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

# A ordem dos golpes de uma arma: a dela, se tem uma própria em itens.json, ou a do tipo.
static func sequencia(arma: StringName) -> Array:
	var dados := Dados.item(arma)
	if dados.has("sequencia"):
		return dados["sequencia"].map(func(nome: String) -> int: return Jeito[nome])
	return SEQUENCIA.get(dados.get("tool", ""), [Jeito.PANCADA])

# Na média da sequência: o de cima demora mais.
static func por_segundo(arma: StringName) -> float:
	var dados := Dados.item(arma)
	var lista := sequencia(arma)
	var fortes := lista.count(Jeito.CIMA)
	return lista.size() / (float(dados.get("ritmo", RITMO)) * (lista.size() - fortes + fortes * LENTO))

func ativo() -> bool:
	return p < 1.0

func forte() -> bool:
	return jeito == Jeito.CIMA

func forca() -> float:
	return FORTE if forte() else 1.0

func comecar(arma: StringName, bicho: Animal) -> void:
	var dados := Dados.item(arma)
	var lista := sequencia(arma)
	_vez = _vez + 1 if arma == item and _parado <= EMENDA_S else 0
	numero += 1
	item = arma
	mirado = bicho
	em_bicho = bicho != null
	jeito = lista[_vez % lista.size()]
	dura = dados.get("ritmo", RITMO) * (LENTO if forte() else 1.0)
	p = 0.0
	_parado = 0.0
	_trava = 0.0
	_saiu = false

func parar() -> void:
	p = 1.0
	_parado = INF
	_saiu = true

# Acertou: a arma para um instante no corpo do bicho. Devolve quanto o próximo golpe atrasa.
func travar() -> float:
	_trava = 0.11 if forte() else 0.06
	tranco = 1.6 if forte() else 1.0
	return _trava

func riscando() -> bool:
	return ativo() and p >= SOPRO and p <= RISCO and jeito != Jeito.ESTOCADA and jeito != Jeito.SOCO

# De onde vem a pancada, pro bicho ser jogado pro lado certo.
func de_onde() -> Vector3:
	var direita := rumo().cross(Vector3.UP)
	var lado := {Jeito.DIREITA: DE_LADO, Jeito.ESQUERDA: -DE_LADO, Jeito.PANCADA: DE_LADO * 0.4}
	return _quem.corpo.position + direita * float(lado.get(jeito, 0.0) if ativo() else 0.0)

# Bicho na mira, espada na mão ou lança no vazio. O resto é quebrar e cortar.
func e_luta() -> bool:
	var arma := _quem.mao()
	return _quem.alvo.has("bicho") or Acoes.so_luta(arma) or _quem.alvo.is_empty() and Dados.item(arma).get("tool", "") == "spear"

# Pra que lado a arma vai, no plano: pro bicho mirado ou pra onde ele olha.
func rumo() -> Vector3:
	var pra := Vector3.ZERO
	var camera := _quem.camera_rig
	if is_instance_valid(mirado):
		pra = mirado.corpo.position - _quem.corpo.position
	elif camera.modo == CameraRig.Modo.CIMA:
		pra = _quem.boneco.basis.z
		if not _quem.alvo.is_empty():
			pra = Vector3(_quem.alvo["bloco"]) + Vector3.ONE * 0.5 - _quem.corpo.position
	elif Toque.apontando:
		pra = camera.raio_mira()["dir"]
	pra.y = 0.0
	return pra.normalized() if pra.length() > 0.05 else Basis(Vector3.UP, camera._yaw) * Vector3.FORWARD

# Um passo. Na hora em que a lâmina passa, bate em quem pegou ou, sem bicho nenhum, no que estava na frente.
# Devolve quanto o próximo golpe atrasa.
func agir(dt: float) -> float:
	if ativo() and item != _quem.mao():
		parar()
	var antes := p
	var passou := andar(dt)
	if antes < SOPRO and p >= SOPRO and ativo():
		Sons.tocar("vento", _quem.corpo.position + Vector3.UP)
	if not passou:
		return 0.0
	var lista := pegos()
	for a in lista:
		_quem.acoes.golpear({"bloco": Vector3i(a.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, _quem, forca())
	if not lista.is_empty():
		if Acoes.so_luta(item):
			Sons.tocar("lamina", lista[0].corpo.position)
		return travar()
	if not em_bicho and not _quem.alvo.is_empty() and not _quem.alvo.has("bicho"):
		var problema := _quem.acoes.golpear(_quem.alvo, _quem)
		if problema != "":
			Eventos.aviso.emit(problema)
	return 0.0

# true no passo em que a lâmina passa.
func andar(dt: float) -> bool:
	if not ativo():
		_parado += dt
		return false
	if _trava > 0:
		_trava -= dt
		return false
	p = minf(1.0, p + dt / dura)
	if _saiu or p < PASSA:
		return false
	_saiu = true
	return true

# Quem apanha: o mirado e, se a arma tem arco, todo mundo dentro dele que a parede não esconde.
func pegos() -> Array[Animal]:
	var lista: Array[Animal] = []
	if Jogo.fauna == null:
		return lista
	if not is_instance_valid(mirado):
		mirado = null
	var aqui := _quem.corpo.position
	var arco := deg_to_rad(Dados.item(item).get("arco", 0.0)) / 2.0
	var frente := rumo()
	for a in Jogo.fauna.bichos:
		var falta := Vector3(a.corpo.position.x - aqui.x, 0, a.corpo.position.z - aqui.z)
		if falta.length() - a.corpo.largura / 2.0 > Acoes.alcance_em_bicho(item) or a.is_queued_for_deletion():
			continue
		var beirada := atan2(a.corpo.largura / 2.0, maxf(0.01, falta.length()))
		var no_arco := arco > 0 and frente.angle_to(falta) <= arco + beirada and absf(a.corpo.position.y - aqui.y) <= ALTURA
		if a == mirado or no_arco and livre(_quem.corpo.mundo, aqui + Vector3.UP, a.caixa().get_center()):
			lista.append(a)
	return lista

static func livre(mundo: Mundo, de: Vector3, ate: Vector3) -> bool:
	for i in range(1, 8):
		if mundo.cheio(de.lerp(ate, i / 8.0)):
			return false
	return true
